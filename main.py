"""
Entry point for the Telegram Accounts Panel application.
Portable Windows desktop application for mass management of Telegram accounts.
"""

from __future__ import annotations

import sys
import asyncio
from pathlib import Path
from typing import Optional

from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtCore import QUrl, QObject, Slot, Signal, QTimer
from PySide6.QtWidgets import QApplication, QFileDialog
import qasync

from app.core.paths import ensure_dirs, BASE_DIR, DATA_DIR
from app.core.async_bridge import AsyncBridge
from app.core.log import setup_logging, get_logger, get_emitter
from app.core.task_manager import TaskManager, TaskInfo
from app.ui.accounts_model import AccountsModel
from app.storage.db import Database
from app.services.importer import ImportService, ImportReport
from app.services.converter import ConvertService, ConvertReport


class AppController(QObject):
    """Thin controller exposed to QML for actions that need Python logic."""

    # Import signals
    importStarted = Signal(str)           # task_id
    importFinished = Signal(str, str)     # task_id, summary_text
    importProgress = Signal(int, str)     # progress 0-100, message

    # Convert signals
    convertStarted = Signal(str)
    convertFinished = Signal(str, str)
    convertProgress = Signal(int, str)

    accountsReloaded = Signal()

    def __init__(
        self,
        accounts_model: AccountsModel,
        task_manager: TaskManager,
        db: Database,
        parent: QObject | None = None,
    ) -> None:
        super().__init__(parent)
        self._accounts = accounts_model
        self._tasks = task_manager
        self._db = db
        self._log = get_logger()
        self._last_import_report: Optional[ImportReport] = None
        self._last_convert_report: Optional[ConvertReport] = None
        self._current_import_task_id: Optional[str] = None
        self._current_convert_task_id: Optional[str] = None
        self._convert_output_dir: str = str(DATA_DIR / "export")

        self._tasks.taskUpdated.connect(self._on_task_updated)
        self._tasks.taskFinished.connect(self._on_task_finished)

    # ------------------------------------------------------------------
    # Accounts
    # ------------------------------------------------------------------

    @Slot()
    def load_test_accounts(self) -> None:
        self._accounts.generate_test_data(500)
        self._log.info("Загружено 500 тестовых аккаунтов")

    @Slot()
    def reload_accounts(self) -> None:
        asyncio.ensure_future(self._reload_accounts_async())

    async def _reload_accounts_async(self) -> None:
        try:
            rows = await self._db.list_accounts(limit=10000)
            self._accounts.set_accounts(rows)
            self._log.info("Загружено %d аккаунтов из БД", len(rows))
            self.accountsReloaded.emit()
        except Exception as exc:  # noqa: BLE001
            self._log.exception("Ошибка загрузки аккаунтов: %s", exc)

    # ------------------------------------------------------------------
    # Demo / tasks
    # ------------------------------------------------------------------

    @Slot()
    def start_demo_task(self) -> None:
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

    # ------------------------------------------------------------------
    # Import
    # ------------------------------------------------------------------

    @Slot()
    def pick_import_folder(self) -> None:
        folder = QFileDialog.getExistingDirectory(
            None, "Выберите папку с аккаунтами", str(Path.home())
        )
        if folder:
            self.start_import([folder])

    @Slot()
    def pick_import_archive(self) -> None:
        path, _ = QFileDialog.getOpenFileName(
            None, "Выберите архив", str(Path.home()),
            "Archives (*.zip);;All files (*.*)",
        )
        if path:
            self.start_import([path])

    @Slot("QVariantList")
    def start_import(self, paths: list) -> None:
        clean = [str(p) for p in paths if p]
        if not clean:
            self._log.warning("Импорт: пустой список путей")
            return

        self._log.info("Запуск импорта: %s", clean)

        async def factory(info: TaskInfo) -> None:
            svc = ImportService(self._db, self._tasks)
            report = await svc.import_paths(clean, task_info=info)
            info.result = report
            info.message = (
                f"Импорт завершён: +{report.added}, "
                f"дубли {report.duplicates}, битые {report.broken}, "
                f"пароль {report.need_passcode}"
            )
            self._last_import_report = report

        task_id = self._tasks.submit(f"Импорт ({len(clean)} путь/ей)", factory, total=0)
        self._current_import_task_id = task_id
        self.importStarted.emit(task_id)

    @Slot()
    def save_import_report(self) -> None:
        if self._last_import_report is None:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Сохранить отчёт импорта",
            str(DATA_DIR / "import_report.txt"),
            "Text files (*.txt);;All files (*.*)",
        )
        if path:
            try:
                Path(path).write_text(self._last_import_report.summary_text(), encoding="utf-8")
                self._log.info("Отчёт импорта сохранён: %s", path)
            except Exception as exc:  # noqa: BLE001
                self._log.error("Не удалось сохранить отчёт: %s", exc)

    # ------------------------------------------------------------------
    # Convert
    # ------------------------------------------------------------------

    @Slot(result=str)
    def convert_output_dir(self) -> str:
        return self._convert_output_dir

    @Slot()
    def pick_convert_output_dir(self) -> None:
        folder = QFileDialog.getExistingDirectory(
            None, "Папка для сохранения конвертированных сессий",
            self._convert_output_dir,
        )
        if folder:
            self._convert_output_dir = folder

    @Slot(str, bool)
    def start_convert(self, target_format: str, verify: bool = False) -> None:
        """Convert currently selected accounts to target_format."""
        ids = self._accounts.selected_ids()
        if not ids:
            self._log.warning("Конвертация: нет выбранных аккаунтов")
            return

        target = (target_format or "").strip().lower()
        if target not in ("tdata", "telethon", "pyrogram"):
            self._log.warning("Неизвестный целевой формат: %s", target)
            return

        out_dir = self._convert_output_dir
        self._log.info(
            "Конвертация %d аккаунтов → %s в %s (verify=%s)",
            len(ids), target, out_dir, verify,
        )

        async def factory(info: TaskInfo) -> None:
            svc = ConvertService(self._db, self._tasks)
            report = await svc.convert_many(
                ids, target, out_dir, verify=verify, task_info=info
            )
            info.result = report
            info.message = (
                f"Конвертация завершена: успешно {report.success}, "
                f"ошибок {report.failed}"
            )
            self._last_convert_report = report

        task_id = self._tasks.submit(
            f"Конвертация → {target} ({len(ids)})",
            factory,
            total=len(ids),
        )
        self._current_convert_task_id = task_id
        self.convertStarted.emit(task_id)

    @Slot()
    def save_convert_report(self) -> None:
        if self._last_convert_report is None:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Сохранить отчёт конвертации",
            str(DATA_DIR / "convert_report.txt"),
            "Text files (*.txt);;All files (*.*)",
        )
        if path:
            try:
                Path(path).write_text(self._last_convert_report.summary_text(), encoding="utf-8")
                self._log.info("Отчёт конвертации сохранён: %s", path)
            except Exception as exc:  # noqa: BLE001
                self._log.error("Не удалось сохранить отчёт: %s", exp)

    # ------------------------------------------------------------------
    # Task signal routing
    # ------------------------------------------------------------------

    def _on_task_updated(self, task_id: str) -> None:
        info = self._tasks.get_task_info(task_id)
        if not info:
            return
        if task_id == self._current_import_task_id:
            self.importProgress.emit(info.progress, info.message or "")
        elif task_id == self._current_convert_task_id:
            self.convertProgress.emit(info.progress, info.message or "")

    def _on_task_finished(self, task_id: str) -> None:
        info = self._tasks.get_task_info(task_id)
        if task_id == self._current_import_task_id:
            summary = ""
            if info and isinstance(info.result, ImportReport):
                self._last_import_report = info.result
                summary = info.result.summary_text()
            elif self._last_import_report:
                summary = self._last_import_report.summary_text()
            self.importFinished.emit(task_id, summary)
            asyncio.ensure_future(self._reload_accounts_async())
        elif task_id == self._current_convert_task_id:
            summary = ""
            if info and isinstance(info.result, ConvertReport):
                self._last_convert_report = info.result
                summary = info.result.summary_text()
            elif self._last_convert_report:
                summary = self._last_convert_report.summary_text()
            self.convertFinished.emit(task_id, summary)


