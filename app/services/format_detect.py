"""
Detect the concrete format of a candidate (tdata / telethon / pyrogram / unknown)
by inspecting file contents, not by extension or folder name.
"""

from __future__ import annotations

import sqlite3
from pathlib import Path
from typing import Literal, Optional

from app.services.scanner import Candidate, _is_tdata_dir

FormatName = Literal["tdata", "telethon", "pyrogram", "unknown"]


def _peek_sqlite_tables(path: Path) -> set[str]:
    """Return table names present in a SQLite file (or empty set on error)."""
    try:
        # Use URI with mode=ro to avoid locking issues
        uri = f"file:{path}?mode=ro"
        conn = sqlite3.connect(uri, uri=True, timeout=2.0)
        try:
            cur = conn.execute(
                "SELECT name FROM sqlite_master WHERE type='table'"
            )
            return {row[0] for row in cur.fetchall()}
        finally:
            conn.close()
    except Exception:  # noqa: BLE001
        return set()


def detect_format(path: str | Path) -> FormatName:
    """
    Inspect the given path and return one of:
    - "tdata"     – Telegram Desktop data directory
    - "telethon"  – Telethon .session SQLite
    - "pyrogram"  – Pyrogram .session SQLite
    - "unknown"   – cannot determine
    """
    p = Path(path)

    if p.is_dir():
        if _is_tdata_dir(p):
            return "tdata"
        return "unknown"

    if not p.is_file():
        return "unknown"

    # Session files are SQLite databases
    if p.suffix.lower() == ".session" or _looks_like_sqlite(p):
        tables = _peek_sqlite_tables(p)
        # Telethon classic schema contains a table named "sessions"
        # Pyrogram also uses "sessions" but the column set differs.
        # Heuristic used by many tools:
        #   - Telethon: table "sessions" with columns dc_id, server_address, port, auth_key
        #   - Pyrogram: table "sessions" with columns dc_id, api_id, test_mode, auth_key, date, user_id, is_bot
        if "sessions" not in tables and "version" not in tables:
            return "unknown"

        # Peek column names of the sessions table
        cols = _peek_columns(p, "sessions")
        if not cols:
            # Some very old Telethon versions used a different layout
            return "telethon" if "sessions" in tables else "unknown"

        # Pyrogram typically has "api_id" and "user_id" columns
        if "api_id" in cols or "is_bot" in cols:
            return "pyrogram"
        # Telethon has "server_address" / "port"
        if "server_address" in cols or "auth_key" in cols:
            return "telethon"
        # Fallback
        return "telethon"

    return "unknown"


def detect_candidate(candidate: Candidate) -> FormatName:
    """Convenience wrapper around detect_format for a Candidate object."""
    return detect_format(candidate.path)


def _looks_like_sqlite(path: Path) -> bool:
    try:
        with open(path, "rb") as f:
            header = f.read(16)
        return header.startswith(b"SQLite format 3")
    except OSError:
        return False


def _peek_columns(path: Path, table: str) -> set[str]:
    try:
        uri = f"file:{path}?mode=ro"
        conn = sqlite3.connect(uri, uri=True, timeout=2.0)
        try:
            cur = conn.execute(f"PRAGMA table_info({table})")
            return {row[1] for row in cur.fetchall()}
        finally:
            conn.close()
    except Exception:  # noqa: BLE001
        return set()
