"""
Bridge between Qt event loop and asyncio using qasync.
"""

from __future__ import annotations

import asyncio
from typing import Optional

from PySide6.QtCore import QObject, Signal, Slot
import qasync


class AsyncBridge(QObject):
    """
    Provides a way for QML to trigger asyncio coroutines
    without blocking the UI thread.
    """

    # Emitted when a long-running test task finishes
    testTaskFinished = Signal(str)
    testTaskProgress = Signal(int)

    def __init__(self, parent: Optional[QObject] = None) -> None:
        super().__init__(parent)
        self._loop: Optional[asyncio.AbstractEventLoop] = None

    def set_loop(self, loop: asyncio.AbstractEventLoop) -> None:
        self._loop = loop

    @Slot()
    def start_test_task(self) -> None:
        """Start a 5-second background task that reports progress."""
        if self._loop is None:
            self.testTaskFinished.emit("Ошибка: цикл событий не инициализирован")
            return
        asyncio.ensure_future(self._run_test_task(), loop=self._loop)

    async def _run_test_task(self) -> None:
        try:
            for i in range(1, 6):
                await asyncio.sleep(1)
                self.testTaskProgress.emit(i * 20)
            self.testTaskFinished.emit("Тестовая задача завершена успешно (5 с)")
        except asyncio.CancelledError:
            self.testTaskFinished.emit("Тестовая задача отменена")
        except Exception as exc:  # noqa: BLE001
            self.testTaskFinished.emit(f"Ошибка: {exc}")
