"""
Account management: metadata (group/tags/note), active sessions,
profile updates, login codes from 777000, launch Telegram Portable.
"""

from __future__ import annotations

import asyncio
import os
import re
import shutil
import subprocess
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, List, Optional, Sequence

from app.core.log import get_logger
from app.core.paths import BASE_DIR, DATA_DIR, absolute_from_relative, ensure_dirs
from app.core.task_manager import TaskInfo, TaskManager
from app.services.client_factory import ManagedClient, open_client
from app.storage.db import Database

log = get_logger()

# Official Telegram login notification peer
TELEGRAM_SERVICE_ID = 777000


@dataclass
class SessionInfo:
    hash: int
    device: str
    platform: str
    app_name: str
    app_version: str
    date_created: int
    date_active: int
    ip: str
    country: str
    region: str
    current: bool


@dataclass
class LoginCode:
    code: str
    message: str
    date: int


@dataclass
class ActionResult:
    account_id: int
    ok: bool
    message: str = ""


@dataclass
class BatchActionReport:
    total: int = 0
    success: int = 0
    failed: int = 0
    items: List[ActionResult] = field(default_factory=list)

    def summary_text(self) -> str:
        lines = [
            "Отчёт операции",
            f"Всего:    {self.total}",
            f"Успешно: {self.success}",
            f"Ошибок:  {self.failed}",
            "",
        ]
        for it in self.items:
            if not it.ok:
                lines.append(f"[ERR] id={it.account_id} {it.message}")
        return "\n".join(lines)


