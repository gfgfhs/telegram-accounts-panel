"""
Recursive scanner for Telegram session candidates (tdata folders and .session files).
Does not parse or validate content — only discovery.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, Iterator, List, Optional, Set


@dataclass(frozen=True)
class Candidate:
    """A potential account session found on disk."""

    path: Path
    kind_hint: str  # "tdata" | "session" | "unknown"
    # For tdata: the directory that contains key_datas / map files
    # For session: the .session file itself


# Marker files that identify a tdata directory
TDATA_KEY_DATAS = "key_datas"
TDATA_MAP_PREFIX = "D877F783D5D3EF8C"  # classic map file prefix


def _is_tdata_dir(directory: Path) -> bool:
    """Return True if the directory looks like a Telegram Desktop tdata folder."""
    if not directory.is_dir():
        return False
    has_key = (directory / TDATA_KEY_DATAS).is_file()
    if has_key:
        return True
    # Fallback: look for map files (D877F783D5D3EF8C*)
    try:
        for name in os.listdir(directory):
            if name.startswith(TDATA_MAP_PREFIX):
                return True
    except OSError:
        pass
    return False


def _walk_safe(root: Path) -> Iterator[Path]:
    """Yield all files and directories under root, ignoring permission errors."""
    try:
        for entry in os.scandir(root):
            try:
                path = Path(entry.path)
                yield path
                if entry.is_dir(follow_symlinks=False):
                    yield from _walk_safe(path)
            except OSError:
                continue
    except OSError:
        return


def find_candidates(path: str | Path) -> List[Candidate]:
    """
    Recursively collect candidate session locations under `path`.

    - Any directory that contains key_datas or D877F783D5D3EF8C* is a tdata candidate.
    - Any file ending with .session is a session candidate.
    - Nested structures ("folder in folder") are fully traversed.
    - Names are ignored; only structure/content markers matter.

    Returns a deduplicated list of Candidates.
    """
    root = Path(path).resolve()
    if not root.exists():
        return []

    found: List[Candidate] = []
    seen: Set[Path] = set()

    # If the root itself is a tdata folder
    if root.is_dir() and _is_tdata_dir(root):
        found.append(Candidate(path=root, kind_hint="tdata"))
        seen.add(root)

    for item in _walk_safe(root):
        if item in seen:
            continue

        if item.is_file() and item.suffix.lower() == ".session":
            found.append(Candidate(path=item, kind_hint="session"))
            seen.add(item)
            continue

        if item.is_dir() and _is_tdata_dir(item):
            # Prefer the innermost tdata directory; still record it
            found.append(Candidate(path=item, kind_hint="tdata"))
            seen.add(item)

    return found


def find_candidates_many(paths: Iterable[str | Path]) -> List[Candidate]:
    """Run find_candidates on multiple roots and merge results (deduplicated)."""
    all_found: List[Candidate] = []
    seen: Set[Path] = set()
    for p in paths:
        for cand in find_candidates(p):
            if cand.path not in seen:
                all_found.append(cand)
                seen.add(cand.path)
    return all_found
