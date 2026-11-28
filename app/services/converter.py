"""
Session conversion between tdata, Telethon and Pyrogram.

Primary path: opentele for tdata ↔ Telethon.
Telethon ↔ Pyrogram is done offline by rewriting the SQLite session schema.
tdata ↔ Pyrogram goes through a temporary Telethon session.
"""

from __future__ import annotations

import asyncio
import shutil
import sqlite3
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, List, Optional, Sequence

from app.core.log import get_logger
from app.core.paths import absolute_from_relative, ensure_dirs
from app.core.task_manager import TaskInfo, TaskManager
from app.storage.db import Database

log = get_logger()

# Official Telegram Desktop API credentials (public)
_API_ID = 2040
_API_HASH = "b18441a1ff607e10a989891a5462e627"


@dataclass
class ConvertItemResult:
    account_id: int
    user_id: Optional[int]
    source_format: str
    target_format: str
    status: str = "ok"  # ok | error
    reason: Optional[str] = None
    output_path: Optional[str] = None
    verified: Optional[bool] = None  # True/False if post-check ran


@dataclass
class ConvertReport:
    total: int = 0
    success: int = 0
    failed: int = 0
    items: List[ConvertItemResult] = field(default_factory=list)

    def summary_text(self) -> str:
        lines = [
            "Отчёт конвертации",
            f"Всего:     {self.total}",
            f"Успешно:  {self.success}",
            f"Ошибок:   {self.failed}",
            "",
        ]
        for it in self.items:
            mark = "OK" if it.status == "ok" else "ERR"
            extra = f" -> {it.output_path}" if it.output_path else ""
            reason = f" ({it.reason})" if it.reason else ""
            ver = ""
            if it.verified is True:
                ver = " [verified]"
            elif it.verified is False:
                ver = " [verify failed]"
            lines.append(
                f"[{mark}] id={it.account_id} uid={it.user_id} "
                f"{it.source_format}→{it.target_format}{extra}{reason}{ver}"
            )
        return "\n".join(lines)


def _out_name(user_id: Optional[int], account_id: int, suffix: str) -> str:
    base = str(user_id) if user_id is not None else f"acc_{account_id}"
    return f"{base}{suffix}"


# ---------------------------------------------------------------------------
# Low-level converters
# ---------------------------------------------------------------------------

async def tdata_to_telethon(
    tdata_path: Path,
    out_session: Path,
    passcode: Optional[str] = None,
) -> Path:
    """Convert tdata folder to a Telethon .session file."""
    from opentele.td import TDesktop
    from opentele.api import UseCurrentSession

    tdesk = TDesktop(str(tdata_path), passcode=passcode or "")
    if not tdesk.isLoaded():
        raise RuntimeError("Не удалось загрузить tdata (пароль или повреждена)")

    out_session.parent.mkdir(parents=True, exist_ok=True)
    # Remove existing to avoid Telethon append quirks
    if out_session.exists():
        out_session.unlink()
    json_side = out_session.with_suffix(".json")
    if json_side.exists():
        json_side.unlink()

    client = await tdesk.ToTelethon(session=str(out_session), flag=UseCurrentSession)
    try:
        await client.connect()
        if not await client.is_user_authorized():
            raise RuntimeError("Сессия после конвертации не авторизована")
    finally:
        try:
            await client.disconnect()
        except Exception:  # noqa: BLE001
            pass

    if not out_session.exists():
        raise RuntimeError("Файл .session не был создан")
    return out_session


async def tdata_to_pyrogram(
    tdata_path: Path,
    out_session: Path,
    passcode: Optional[str] = None,
) -> Path:
    """tdata → temporary Telethon → Pyrogram."""
    with tempfile.TemporaryDirectory(prefix="conv_") as tmp:
        tmp_session = Path(tmp) / "tmp.session"
        await tdata_to_telethon(tdata_path, tmp_session, passcode=passcode)
        return await telethon_to_pyrogram(tmp_session, out_session)


