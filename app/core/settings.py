"""
Portable JSON settings stored next to the executable (data/settings.json).
"""

from __future__ import annotations

import json
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any, Optional

from app.core.paths import SETTINGS_FILE, ensure_dirs


@dataclass
class AppSettings:
    # Concurrency
    max_concurrent_tasks: int = 20
    max_concurrent_checks: int = 10
    check_pause_sec: float = 0.4

    # Mailing defaults
    mail_delay_min: float = 1.5
    mail_delay_max: float = 4.0
    mail_rotate_accounts: bool = True

    # Paths
    telegram_exe_path: str = ""
    convert_output_dir: str = ""

    # UI
    language: str = "ru"

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)

    @classmethod
    def from_dict(cls, data: dict[str, Any]) -> "AppSettings":
        known = {f.name for f in cls.__dataclass_fields__.values()}  # type: ignore[attr-defined]
        filtered = {k: v for k, v in data.items() if k in known}
        return cls(**filtered)


class SettingsStore:
    def __init__(self, path: Optional[Path] = None) -> None:
        self.path = path or SETTINGS_FILE
        self.settings = AppSettings()

    def load(self) -> AppSettings:
        ensure_dirs()
        if self.path.is_file():
            try:
                data = json.loads(self.path.read_text(encoding="utf-8"))
                if isinstance(data, dict):
                    self.settings = AppSettings.from_dict(data)
            except Exception:  # noqa: BLE001
                self.settings = AppSettings()
        return self.settings

    def save(self, settings: Optional[AppSettings] = None) -> None:
        ensure_dirs()
        if settings is not None:
            self.settings = settings
        self.path.write_text(
            json.dumps(self.settings.to_dict(), ensure_ascii=False, indent=2),
            encoding="utf-8",
        )

    def update(self, **kwargs: Any) -> AppSettings:
        data = self.settings.to_dict()
        data.update(kwargs)
        self.settings = AppSettings.from_dict(data)
        self.save()
        return self.settings