def main() -> int:
    ensure_dirs()
    setup_logging()
    log = get_logger()
    log.info("Запуск приложения")

    app = QApplication(sys.argv)
    app.setApplicationName("Telegram Accounts Panel")
    app.setOrganizationName("TelegramPanel")
    app.setApplicationVersion("1.0.0-dev")

    loop = qasync.QEventLoop(app)
    asyncio.set_event_loop(loop)

    db = Database()
    accounts_model = AccountsModel()
    task_manager = TaskManager(max_concurrent=20)
    task_manager.set_loop(loop)
    bridge = AsyncBridge()
    bridge.set_loop(loop)
    controller = AppController(accounts_model, task_manager, db)
    log_emitter = get_emitter()

    engine = QQmlApplicationEngine()
    ctx = engine.rootContext()
    ctx.setContextProperty("accountsModel", accounts_model)
    ctx.setContextProperty("taskManager", task_manager)
    ctx.setContextProperty("asyncBridge", bridge)
    ctx.setContextProperty("appController", controller)
    ctx.setContextProperty("logEmitter", log_emitter)

    qml_dir = BASE_DIR / "app" / "ui" / "qml"
    engine.addImportPath(str(qml_dir))
    engine.load(QUrl.fromLocalFile(str(qml_dir / "main.qml")))

    if not engine.rootObjects():
        print("Failed to load QML", file=sys.stderr)
        return 1

    log.info("Интерфейс загружен")

    async def _startup() -> None:
        await db.connect()
        log.info("База данных подключена: %s", db.db_path)
        await controller._reload_accounts_async()

    QTimer.singleShot(0, lambda: asyncio.ensure_future(_startup()))

    with loop:
        return loop.run_forever()


if __name__ == "__main__":
    sys.exit(main())
