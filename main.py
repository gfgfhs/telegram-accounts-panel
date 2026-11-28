"""
Entry point for the Telegram Accounts Panel application.
Portable Windows desktop application for mass management of Telegram accounts.
"""

from __future__ import annotations

import sys
import asyncio
from pathlib import Path

from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtCore import QUrl, QObject, Slot, Signal
import qasync

from app.core.paths import ensure_dirs, BASE_DIR
from app.core.async_bridge import AsyncBridge
from app.core.log import setup_logging, get_logger, get_emitter
from app.core.task_manager import TaskManager, TaskInfo
from app.ui.accounts_model import AccountsModel


class AppController(QObject):
    """Thin controller exposed to QML for actions that need Python logic."""

    def __init__(
        self,
        accounts_model: AccountsModel,
        task_manager: TaskManager,
        parent: QObject | None = None,
    ) -> None:
        super().__init__(parent)
        self._accounts = accounts_model
        self._tasks = task_manager
        self._log = get_logger()

    @Slot()
    def load_test_accounts(self) -> None:
        """Populate the accounts list with 500 synthetic rows for performance testing."""
        self._accounts.generate_test_data(500)
        self._log.info("Загружено 500 тестовых аккаунтов")

    @Slot()
    def start_demo_task(self) -> None:
        """Submit a demo background task that reports progress."""

        async def factory(info: TaskInfo) -> None:
            total = 20
            info.total = total
            for i in range(1, total + 1):
                if info._cancel_event.is_set():
                    return
                await asyncio.sleep(0.25)
                self._tasks.update_progress(info.id, i, f"Шаг {i}/{total}")

        task_id = self._tasks.submit("Демо-задача (5 с)", factory, total=20)
        self._log.info("Запущена демо-задача %s", task_id)

    @Slot(str)
    def cancel_task(self, task_id: str) -> None:
        self._tasks.cancel(task_id)
        self._log.info("Запрошена отмена задачи %s", task_id)


def main() -> int:
    """Initialize and run the application with integrated asyncio loop."""
    ensure_dirs()
    setup_logging()
    log = get_logger()
    log.info("Запуск приложения")

    app = QGuiApplication(sys.argv)
    app.setApplicationName("Telegram Accounts Panel")
    app.setOrganizationName("TelegramPanel")
    app.setApplicationVersion("1.0.0-dev")

    loop = qasync.QEventLoop(app)
    asyncio.set_event_loop(loop)

    # Core objects
    accounts_model = AccountsModel()
    task_manager = TaskManager(max_concurrent=20)
    task_manager.set_loop(loop)
    bridge = AsyncBridge()
    bridge.set_loop(loop)
    controller = AppController(accounts_model, task_manager)
    log_emitter = get_emitter()

    engine = QQmlApplicationEngine()

    # Expose objects to QML
    ctx = engine.rootContext()
    ctx.setContextProperty("accountsModel", accounts_model)
    ctx.setContextProperty("taskManager", task_manager)
    ctx.setContextProperty("asyncBridge", bridge)
    ctx.setContextProperty("appController", controller)
    ctx.setContextProperty("logEmitter", log_emitter)

    qml_dir = BASE_DIR / "app" / "ui" / "qml"
    engine.addImportPath(str(qml_dir))

    main_qml = qml_dir / "main.qml"
    engine.load(QUrl.fromLocalFile(str(main_qml)))

    if not engine.rootObjects():
        print("Failed to load QML", file=sys.stderr)
        return 1

    log.info("Интерфейс загружен")

    with loop:
        return loop.run_forever()


if __name__ == "__main__":
    sys.exit(main())
