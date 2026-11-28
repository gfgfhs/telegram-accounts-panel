"""
Entry point for the Telegram Accounts Panel application.
Portable Windows desktop application for mass management of Telegram accounts.
"""

from __future__ import annotations

import sys
import asyncio
from pathlib import Path
from typing import List, Optional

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
from app.services.checker import CheckService, CheckReport


class AppController(QObject):
    """Thin controller exposed to QML for actions that need Python logic."""

    importStarted = Signal(str)
    importFinished = Signal(str, str)
    importProgress = Signal(int, str)

    convertStarted = Signal(str)
    convertFinished = Signal(str, str)
    convertProgress = Signal(int, str)

    checkStarted = Signal(str)
    checkFinished = Signal(str, str)
    checkProgress = Signal(int, str)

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
        self._last_check_report: Optional[CheckReport] = None
        self._current_import_task_id: Optional[str] = None
        self._current_convert_task_id: Optional[str] = None
        self._current_check_task_id: Optional[str] = None
        self._convert_output_dir: str = str(DATA_DIR / "export")

        self._tasks.taskUpdated.connect(self._on_task_updated)
        self._tasks.taskFinished.connect(self._on_task_finished)

    @Slot()
    def load_test_accounts(self) -> None:
        self._accounts.generate_test_data(500)
        self._log.info("Loaded 500 test accounts")

    @Slot()
    def reload_accounts(self) -> None:
        asyncio.ensure_future(self._reload_accounts_async())

    async def _reload_accounts_async(self) -> None:
        try:
            rows = await self._db.list_accounts(limit=10000)
            self._accounts.set_accounts(rows)
            self._log.info("Loaded %d accounts from DB", len(rows))
            self.accountsReloaded.emit()
        except Exception as exc:  # noqa: BLE001
            self._log.exception("Failed to load accounts: %s", exc)

    @Slot()
    def start_demo_task(self) -> None:
        async def factory(info: TaskInfo) -> None:
            total = 20
            info.total = total
            for i in range(1, total + 1):
                if info._cancel_event.is_set():
                    return
                await asyncio.sleep(0.25)
                self._tasks.update_progress(info.id, i, f"Step {i}/{total}")

        task_id = self._tasks.submit("Demo task (5s)", factory, total=20)
        self._log.info("Started demo task %s", task_id)

    @Slot(str)
    def cancel_task(self, task_id: str) -> None:
        self._tasks.cancel(task_id)
        self._log.info("Cancel requested for task %s", task_id)

    # ---- Import ----

    @Slot()
    def pick_import_folder(self) -> None:
        folder = QFileDialog.getExistingDirectory(
            None, "Select folder with accounts", str(Path.home())
        )
        if folder:
            self.start_import([folder])

    @Slot()
    def pick_import_archive(self) -> None:
        path, _ = QFileDialog.getOpenFileName(
            None, "Select archive", str(Path.home()),
            "Archives (*.zip);;All files (*.*)",
        )
        if path:
            self.start_import([path])

    @Slot("QVariantList")
    def start_import(self, paths: list) -> None:
        clean = [str(p) for p in paths if p]
        if not clean:
            self._log.warning("Import: empty path list")
            return

        async def factory(info: TaskInfo) -> None:
            svc = ImportService(self._db, self._tasks)
            report = await svc.import_paths(clean, task_info=info)
            info.result = report
            info.message = (
                f"Import done: +{report.added}, dupes {report.duplicates}, "
                f"broken {report.broken}, passcode {report.need_passcode}"
            )
            self._last_import_report = report

        task_id = self._tasks.submit(f"Import ({len(clean)} path(s))", factory, total=0)
        self._current_import_task_id = task_id
        self.importStarted.emit(task_id)

    @Slot()
    def save_import_report(self) -> None:
        if self._last_import_report is None:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Save import report",
            str(DATA_DIR / "import_report.txt"),
            "Text files (*.txt);;All files (*.*)",
        )
        if path:
            try:
                Path(path).write_text(self._last_import_report.summary_text(), encoding="utf-8")
            except Exception as exc:  # noqa: BLE001
                self._log.error("Failed to save report: %s", exp)

    # ---- Convert ----

    @Slot(result=str)
    def convert_output_dir(self) -> str:
        return self._convert_output_dir

    @Slot()
    def pick_convert_output_dir(self) -> None:
        folder = QFileDialog.getExistingDirectory(
            None, "Output folder for converted sessions", self._convert_output_dir
        )
        if folder:
            self._convert_output_dir = folder

    @Slot(str, bool)
    def start_convert(self, target_format: str, verify: bool = False) -> None:
        ids = self._accounts.selected_ids()
        if not ids:
            self._log.warning("Convert: no accounts selected")
            return
        target = (target_format or "").strip().lower()
        if target not in ("tdata", "telethon", "pyrogram"):
            return

        async def factory(info: TaskInfo) -> None:
            svc = ConvertService(self._db, self._tasks)
            report = await svc.convert_many(
                ids, target, self._convert_output_dir, verify=verify, task_info=info
            )
            info.result = report
            info.message = f"Convert done: ok {report.success}, failed {report.failed}"
            self._last_convert_report = report

        task_id = self._tasks.submit(
            f"Convert -> {target} ({len(ids)})", factory, total=len(ids)
        )
        self._current_convert_task_id = task_id
        self.convertStarted.emit(task_id)

    @Slot()
    def save_convert_report(self) -> None:
        if self._last_convert_report is None:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Save convert report",
            str(DATA_DIR / "convert_report.txt"),
            "Text files (*.txt);;All files (*.*)",
        )
        if path:
            try:
                Path(path).write_text(self._last_convert_report.summary_text(), encoding="utf-8")
            except Exception as exc:  # noqa: BLE001
                self._log.error("Failed to save report: %s", exp)

    # ---- Checks ----

    def _start_check(self, ids: List[int], check_spam: bool) -> None:
        if not ids:
            self._log.warning("Check: no accounts")
            return

        async def factory(info: TaskInfo) -> None:
            svc = CheckService(self._db, self._tasks, max_concurrent=10, pause_between=0.4)
            report = await svc.check_many(ids, check_spam=check_spam, task_info=info)
            info.result = report
            info.message = (
                f"Check done: active={report.active} dead={report.dead} "
                f"spam={report.spamblock} errors={report.errors}"
            )
            self._last_check_report = report

        task_id = self._tasks.submit(f"Check ({len(ids)})", factory, total=len(ids))
        self._current_check_task_id = task_id
        self.checkStarted.emit(task_id)

    @Slot(bool)
    def start_check_selected(self, check_spam: bool = True) -> None:
        ids = self._accounts.selected_ids()
        self._start_check(ids, check_spam)

    @Slot(bool)
    def start_check_all(self, check_spam: bool = True) -> None:
        async def run() -> None:
            rows = await self._db.list_accounts(limit=10000)
            ids = [int(r["id"]) for r in rows]
            self._start_check(ids, check_spam)

        asyncio.ensure_future(run())

    @Slot()
    def save_check_report(self) -> None:
        if self._last_check_report is None:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Save check report",
            str(DATA_DIR / "check_report.txt"),
            "Text files (*.txt);;All files (*.*)",
        )
        if path:
            try:
                Path(path).write_text(self._last_check_report.summary_text(), encoding="utf-8")
            except Exception as exc:  # noqa: BLE001
                self._log.error("Failed to save report: %s", exp)

    # ---- Task routing ----

    def _on_task_updated(self, task_id: str) -> None:
        info = self._tasks.get_task_info(task_id)
        if not info:
            return
        if task_id == self._current_import_task_id:
            self.importProgress.emit(info.progress, info.message or "")
        elif task_id == self._current_convert_task_id:
            self.convertProgress.emit(info.progress, info.message or "")
        elif task_id == self._current_check_task_id:
            self.checkProgress.emit(info.progress, info.message or "")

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
        elif task_id == self._current_check_task_id:
            summary = ""
            if info and isinstance(info.result, CheckReport):
                self._last_check_report = info.result
                summary = info.result.summary_text()
            elif self._last_check_report:
                summary = self._last_check_report.summary_text()
            self.checkFinished.emit(task_id, summary)
            asyncio.ensure_future(self._reload_accounts_async())


def main() -> int:
    ensure_dirs()
    setup_logging()
    log = get_logger()
    log.info("Starting application")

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

    log.info("UI loaded")

    async def _startup() -> None:
        await db.connect()
        log.info("Database connected: %s", db.db_path)
        await controller._reload_accounts_async()

    QTimer.singleShot(0, lambda: asyncio.ensure_future(_startup()))

    with loop:
        return loop.run_forever()


if __name__ == "__main__":
    sys.exit(main())
