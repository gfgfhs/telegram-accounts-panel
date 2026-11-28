"""
Read basic metadata from Telethon / Pyrogram .session files
without establishing a network connection.
"""

from __future__ import annotations

import sqlite3
from dataclasses import dataclass
from pathlib import Path
from typing import Optional

from app.services.format_detect import detect_format


@dataclass
class SessionMeta:
    format: str                     # telethon | pyrogram
    user_id: Optional[int] = None
    dc_id: Optional[int] = None
    phone: Optional[str] = None
    username: Optional[str] = None
    auth_key_present: bool = False
    raw_path: Optional[Path] = None
    error: Optional[str] = None


def read_session(path: str | Path) -> SessionMeta:
    """
    Extract user_id, dc_id and presence of auth_key from a .session file.
    Does not require Telethon/Pyrogram libraries and does not contact Telegram.
    """
    p = Path(path)
    fmt = detect_format(p)

    if fmt not in ("telethon", "pyrogram"):
        return SessionMeta(
            format=fmt if fmt != "unknown" else "unknown",
            raw_path=p,
            error=f"Not a recognized session file (detected: {fmt})",
        )

    try:
        uri = f"file:{p}?mode=ro"
        conn = sqlite3.connect(uri, uri=True, timeout=3.0)
        conn.row_factory = sqlite3.Row
        try:
            if fmt == "telethon":
                return _read_telethon(conn, p)
            return _read_pyrogram(conn, p)
        finally:
            conn.close()
    except Exception as exc:  # noqa: BLE001
        return SessionMeta(
            format=fmt,
            raw_path=p,
            error=str(exc),
        )


def _read_telethon(conn: sqlite3.Connection, path: Path) -> SessionMeta:
    # Classic Telethon schema
    row = conn.execute(
        "SELECT dc_id, server_address, port, auth_key FROM sessions LIMIT 1"
    ).fetchone()

    if row is None:
        return SessionMeta(
            format="telethon",
            raw_path=path,
            error="Empty sessions table",
        )

    auth_key = row["auth_key"]
    meta = SessionMeta(
        format="telethon",
        dc_id=row["dc_id"],
        auth_key_present=bool(auth_key and len(auth_key) >= 32),
        raw_path=path,
    )

    # Some Telethon versions / wrappers store extra entities
    try:
        # telethon.tl.types.User is sometimes cached in entities table
        tables = {
            r[0]
            for r in conn.execute(
                "SELECT name FROM sqlite_master WHERE type='table'"
            ).fetchall()
        }
        if "entities" in tables:
            # Heuristic: look for a positive user_id
            for r in conn.execute(
                "SELECT id FROM entities WHERE id > 0 LIMIT 5"
            ).fetchall():
                # Telethon stores peer ids; users are positive
                uid = r[0]
                if uid and uid > 0:
                    meta.user_id = int(uid)
                    break
    except Exception:  # noqa: BLE001
        pass

    return meta


def _read_pyrogram(conn: sqlite3.Connection, path: Path) -> SessionMeta:
    row = conn.execute(
        "SELECT dc_id, api_id, auth_key, user_id, is_bot FROM sessions LIMIT 1"
    ).fetchone()

    if row is None:
        return SessionMeta(
            format="pyrogram",
            raw_path=path,
            error="Empty sessions table",
        )

    auth_key = row["auth_key"]
    return SessionMeta(
        format="pyrogram",
        dc_id=row["dc_id"],
        user_id=row["user_id"] if row["user_id"] else None,
        auth_key_present=bool(auth_key and len(auth_key) >= 32),
        raw_path=path,
    )