async def telethon_to_tdata(
    session_path: Path,
    out_tdata: Path,
) -> Path:
    """Convert Telethon .session to a tdata folder."""
    from opentele.td import TDesktop
    from opentele.tl import TelegramClient
    from opentele.api import UseCurrentSession, API

    if out_tdata.exists():
        shutil.rmtree(out_tdata, ignore_errors=True)
    out_tdata.mkdir(parents=True, exist_ok=True)

    client = TelegramClient(
        str(session_path.with_suffix("")),  # Telethon adds .session itself
        api=API.TelegramDesktop,
    )
    try:
        await client.connect()
        if not await client.is_user_authorized():
            raise RuntimeError("Telethon-сессия не авторизована")
        tdesk = await TDesktop.FromTelethon(client, flag=UseCurrentSession)
        tdesk.SaveTData(str(out_tdata))
    finally:
        try:
            await client.disconnect()
        except Exception:  # noqa: BLE001
            pass

    if not (out_tdata / "key_datas").exists():
        # Some versions put key_datas one level deeper or use different layout
        if not any(out_tdata.iterdir()):
            raise RuntimeError("tdata не создана (пустая папка)")
    return out_tdata


async def pyrogram_to_tdata(
    session_path: Path,
    out_tdata: Path,
) -> Path:
    """Pyrogram → temporary Telethon → tdata."""
    with tempfile.TemporaryDirectory(prefix="conv_") as tmp:
        tmp_session = Path(tmp) / "tmp.session"
        await pyrogram_to_telethon(session_path, tmp_session)
        return await telethon_to_tdata(tmp_session, out_tdata)


async def telethon_to_pyrogram(session_path: Path, out_session: Path) -> Path:
    """Offline rewrite of Telethon SQLite session into Pyrogram schema."""
    out_session.parent.mkdir(parents=True, exist_ok=True)
    if out_session.exists():
        out_session.unlink()

    src = sqlite3.connect(f"file:{session_path}?mode=ro", uri=True)
    src.row_factory = sqlite3.Row
    try:
        row = src.execute(
            "SELECT dc_id, server_address, port, auth_key FROM sessions LIMIT 1"
        ).fetchone()
        if row is None:
            raise RuntimeError("Пустая таблица sessions (Telethon)")

        dc_id = row["dc_id"]
        auth_key = row["auth_key"]
        if not auth_key or len(auth_key) < 32:
            raise RuntimeError("Нет auth_key в Telethon-сессии")

        user_id = 0
        try:
            tables = {r[0] for r in src.execute("SELECT name FROM sqlite_master WHERE type='table'")}
            if "entities" in tables:
                er = src.execute("SELECT id FROM entities WHERE id > 0 LIMIT 1").fetchone()
                if er:
                    user_id = int(er[0])
        except Exception:  # noqa: BLE001
            pass
    finally:
        src.close()

    dst = sqlite3.connect(str(out_session))
    try:
        dst.execute(
            """
            CREATE TABLE sessions (
                dc_id INTEGER PRIMARY KEY,
                api_id INTEGER,
                test_mode INTEGER,
                auth_key BLOB,
                date INTEGER NOT NULL,
                user_id INTEGER,
                is_bot INTEGER
            )
            """
        )
        dst.execute(
            """
            CREATE TABLE peers (
                id INTEGER PRIMARY KEY,
                access_hash INTEGER,
                type INTEGER,
                username TEXT,
                phone_number TEXT,
                last_update_on INTEGER
            )
            """
        )
        dst.execute(
            """
            CREATE TABLE version (
                number INTEGER PRIMARY KEY
            )
            """
        )
        dst.execute("INSERT INTO version VALUES (3)")
        dst.execute(
            "INSERT INTO sessions VALUES (?, ?, ?, ?, ?, ?, ?)",
            (dc_id, _API_ID, 0, auth_key, 0, user_id, 0),
        )
        dst.commit()
    finally:
        dst.close()

    return out_session


