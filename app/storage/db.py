"""
SQLite storage for account metadata using aiosqlite.
"""

from __future__ import annotations

import aiosqlite
from pathlib import Path
from typing import Any, Optional, Sequence
from datetime import datetime, timezone

from app.core.paths import DB_FILE, ensure_dirs


SCHEMA = """
CREATE TABLE IF NOT EXISTS accounts (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id         INTEGER UNIQUE,
    phone           TEXT,
    username        TEXT,
    name            TEXT,
    format          TEXT NOT NULL,          -- tdata | telethon | pyrogram
    session_path    TEXT NOT NULL,          -- relative to BASE_DIR
    status          TEXT DEFAULT 'unknown', -- active, spamblock, dead, frozen, banned, need_2fa, unchecked
    status_reason   TEXT,
    checked_at      TEXT,                  -- ISO timestamp
    grp             TEXT,                  -- group name
    tags            TEXT,                  -- comma-separated
    note            TEXT,
    created_at      TEXT NOT NULL,
    updated_at      TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_accounts_user_id ON accounts(user_id);
CREATE INDEX IF NOT EXISTS idx_accounts_status ON accounts(status);
CREATE INDEX IF NOT EXISTS idx_accounts_grp ON accounts(grp);
"""


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


class Database:
    """Async SQLite wrapper for account storage."""

    def __init__(self, db_path: Optional[Path] = None) -> None:
        self.db_path = db_path or DB_FILE
        self._conn: Optional[aiosqlite.Connection] = None

    async def connect(self) -> None:
        ensure_dirs()
        self._conn = await aiosqlite.connect(self.db_path)
        self._conn.row_factory = aiosqlite.Row
        await self._conn.executescript(SCHEMA)
        await self._conn.commit()

    async def close(self) -> None:
        if self._conn:
            await self._conn.close()
            self._conn = None

    async def add_account(
        self,
        *,
        user_id: Optional[int],
        phone: Optional[str],
        username: Optional[str],
        name: Optional[str],
        format: str,
        session_path: str,
        status: str = "unchecked",
        status_reason: Optional[str] = None,
        grp: Optional[str] = None,
        tags: Optional[str] = None,
        note: Optional[str] = None,
    ) -> int:
        """Insert a new account. Returns the new row id."""
        assert self._conn is not None
        now = _now()
        cursor = await self._conn.execute(
            """
            INSERT INTO accounts (
                user_id, phone, username, name, format, session_path,
                status, status_reason, grp, tags, note, created_at, updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                user_id, phone, username, name, format, session_path,
                status, status_reason, grp, tags, note, now, now,
            ),
        )
        await self._conn.commit()
        return cursor.lastrowid or 0

    async def get_account(self, account_id: int) -> Optional[dict[str, Any]]:
        assert self._conn is not None
        cursor = await self._conn.execute(
            "SELECT * FROM accounts WHERE id = ?", (account_id,)
        )
        row = await cursor.fetchone()
        return dict(row) if row else None

    async def get_by_user_id(self, user_id: int) -> Optional[dict[str, Any]]:
        assert self._conn is not None
        cursor = await self._conn.execute(
            "SELECT * FROM accounts WHERE user_id = ?", (user_id,)
        )
        row = await cursor.fetchone()
        return dict(row) if row else None

    async def list_accounts(
        self,
        *,
        status: Optional[str] = None,
        grp: Optional[str] = None,
        search: Optional[str] = None,
        limit: int = 1000,
        offset: int = 0,
    ) -> list[dict[str, Any]]:
        assert self._conn is not None
        query = "SELECT * FROM accounts WHERE 1=1"
        params: list[Any] = []

        if status:
            query += " AND status = ?"
            params.append(status)
        if grp:
            query += " AND grp = ?"
            params.append(grp)
        if search:
            query += " AND (phone LIKE ? OR username LIKE ? OR name LIKE ? OR note LIKE ?)"
            like = f"%{search}%"
            params.extend([like, like, like, like])

        query += " ORDER BY id DESC LIMIT ? OFFSET ?"
        params.extend([limit, offset])

        cursor = await self._conn.execute(query, params)
        rows = await cursor.fetchall()
        return [dict(r) for r in rows]

    async def update_account(self, account_id: int, **fields: Any) -> bool:
        assert self._conn is not None
        if not fields:
            return False
        fields["updated_at"] = _now()
        sets = ", ".join(f"{k} = ?" for k in fields)
        values = list(fields.values()) + [account_id]
        cursor = await self._conn.execute(
            f"UPDATE accounts SET {sets} WHERE id = ?", values
        )
        await self._conn.commit()
        return cursor.rowcount > 0

    async def delete_account(self, account_id: int) -> bool:
        assert self._conn is not None
        cursor = await self._conn.execute(
            "DELETE FROM accounts WHERE id = ?", (account_id,)
        )
        await self._conn.commit()
        return cursor.rowcount > 0

    async def count(self) -> int:
        assert self._conn is not None
        cursor = await self._conn.execute("SELECT COUNT(*) FROM accounts")
        row = await cursor.fetchone()
        return int(row[0]) if row else 0


# Convenience singleton for simple scripts
_db: Optional[Database] = None


async def get_db() -> Database:
    global _db
    if _db is None:
        _db = Database()
        await _db.connect()
    return _db