class AccountManager:
    """High-level account operations."""

    def __init__(self, db: Database, task_manager: Optional[TaskManager] = None) -> None:
        self.db = db
        self.tasks = task_manager

    # ------------------------------------------------------------------
    # Metadata (group / tags / note) — local DB only
    # ------------------------------------------------------------------

    async def update_metadata(
        self,
        account_id: int,
        *,
        grp: Optional[str] = None,
        tags: Optional[str] = None,
        note: Optional[str] = None,
    ) -> bool:
        fields: dict[str, Any] = {}
        if grp is not None:
            fields["grp"] = grp
        if tags is not None:
            fields["tags"] = tags
        if note is not None:
            fields["note"] = note
        if not fields:
            return False
        return await self.db.update_account(account_id, **fields)

    async def set_group_many(self, account_ids: Sequence[int], grp: str) -> BatchActionReport:
        report = BatchActionReport(total=len(account_ids))
        for aid in account_ids:
            ok = await self.db.update_account(int(aid), grp=grp)
            report.items.append(ActionResult(int(aid), ok, "" if ok else "update failed"))
            if ok:
                report.success += 1
            else:
                report.failed += 1
        return report

    async def add_tags_many(self, account_ids: Sequence[int], new_tags: str) -> BatchActionReport:
        """Append comma-separated tags to each account (deduplicated)."""
        report = BatchActionReport(total=len(account_ids))
        add = [t.strip() for t in new_tags.split(",") if t.strip()]
        for aid in account_ids:
            row = await self.db.get_account(int(aid))
            if not row:
                report.items.append(ActionResult(int(aid), False, "not found"))
                report.failed += 1
                continue
            existing = [t.strip() for t in (row.get("tags") or "").split(",") if t.strip()]
            merged = list(dict.fromkeys(existing + add))
            ok = await self.db.update_account(int(aid), tags=",".join(merged))
            report.items.append(ActionResult(int(aid), ok))
            if ok:
                report.success += 1
            else:
                report.failed += 1
        return report

    # ------------------------------------------------------------------
    # Active sessions
    # ------------------------------------------------------------------

    async def list_sessions(self, account: dict[str, Any]) -> List[SessionInfo]:
        async with open_client(account) as managed:
            if managed.kind == "telethon":
                from telethon.tl.functions.account import GetAuthorizationsRequest

                result = await managed.client(GetAuthorizationsRequest())
                out: List[SessionInfo] = []
                for a in result.authorizations:
                    out.append(
                        SessionInfo(
                            hash=int(a.hash),
                            device=a.device_model or "",
                            platform=a.platform or "",
                            app_name=a.app_name or "",
                            app_version=a.app_version or "",
                            date_created=int(a.date_created.timestamp()) if a.date_created else 0,
                            date_active=int(a.date_active.timestamp()) if a.date_active else 0,
                            ip=a.ip or "",
                            country=a.country or "",
                            region=a.region or "",
                            current=bool(a.current),
                        )
                    )
                return out

            # Pyrogram
            sessions = await managed.client.get_active_sessions()
            out = []
            for a in sessions.sessions:
                out.append(
                    SessionInfo(
                        hash=int(getattr(a, "hash", 0) or 0),
                        device=getattr(a, "device_model", "") or "",
                        platform=getattr(a, "platform", "") or "",
                        app_name=getattr(a, "app_name", "") or "",
                        app_version=getattr(a, "app_version", "") or "",
                        date_created=int(getattr(a, "date_created", 0) or 0),
                        date_active=int(getattr(a, "date_active", 0) or 0),
                        ip=getattr(a, "ip", "") or "",
                        country=getattr(a, "country", "") or "",
                        region=getattr(a, "region", "") or "",
                        current=bool(getattr(a, "is_current", False)),
                    )
                )
            return out

    async def terminate_session(self, account: dict[str, Any], session_hash: int) -> bool:
        async with open_client(account) as managed:
            if managed.kind == "telethon":
                from telethon.tl.functions.account import ResetAuthorizationRequest

                return bool(await managed.client(ResetAuthorizationRequest(hash=session_hash)))
            await managed.client.terminate_session(session_hash)
            return True

    async def terminate_other_sessions(self, account: dict[str, Any]) -> int:
        """Terminate all sessions except the current one. Returns count terminated."""
        sessions = await self.list_sessions(account)
        count = 0
        for s in sessions:
            if s.current:
                continue
            try:
                if await self.terminate_session(account, s.hash):
                    count += 1
            except Exception as exc:  # noqa: BLE001
                log.warning("Failed to terminate session %s: %s", s.hash, exp)
        return count

    # ------------------------------------------------------------------
    # Profile
    # ------------------------------------------------------------------

    async def update_profile(
        self,
        account: dict[str, Any],
        *,
        first_name: Optional[str] = None,
        last_name: Optional[str] = None,
        about: Optional[str] = None,
    ) -> ActionResult:
        aid = int(account["id"])
        try:
            async with open_client(account) as managed:
                if managed.kind == "telethon":
                    from telethon.tl.functions.account import UpdateProfileRequest

                    kwargs: dict[str, Any] = {}
                    if first_name is not None:
                        kwargs["first_name"] = first_name
                    if last_name is not None:
                        kwargs["last_name"] = last_name
                    if about is not None:
                        kwargs["about"] = about
                    if kwargs:
                        await managed.client(UpdateProfileRequest(**kwargs))
                else:
                    await managed.client.update_profile(
                        first_name=first_name,
                        last_name=last_name,
                        bio=about,
                    )

                me = await managed.client.get_me()
                name = f"{getattr(me, 'first_name', '') or ''} {getattr(me, 'last_name', '') or ''}".strip()
                await self.db.update_account(
                    aid,
                    name=name or None,
                    username=getattr(me, "username", None),
                )
            return ActionResult(aid, True, "profile updated")
        except Exception as exc:  # noqa: BLE001
            return ActionResult(aid, False, str(exc)[:200])

    async def update_profile_many(
        self,
        account_ids: Sequence[int],
        *,
        first_name: Optional[str] = None,
        last_name: Optional[str] = None,
        about: Optional[str] = None,
        task_info: Optional[TaskInfo] = None,
    ) -> BatchActionReport:
        report = BatchActionReport(total=len(account_ids))
        if task_info:
            task_info.total = max(len(account_ids), 1)

        for idx, aid in enumerate(account_ids):
            if task_info and task_info._cancel_event.is_set():
                break
            row = await self.db.get_account(int(aid))
            if not row:
                report.items.append(ActionResult(int(aid), False, "not found"))
                report.failed += 1
                continue
            res = await self.update_profile(
                row, first_name=first_name, last_name=last_name, about=about
            )
            report.items.append(res)
            if res.ok:
                report.success += 1
            else:
                report.failed += 1
            if task_info and self.tasks:
                self.tasks.update_progress(task_info.id, idx + 1, f"id={aid}: {res.message}")
            await asyncio.sleep(0.3)

        return report

    # ------------------------------------------------------------------
    # Login codes from 777000
    # ------------------------------------------------------------------

    async def fetch_login_codes(
        self, account: dict[str, Any], limit: int = 10
    ) -> List[LoginCode]:
        """Read recent messages from Telegram (777000) and extract numeric codes."""
        codes: List[LoginCode] = []
        pattern = re.compile(r"\b(\d{5,6})\b")

        async with open_client(account) as managed:
            if managed.kind == "telethon":
                messages = await managed.client.get_messages(TELEGRAM_SERVICE_ID, limit=limit)
                for m in messages:
                    text = m.message or ""
                    found = pattern.findall(text)
                    if found:
                        # Prefer the first code-looking number
                        codes.append(
                            LoginCode(
                                code=found[0],
                                message=text[:300],
                                date=int(m.date.timestamp()) if m.date else 0,
                            )
                        )
            else:
                async for m in managed.client.get_chat_history(TELEGRAM_SERVICE_ID, limit=limit):
                    text = getattr(m, "text", None) or ""
                    found = pattern.findall(text)
                    if found:
                        codes.append(
                            LoginCode(
                                code=found[0],
                                message=text[:300],
                                date=int(getattr(m, "date", 0) or 0),
                            )
                        )
        return codes

    # ------------------------------------------------------------------
    # Launch Telegram Portable
    # ------------------------------------------------------------------

    def find_telegram_exe(self, custom_path: Optional[str] = None) -> Optional[Path]:
        candidates: List[Path] = []
        if custom_path:
            candidates.append(Path(custom_path))
        # Next to the app / in data
        candidates.extend(
            [
                BASE_DIR / "Telegram" / "Telegram.exe",
                BASE_DIR / "Telegram.exe",
                DATA_DIR / "Telegram" / "Telegram.exe",
                DATA_DIR / "portable" / "Telegram.exe",
            ]
        )
        # Common install locations (Windows)
        local = os.environ.get("LOCALAPPDATA", "")
        if local:
            candidates.append(Path(local) / "Telegram Desktop" / "Telegram.exe")
        pf = os.environ.get("PROGRAMFILES", "")
        if pf:
            candidates.append(Path(pf) / "Telegram Desktop" / "Telegram.exe")

        for p in candidates:
            if p.is_file():
                return p
        return None

    def launch_portable(
        self,
        account: dict[str, Any],
        *,
        telegram_exe: Optional[str] = None,
    ) -> ActionResult:
        """
        Launch Telegram Desktop with this account's tdata via -workdir.

        - For format=tdata: workdir is the parent of the tdata folder (Telegram expects
          workdir/tdata structure), or the session folder itself if it is already named tdata.
        - For telethon/pyrogram: converts is NOT done here; user should convert to tdata first.
        """
        aid = int(account["id"])
        fmt = (account.get("format") or "").lower()
        rel = account.get("session_path") or ""
        session_path = absolute_from_relative(rel)

        if fmt != "tdata":
            return ActionResult(
                aid,
                False,
                "Portable launch requires tdata format. Convert the session first.",
            )

        if not session_path.exists():
            return ActionResult(aid, False, f"tdata not found: {session_path}")

        exe = self.find_telegram_exe(telegram_exe)
        if exe is None:
            return ActionResult(
                aid,
                False,
                "Telegram.exe not found. Place portable build in data/Telegram/ or set path.",
            )

        # Telegram -workdir points to the folder that CONTAINS tdata
        if session_path.name.lower() == "tdata":
            workdir = session_path.parent
        else:
            # session_path is the tdata folder with another name — stage a temp workdir
            workdir = DATA_DIR / "portable_run" / f"acc_{aid}"
            tdata_link = workdir / "tdata"
            workdir.mkdir(parents=True, exist_ok=True)
            if tdata_link.exists():
                if tdata_link.is_symlink() or tdata_link.is_file():
                    tdata_link.unlink()
                else:
                    shutil.rmtree(tdata_link, ignore_errors=True)
            try:
                # Prefer junction/symlink; fall back to copytree for portability
                os.symlink(str(session_path), str(tdata_link), target_is_directory=True)
            except OSError:
                shutil.copytree(session_path, tdata_link)

        try:
            subprocess.Popen(
                [str(exe), "-workdir", str(workdir), "-noupdate"],
                cwd=str(exe.parent),
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            return ActionResult(aid, True, f"Launched with workdir={workdir}")
        except Exception as exc:  # noqa: BLE001
            return ActionResult(aid, False, str(exc)[:200])