async def pyrogram_to_telethon(session_path: Path, out_session: Path) -> Path:
    """Offline rewrite of Pyrogram SQLite session into Telethon schema."""
    out_session.parent.mkdir(parents=True, exist_ok=True)
    if out_session.exists():
        out_session.unlink()

    src = sqlite3.connect(f"file:{session_path}?mode=ro", uri=True)
    src.row_factory = sqlite3.Row
    try:
        row = src.execute(
            "SELECT dc_id, auth_key, user_id FROM sessions LIMIT 1"
        ).fetchone()
        if row is None:
            raise RuntimeError("Пустая таблица sessions (Pyrogram)")
        dc_id = row["dc_id"]
        auth_key = row["auth_key"]
        user_id = row["user_id"] or 0
        if not auth_key or len(auth_key) < 32:
            raise RuntimeError("Нет auth_key в Pyrogram-сессии")
    finally:
        src.close()

    # DC endpoints (production)
    dc_map = {
        1: ("149.154.175.53", 443),
        2: ("149.154.167.51", 443),
        3: ("149.154.175.100", 443),
        4: ("149.154.167.91", 443),
        5: ("91.108.56.130", 443),
    }
    server, port = dc_map.get(int(dc_id), ("149.154.167.51", 443))

    dst = sqlite3.connect(str(out_session))
    try:
        dst.execute(
            """
            CREATE TABLE sessions (
                dc_id INTEGER PRIMARY KEY,
                server_address TEXT,
                port INTEGER,
                auth_key BLOB,
                takeout_id INTEGER
            )
            """
        )
        dst.execute(
            """
            CREATE TABLE entities (
                id INTEGER PRIMARY KEY,
                hash INTEGER NOT NULL,
                username TEXT,
                phone TEXT,
                name TEXT,
                date INTEGER
            )
            """
        )
        dst.execute(
            """
            CREATE TABLE version (
                version INTEGER PRIMARY KEY
            )
            """
        )
        dst.execute("INSERT INTO version VALUES (7)")
        dst.execute(
            "INSERT INTO sessions VALUES (?, ?, ?, ?, ?)",
            (dc_id, server, port, auth_key, None),
        )
        if user_id:
            dst.execute(
                "INSERT INTO entities VALUES (?, ?, ?, ?, ?, ?)",
                (user_id, 0, None, None, None, None),
            )
        dst.commit()
    finally:
        dst.close()

    return out_session


# ---------------------------------------------------------------------------
# High-level: convert one account from DB record
# ---------------------------------------------------------------------------

async def convert_account(
    account: dict[str, Any],
    target_format: str,
    output_dir: Path,
    *,
    passcode: Optional[str] = None,
    verify: bool = False,
) -> ConvertItemResult:
    """
    Convert a single account (DB row) to target_format into output_dir.
    Does not modify the original session in DATA_DIR.
    """
    account_id = int(account["id"])
    user_id = account.get("user_id")
    src_fmt = account.get("format") or "unknown"
    session_rel = account.get("session_path") or ""
    src_path = absolute_from_relative(session_rel)

    result = ConvertItemResult(
        account_id=account_id,
        user_id=user_id,
        source_format=src_fmt,
        target_format=target_format,
    )

    if not src_path.exists():
        result.status = "error"
        result.reason = f"Файл сессии не найден: {src_path}"
        return result

    if src_fmt == target_format:
        result.status = "error"
        result.reason = "Исходный и целевой формат одинаковые"
        return result

    output_dir.mkdir(parents=True, exist_ok=True)

    try:
        if target_format == "telethon":
            out = output_dir / _out_name(user_id, account_id, ".session")
            if src_fmt == "tdata":
                await tdata_to_telethon(src_path, out, passcode=passcode)
            elif src_fmt == "pyrogram":
                await pyrogram_to_telethon(src_path, out)
            else:
                raise RuntimeError(f"Неподдерживаемая конвертация {src_fmt}→telethon")
            result.output_path = str(out)

        elif target_format == "pyrogram":
            out = output_dir / _out_name(user_id, account_id, ".session")
            if src_fmt == "tdata":
                await tdata_to_pyrogram(src_path, out, passcode=passcode)
            elif src_fmt == "telethon":
                await telethon_to_pyrogram(src_path, out)
            else:
                raise RuntimeError(f"Неподдерживаемая конвертация {src_fmt}→pyrogram")
            result.output_path = str(out)

        elif target_format == "tdata":
            out = output_dir / _out_name(user_id, account_id, "_tdata")
            if src_fmt == "telethon":
                await telethon_to_tdata(src_path, out)
            elif src_fmt == "pyrogram":
                await pyrogram_to_tdata(src_path, out)
            else:
                raise RuntimeError(f"Неподдерживаемая конвертация {src_fmt}→tdata")
            result.output_path = str(out)

        else:
            raise RuntimeError(f"Неизвестный целевой формат: {target_format}")

        if verify and result.output_path:
            result.verified = await _verify_session(Path(result.output_path), target_format)

    except Exception as exc:  # noqa: BLE001
        log.exception("Конвертация id=%s не удалась", account_id)
        result.status = "error"
        result.reason = str(exc)

    return result


