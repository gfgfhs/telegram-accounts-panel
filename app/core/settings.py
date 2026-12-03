"""Application settings stored as JSON in the data directory."""

from __future__ import annotations

import json
from dataclasses import asdict, dataclass, fields
from pathlib import Path
from typing import Any, Optional

from app.core.paths import DATA_DIR

SETTINGS_PATH = DATA_DIR / "settings.json"


@dataclass
class AppSettings:
    max_concurrent_tasks: int = 20
    max_concurrent_checks: int = 2
    check_pause_sec: float = 0.8
    default_proxy: str = ""
    telegram_portable_path: str = ""
    theme: str = "dark"
    language: str = "ru"
    auto_check_on_import: bool = False

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)

    @classmethod
    def from_dict(cls, data: dict[str, Any]) -> "AppSettings":
        known = {f.name for f in fields(cls)}
        filtered = {k: v for k, v in data.items() if k in known}
        return cls(**filtered)


class SettingsStore:
    def __init__(self) -> None:
        self.settings = AppSettings()

    def load(self) -> AppSettings:
        if SETTINGS_PATH.exists():
            try:
                data = json.loads(SETTINGS_PATH.read_text(encoding="utf-8"))
                if isinstance(data, dict):
                    self.settings = AppSettings.from_dict(data)
            except Exception:  # noqa: BLE001
                self.settings = AppSettings()
        return self.settings

    def save(self, settings: Optional[AppSettings] = None) -> None:
        if settings is not None:
            self.settings = settings
        SETTINGS_PATH.parent.mkdir(parents=True, exist_ok=True)
        SETTINGS_PATH.write_text(
            json.dumps(self.settings.to_dict(), ensure_ascii=False, indent=2),
            encoding="utf-8",
        )

    def update(self, **kwargs: Any) -> AppSettings:
        data = self.settings.to_dict()
        data.update(kwargs)
        self.settings = AppSettings.from_dict(data)
        self.save()
        return self.settings
