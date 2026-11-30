"""
Temporary extraction of zip archives for session discovery.
Supports .zip (and optionally .rar / .7z when libraries are available).
"""

from __future__ import annotations

import atexit
import shutil
import tempfile
import zipfile
from contextlib import contextmanager
from pathlib import Path
from typing import Generator, List

from app.core.paths import DATA_DIR
from app.services.scanner import Candidate, find_candidates

_TMP_ROOT = DATA_DIR / "tmp"
# Защита от zip-бомб: суммарный распакованный размер одного архива.
_MAX_UNPACKED_BYTES = 8 * 1024 ** 3


def cleanup_tmp() -> None:
    """Удалить все временные распаковки импорта."""
    shutil.rmtree(_TMP_ROOT, ignore_errors=True)


# Остатки от прошлого запуска (например, после падения) и очистка при выходе.
cleanup_tmp()
atexit.register(cleanup_tmp)


def _safe_extract(archive: Path, dest: Path) -> None:
    if archive.suffix.lower() != ".zip":
        raise ValueError(f"Unsupported archive format: {archive.suffix.lower()}")
    with zipfile.ZipFile(archive, "r") as zf:
        total = sum(i.file_size for i in zf.infolist())
        if total > _MAX_UNPACKED_BYTES:
            raise ValueError("Архив слишком большой после распаковки")
        zf.extractall(dest)


@contextmanager
def extract_archive(archive_path: str | Path) -> Generator[Path, None, None]:
    """
    Extract a supported archive into a temporary directory under DATA_DIR/tmp
    and yield the extraction root. The temporary directory is removed on exit.
    """
    archive = Path(archive_path).resolve()
    if not archive.is_file():
        raise FileNotFoundError(f"Archive not found: {archive}")

    _TMP_ROOT.mkdir(parents=True, exist_ok=True)
    extract_dir = Path(tempfile.mkdtemp(prefix="import_", dir=_TMP_ROOT))
    try:
        _safe_extract(archive, extract_dir)
        yield extract_dir
    finally:
        shutil.rmtree(extract_dir, ignore_errors=True)


def scan_archive(archive_path: str | Path) -> List[Candidate]:
    """
    Extract the archive into DATA_DIR/tmp and return the discovered candidates.

    ВАЖНО: распакованные файлы НЕ удаляются сразу, потому что кандидаты
    указывают на пути внутри них (раньше папка удалялась до обработки, и все
    аккаунты из архивов считались битыми). Очистка: cleanup_tmp() / выход из программы.
    """
    archive = Path(archive_path).resolve()
    if not archive.is_file():
        raise FileNotFoundError(f"Archive not found: {archive}")

    _TMP_ROOT.mkdir(parents=True, exist_ok=True)
    extract_dir = Path(tempfile.mkdtemp(prefix="import_", dir=_TMP_ROOT))
    try:
        _safe_extract(archive, extract_dir)
        return find_candidates(extract_dir)
    except Exception:
        shutil.rmtree(extract_dir, ignore_errors=True)
        raise
