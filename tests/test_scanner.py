"""Unit tests for app.services.scanner and format_detect."""

from __future__ import annotations

import sqlite3
import tempfile
from pathlib import Path

from app.services.scanner import find_candidates, Candidate
from app.services.format_detect import detect_format


def _make_tdata(dir_path: Path) -> None:
    dir_path.mkdir(parents=True, exist_ok=True)
    (dir_path / "key_datas").write_bytes(b"\x00" * 16)
    (dir_path / "D877F783D5D3EF8C0").write_bytes(b"map")


def _make_telethon_session(file_path: Path) -> None:
    conn = sqlite3.connect(file_path)
    conn.execute(
        "CREATE TABLE sessions (dc_id INTEGER, server_address TEXT, port INTEGER, auth_key BLOB)"
    )
    conn.execute(
        "INSERT INTO sessions VALUES (2, '10.0.0.1', 443, ?)",
        (b"\x01" * 256,),
    )
    conn.commit()
    conn.close()


def _make_pyrogram_session(file_path: Path) -> None:
    conn = sqlite3.connect(file_path)
    conn.execute(
        """CREATE TABLE sessions (
            dc_id INTEGER, api_id INTEGER, test_mode INTEGER,
            auth_key BLOB, date INTEGER, user_id INTEGER, is_bot INTEGER
        )"""
    )
    conn.execute(
        "INSERT INTO sessions VALUES (2, 12345, 0, ?, 0, 999, 0)",
        (b"\x02" * 256,),
    )
    conn.commit()
    conn.close()


def test_find_nested_tdata_and_sessions():
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)

        # Nested tdata
        tdata1 = root / "level1" / "tdata"
        _make_tdata(tdata1)

        # Another tdata deeper
        tdata2 = root / "a" / "b" / "c" / "tdata"
        _make_tdata(tdata2)

        # Telethon session
        sess_t = root / "sessions" / "acc1.session"
        sess_t.parent.mkdir(parents=True)
        _make_telethon_session(sess_t)

        # Pyrogram session
        sess_p = root / "misc" / "user.session"
        sess_p.parent.mkdir(parents=True)
        _make_pyrogram_session(sess_p)

        # Noise
        (root / "readme.txt").write_text("hello")

        candidates = find_candidates(root)
        paths = {c.path for c in candidates}
        kinds = {c.path: c.kind_hint for c in candidates}

        assert tdata1 in paths
        assert tdata2 in paths
        assert sess_t in paths
        assert sess_p in paths
        assert kinds[tdata1] == "tdata"
        assert kinds[sess_t] == "session"
        assert len(candidates) >= 4

        # Format detection
        assert detect_format(tdata1) == "tdata"
        assert detect_format(sess_t) == "telethon"
        assert detect_format(sess_p) == "pyrogram"
        assert detect_format(root / "readme.txt") == "unknown"

        print("test_find_nested_tdata_and_sessions PASSED")
        print(f"  found {len(candidates)} candidates")


if __name__ == "__main__":
    test_find_nested_tdata_and_sessions()
