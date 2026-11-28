"""
File-based logging with rotation for the Telegram Accounts Panel.
Logs are stored in DATA_DIR/logs.
"""

from __future__ import annotations

import logging
from logging.handlers import RotatingFileHandler
from pathlib import Path
from typing import Optional

from PySide6.QtCore import QObject, Signal

from app.core.paths import LOGS_DIR, ensure_dirs


class LogEmitter(QObject):
    """Emits log records so QML can display them in real time."""

    newRecord = Signal(str, str, str)  # level, timestamp, message


_emitter: Optional[LogEmitter] = None
_logger: Optional[logging.Logger] = None


def get_emitter() -> LogEmitter:
    global _emitter
    if _emitter is None:
        _emitter = LogEmitter()
    return _emitter


class QtLogHandler(logging.Handler):
    """Forwards log records to the Qt signal bus."""

    def emit(self, record: logging.LogRecord) -> None:
        try:
            msg = self.format(record)
            # Split "LEVEL timestamp - message"
            parts = msg.split(" - ", 1)
            if len(parts) == 2:
                header, message = parts
                level_ts = header.split(" ", 1)
                level = level_ts[0] if level_ts else record.levelname
                ts = level_ts[1] if len(level_ts) > 1 else ""
            else:
                level = record.levelname
                ts = ""
                message = msg
            get_emitter().newRecord.emit(level, ts, message)
        except Exception:  # noqa: BLE001
            self.handleError(record)


def setup_logging(level: int = logging.INFO) -> logging.Logger:
    """
    Configure root application logger with rotating file handler
    and Qt signal handler. Safe to call multiple times.
    """
    global _logger
    if _logger is not None:
        return _logger

    ensure_dirs()
    logger = logging.getLogger("tgpanel")
    logger.setLevel(level)
    logger.handlers.clear()

    fmt = logging.Formatter(
        "%(levelname)s %(asctime)s - %(message)s",
        datefmt="%Y-%m-%d %H:%M:%S",
    )

    # Rotating file handler (5 MB × 5 files)
    log_file = LOGS_DIR / "app.log"
    file_handler = RotatingFileHandler(
        log_file,
        maxBytes=5 * 1024 * 1024,
        backupCount=5,
        encoding="utf-8",
    )
    file_handler.setFormatter(fmt)
    file_handler.setLevel(level)
    logger.addHandler(file_handler)

    # Qt signal handler for live UI updates
    qt_handler = QtLogHandler()
    qt_handler.setFormatter(fmt)
    qt_handler.setLevel(level)
    logger.addHandler(qt_handler)

    # Console (useful during development)
    console = logging.StreamHandler()
    console.setFormatter(fmt)
    console.setLevel(level)
    logger.addHandler(console)

    _logger = logger
    logger.info("Журналирование инициализировано. Файл: %s", log_file)
    return logger


def get_logger() -> logging.Logger:
    if _logger is None:
        return setup_logging()
    return _logger
