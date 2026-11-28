"""
Temporary extraction of zip archives for session discovery.
Supports .zip (and optionally .rar / .7z when libraries are available).
"""

from __future__ import annotations

import shutil
import tempfile
import zipfile
from contextlib import contextmanager
from pathlib import Path
from typing import Generator, List, Optional

from app.core.paths import DATA_DIR
from app.services.scanner import Candidate, find_candidates


@contextmanager
def extract_archive(archive_path: str | Path) -> Generator[Path, None, None]:
    """
    Extract a supported archive into a temporary directory under DATA_DIR/tmp
    and yield the extraction root. The temporary directory is removed on exit.
    """
    archive = Path(archive_path).resolve()
    if not archive.is_file():
        raise FileNotFoundError(f"Archive not found: {archive}")

    suffix = archive.suffix.lower()
    tmp_root = DATA_DIR / "tmp"
    tmp_root.mkdir(parents=True, exist_ok=True)

    extract_dir = Path(tempfile.mkdtemp(prefix="import_", dir=tmp_root))

    try:
        if suffix == ".zip":
            with zipfile.ZipFile(archive, "r") as zf:
                zf.extractall(extract_dir)
        else:
            # Future: rar / 7z via optional dependencies
            raise ValueError(f"Unsupported archive format: {suffix}")
        yield extract_dir
    finally:
        shutil.rmtree(extract_dir, ignore_errors=True)


def scan_archive(archive_path: str | Path) -> List[Candidate]:
    """
    Extract the archive temporarily, run the recursive scanner,
    and return the list of candidates. Temporary files are cleaned up.
    """
    with extract_archive(archive_path) as extracted:
        return find_candidates(extracted)
