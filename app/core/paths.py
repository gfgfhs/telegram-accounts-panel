"""
Module for managing application paths in a portable manner.

BASE_DIR     - папка, где лежит .exe (сюда пишется data/). В режиме one-file это папка
               оригинального exe, а не временная папка распаковки.
RESOURCE_DIR - папка с встроенными ресурсами. В one-file это временная
               папка, в которую exe распаковывается при запуске.
QML_DIR      - папка с QML (app/ui/qml).
"""

from pathlib import Path
import sys

_SOURCE_ROOT = Path(__file__).resolve().parent.parent.parent


def get_base_dir() -> Path:
    """
    Folder with the .exe (data/ is created next to it).

    - Nuitka: sys.frozen не выставляется, есть глобальная __compiled__.
      В one-file __file__ указывает во временную папку, поэтому берём путь оригинального exe.
    - PyInstaller: sys.frozen + sys.executable (в one-file это путь к самому exe).
    - Исходники: корень проекта.
    """
    compiled = globals().get("__compiled__")
    if compiled is not None:
        containing = getattr(compiled, "containing_dir", None)
        if containing and "onefile_" not in str(containing):
            return Path(containing).resolve()
        return Path(sys.argv[0]).resolve().parent
    if getattr(sys, "frozen", False):
        return Path(sys.executable).resolve().parent
    return _SOURCE_ROOT


def get_resource_dir() -> Path:
    """Folder where bundled resources live."""
    if getattr(sys, "frozen", False) and hasattr(sys, "_MEIPASS"):
        return Path(sys._MEIPASS)  # PyInstaller
    # Nuitka (standalone и one-file) и исходники
    return _SOURCE_ROOT


def get_qml_dir() -> Path:
    """Папка с QML-файлами (main.qml, страницы, компоненты)."""
    root = get_resource_dir()
    # PyInstaller --add-data "app/ui/qml;app/ui/qml" → MEIPASS/app/ui/qml
    candidate = root / "app" / "ui" / "qml"
    if candidate.is_dir():
        return candidate
    # запасной вариант: старый layout qml/ в корне
    legacy = root / "qml"
    if legacy.is_dir():
        return legacy
    return candidate


BASE_DIR: Path = get_base_dir()
RESOURCE_DIR: Path = get_resource_dir()
QML_DIR: Path = get_qml_dir()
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
        return str(path)


def absolute_from_relative(rel_path: str) -> Path:
    """Convert a stored relative path back to an absolute Path."""
    p = Path(rel_path)
    if p.is_absolute():
        return p
    return (BASE_DIR / p).resolve()