async def _verify_session(path: Path, fmt: str) -> bool:
    """Try to connect and call get_me(). Returns True on success."""
    try:
        if fmt == "telethon":
            from telethon import TelegramClient

            client = TelegramClient(str(path.with_suffix("")), _API_ID, _API_HASH)
            await client.connect()
            try:
                me = await client.get_me()
                return me is not None
            finally:
                await client.disconnect()

        if fmt == "pyrogram":
            from pyrogram import Client

            # Pyrogram wants workdir + name without .session
            app = Client(
                name=path.stem,
                api_id=_API_ID,
                api_hash=_API_HASH,
                workdir=str(path.parent),
            )
            await app.connect()
            try:
                me = await app.get_me()
                return me is not None
            finally:
                await app.disconnect()

        if fmt == "tdata":
            from opentele.td import TDesktop

            tdesk = TDesktop(str(path))
            return tdesk.isLoaded() and bool(tdesk.accounts)

    except Exception as exc:  # noqa: BLE001
        log.warning("Проверка сессии %s не удалась: %s", path, exc)
        return False

    return False


# ---------------------------------------------------------------------------
# Batch service
# ---------------------------------------------------------------------------

class ConvertService:
    """Batch conversion of selected accounts."""

    def __init__(self, db: Database, task_manager: Optional[TaskManager] = None) -> None:
        self.db = db
        self.tasks = task_manager

    async def convert_many(
        self,
        account_ids: Sequence[int],
        target_format: str,
        output_dir: str | Path,
        *,
        verify: bool = False,
        task_info: Optional[TaskInfo] = None,
    ) -> ConvertReport:
        report = ConvertReport()
        out = Path(output_dir)
        out.mkdir(parents=True, exist_ok=True)

        accounts: List[dict] = []
        for aid in account_ids:
            row = await self.db.get_account(int(aid))
            if row:
                accounts.append(row)
            else:
                report.items.append(
                    ConvertItemResult(
                        account_id=int(aid),
                        user_id=None,
                        source_format="?",
                        target_format=target_format,
                        status="error",
                        reason="Аккаунт не найден в БД",
                    )
                )
                report.failed += 1

        report.total = len(accounts) + report.failed
        if task_info:
            task_info.total = max(report.total, 1)

        for idx, acc in enumerate(accounts):
            if task_info and task_info._cancel_event.is_set():
                break

            label = acc.get("phone") or acc.get("username") or acc.get("user_id") or acc["id"]
            msg = f"Конвертация {label} → {target_format}"
            if task_info and self.tasks:
                self.tasks.update_progress(task_info.id, idx, msg)

            item = await convert_account(
                acc,
                target_format,
                out,
                verify=verify,
            )
            report.items.append(item)
            if item.status == "ok":
                report.success += 1
            else:
                report.failed += 1

        if task_info and self.tasks:
            self.tasks.update_progress(
                task_info.id,
                report.total,
                f"Готово: успешно {report.success}, ошибок {report.failed}",
            )

        return report
