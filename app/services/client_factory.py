"""
Factory that returns a connected Telegram client for any stored account format.
Supports Telethon, Pyrogram and tdata (via temporary Telethon session).
"""

from __future__ import annotations

import asyncio
import shutil
import tempfile
from contextlib import asynccontextmanager
from dataclasses import dataclass
from pathlib import Path
from typing import Any, AsyncIterator, Literal, Optional, Union

from app.core.log import get_logger
from app.core.paths import absolute_from_relative

log = get_logger()

# Public Telegram Desktop credentials
API_ID = 2040
API_HASH = "b18441a1ff607e10a989891a5462e627"

ClientKind = Literal["telethon", "pyrogram"]


@dataclass
class ManagedClient:
    """Wrapper around a live client + cleanup metadata."""

    kind: ClientKind
    client: Any
    account: dict[str, Any]
    _tmp_dir: Optional[Path] = None

    async def disconnect(self) -> None:
        try:
            if self.kind == "telethon":
                await self.client.disconnect()
            else:
                await self.client.disconnect()
        except Exception:  # noqa: BLE001
            pass
        if self._tmp_dir and self._tmp_dir.exists():
            shutil.rmtree(self._tmp_dir, ignore_errors=True)


async def _connect_telethon(session_path: Path) -> Any:
    from telethon import TelegramClient

    # Telethon appends .session itself if missing
    session_str = str(session_path)
    if session_str.endswith(".session"):
        session_str = session_str[:-8]
    client = TelegramClient(session_str, API_ID, API_HASH)
    # Не даём connect висеть бесконечно — UI не должен замораживаться
    await asyncio.wait_for(client.connect(), timeout=25)
    return client


async def _connect_pyrogram(session_path: Path) -> Any:
    from pyrogram import Client

    # Минимальная проверка файла перед connect
    try:
        size = session_path.stat().st_size
    except OSError as exc:
        raise FileNotFoundError(str(exc)) from exc
    if size < 100:
        raise RuntimeError(f"Session file too small ({size} bytes) — not a valid SQLite session")

    app = Client(
        name=session_path.stem,
        api_id=API_ID,
        api_hash=API_HASH,
        workdir=str(session_path.parent),
        no_updates=True,
    )
    await asyncio.wait_for(app.connect(), timeout=25)
    return app


async def _tdata_to_temp_telethon(tdata_path: Path, passcode: Optional[str] = None) -> tuple[Path, Path]:
    """Convert tdata to a temporary Telethon session. Returns (session_file, tmp_dir)."""
    from opentele.td import TDesktop
    from opentele.api import UseCurrentSession

    tmp = Path(tempfile.mkdtemp(prefix="tgclient_"))
    out = tmp / "acc.session"

    def _load_tdesktop() -> Any:
        # TDesktop() — тяжёлый синхронный разбор; выносим в поток, чтобы не блокировать UI
        td = TDesktop(str(tdata_path), passcode=passcode or "")
        if not td.isLoaded():
            raise RuntimeError("Cannot load tdata (passcode or corrupted)")
        return td

    try:
        tdesk = await asyncio.to_thread(_load_tdesktop)
    except Exception:
        shutil.rmtree(tmp, ignore_errors=True)
        raise

    try:
        client = await asyncio.wait_for(
            tdesk.ToTelethon(session=str(out), flag=UseCurrentSession),
            timeout=40,
        )
        try:
            await asyncio.wait_for(client.connect(), timeout=25)
            if not await client.is_user_authorized():
                raise RuntimeError("tdata session is not authorized")
        finally:
            try:
                await client.disconnect()
            except Exception:  # noqa: BLE001
                pass
    except Exception:
        shutil.rmtree(tmp, ignore_errors=True)
        raise

    return out, tmp


async def get_client(
    account: dict[str, Any],
    *,
    passcode: Optional[str] = None,
) -> ManagedClient:
    """
    Build and connect a client for the given account row.
    Caller MUST call managed.disconnect() when done (or use open_client).
    """
    fmt = (account.get("format") or "").lower()
    rel = account.get("session_path") or ""
    path = absolute_from_relative(rel)

    if not path.exists():
        raise FileNotFoundError(f"Session path not found: {path}")

    if fmt == "telethon":
        client = await _connect_telethon(path)
        return ManagedClient(kind="telethon", client=client, account=account)

    if fmt == "pyrogram":
        client = await _connect_pyrogram(path)
        return ManagedClient(kind="pyrogram", client=client, account=account)

    if fmt == "tdata":
        session_file, tmp = await _tdata_to_temp_telethon(path, passcode=passcode)
        client = await _connect_telethon(session_file)
        return ManagedClient(kind="telethon", client=client, account=account, _tmp_dir=tmp)

    raise ValueError(f"Unsupported format: {fmt}")


@asynccontextmanager
async def open_client(
    account: dict[str, Any],
    *,
    passcode: Optional[str] = None,
) -> AsyncIterator[ManagedClient]:
    """Async context manager around get_client."""
    managed = await get_client(account, passcode=passcode)
    try:
        yield managed
    finally:
        await managed.disconnect()
