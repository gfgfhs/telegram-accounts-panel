"""
Copy session files into the portable DATA_DIR/sessions store
and prepare relative paths for the database.
"""

from __future__ import annotations

import hashlib
import shutil
from pathlib import Path
from typing import Optional, Tuple

from app.core.paths import SESSIONS_DIR, relative_to_base, ensure_dirs
from app.core.log import get_logger

log = get_logger()


def _safe_name(user_id: Optional[int], src: Path) -> str:
    if user_id is not None:
        return str(user_id)
    # Без user_id (Telethon-сессии) имя берём из файла + короткий хэш полного пути,
    # чтобы разные аккаунты с одинаковыми именами ("session.session", "tdata")
    # не затирали друг друга.
    stem = src.stem if src.is_file() else src.name
    clean = "".join(c if c.isalnum() or c in "-_" else "_" for c in (stem or "unknown"))[:48]
    digest = hashlib.sha1(str(src.resolve()).encode("utf-8")).hexdigest()[:8]
    return f"{clean}_{digest}"


def store_session_file(
    src: Path,
    *,
    user_id: Optional[int],
    fmt: str,
) -> Tuple[Path, str]:
    """
    Copy a single .session file into DATA_DIR/sessions.

    Returns (absolute_dest, relative_path_for_db).
    """
    ensure_dirs()
    name = _safe_name(user_id, src)
    dest_dir = SESSIONS_DIR / fmt
    dest_dir.mkdir(parents=True, exist_ok=True)
    dest = dest_dir / f"{name}.session"

    shutil.copy2(src, dest)

    # Also copy companion .json if present (Telethon style)
    json_src = src.with_suffix(".json")
    if json_src.is_file():
        shutil.copy2(json_src, dest.with_suffix(".json"))

    rel = relative_to_base(dest)
    return dest, rel


def store_tdata_folder(
    src: Path,
    *,
    user_id: Optional[int],
) -> Tuple[Path, str]:
    """
    Copy an entire tdata directory into DATA_DIR/sessions/tdata/<name>/.

    Returns (absolute_dest_dir, relative_path_for_db).
    """
    ensure_dirs()
    name = _safe_name(user_id, src)
    dest = SESSIONS_DIR / "tdata" / name

    if dest.exists():
        shutil.rmtree(dest, ignore_errors=True)
    shutil.copytree(src, dest)

    rel = relative_to_base(dest)
    return dest, rel


def store_candidate(
    src: Path,
    *,
    fmt: str,
    user_id: Optional[int],
) -> Tuple[Path, str]:
    """
    Dispatch to the correct storage helper based on format.
    """
    if fmt == "tdata":
        return store_tdata_folder(src, user_id=user_id)
    if fmt in ("telethon", "pyrogram"):
        return store_session_file(src, user_id=user_id, fmt=fmt)
    raise ValueError(f"Неизвестный формат для сохранения: {fmt}")
