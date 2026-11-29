"""
Module for managing application paths in a portable manner.
All paths are relative to the executable or script location.
"""

from pathlib import Path
import sys


def get_base_dir() -> Path:
    """
    Return the base directory of the application.

    PyInstaller sets sys.frozen, Nuitka does not (it defines a module-level
    __compiled__ instead), so both are checked. In both cases the folder with
    the .exe is used, so data/ lives next to the program.
    """
    if getattr(sys, "frozen", False) or "__compiled__" in globals():
        return Path(sys.argv[0]).resolve().parent
    # Running from sources: main.py is in the project root
    return Path(__file__).resolve().parent.parent.parent


BASE_DIR: Path = get_base_dir()
DATA_DIR: Path = BASE_DIR / "data"
SESSIONS_DIR: Path = DATA_DIR / "sessions"
LOGS_DIR: Path = DATA_DIR / "logs"
SETTINGS_FILE: Path = DATA_DIR / "settings.json"
DB_FILE: Path = DATA_DIR / "accounts.db"


def ensure_dirs() -> None:
    """Create required data directories if they do not exist."""
    for directory in (DATA_DIR, SESSIONS_DIR, LOGS_DIR):
        directory.mkdir(parents=True, exist_ok=True)


def relative_to_base(path: Path | str) -> str:
    """
    Convert an absolute path to a path relative to BASE_DIR.
    Returns a string suitable for storage in the database.
    """
    path = Path(path).resolve()
    try:
        return str(path.relative_to(BASE_DIR))
    except ValueError:
        # Path is outside BASE_DIR; store absolute as fallback
        return str(path)


def absolute_from_relative(rel_path: str) -> Path:
    """Convert a stored relative path back to an absolute Path."""
    p = Path(rel_path)
    if p.is_absolute():
        return p
    return (BASE_DIR / p).resolve()
