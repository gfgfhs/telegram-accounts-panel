"""
Entry point for the Telegram Accounts Panel application.
Portable Windows desktop application for mass management of Telegram accounts.
"""

from __future__ import annotations

import sys
import asyncio
from datetime import datetime
from pathlib import Path
from typing import List, Optional

from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtCore import QUrl, QObject, Slot, Signal, QTimer
from PySide6.QtWidgets import QApplication, QFileDialog
import qasync

from app.core.paths import ensure_dirs, DATA_DIR, QML_DIR
from app.core.log import setup_logging, get_logger, get_emitter
from app.core.task_manager import TaskManager, TaskInfo
from app.core.settings import SettingsStore, AppSettings
from app.ui.accounts_model import AccountsModel
from app.storage.db import Database
from app.services.importer import ImportService, ImportReport
from app.services.converter import ConvertService, ConvertReport
from app.services.checker import CheckService, CheckReport
from app.services.account_manager import AccountManager
from app.services.mailer import MailService, MailReport


class AppController(QObject):
    importStarted = Signal(str)
    importFinished = Signal(str, str)
    importProgress = Signal(int, str)

    convertStarted = Signal(str)
    convertFinished = Signal(str, str)
    convertProgress = Signal(int, str)

    checkStarted = Signal(str)
    checkFinished = Signal(str, str)
    checkProgress = Signal(int, str)

    manageStatus = Signal(str)
    manageBusy = Signal(bool)
    sessionsListed = Signal(str)
    codesFetched = Signal(str)

    mailStarted = Signal(str)
    mailFinished = Signal(str, str)
    mailProgress = Signal(int, str)
    mailMediaPicked = Signal(str)

    settingsLoaded = Signal(int, int, float, float, float, bool, str, str)
    settingsStatus = Signal(str)

    accountsReloaded = Signal()

    def __init__(
        self,
        accounts_model: AccountsModel,
        task_manager: TaskManager,
        db: Database,
        settings_store: SettingsStore,
        parent: QObject | None = None,
    ) -> None:
        super().__init__(parent)
        self._accounts = accounts_model
        self._tasks = task_manager
        self._db = db
        self._settings_store = settings_store
        self._settings = settings_store.load()
        self._mgr = AccountManager(db, task_manager)
        self._log = get_logger()
        self._last_import_report: Optional[ImportReport] = None
        self._last_convert_report: Optional[ConvertReport] = None
        self._last_check_report: Optional[CheckReport] = None
        self._last_mail_report: Optional[MailReport] = None
        self._current_import_task_id: Optional[str] = None
        self._current_convert_task_id: Optional[str] = None
        self._current_check_task_id: Optional[str] = None
        self._current_profile_task_id: Optional[str] = None
        self._current_mail_task_id: Optional[str] = None
        self._convert_output_dir: str = (
            self._settings.convert_output_dir
            or str(DATA_DIR / "export")
        )
        self._mail_media_path: str = ""
        self._telegram_exe = self._settings.telegram_exe_path or ""

        self._tasks.taskUpdated.connect(self._on_task_updated)
        self._tasks.taskFinished.connect(self._on_task_finished)

    def _selected_ids(self) -> List[int]:
        return list(self._accounts.selected_ids())

    async def _first_selected_account(self):
        ids = self._selected_ids()
        if not ids:
            return None
        return await self._db.get_account(int(ids[0]))

    # ---- Settings ----

    @Slot()
    def load_settings_to_ui(self) -> None:
        s = self._settings
        self.settingsLoaded.emit(
            int(s.max_concurrent_tasks),
            int(s.max_concurrent_checks),
            float(s.check_pause_sec),
            float(s.mail_delay_min),
            float(s.mail_delay_max),
            bool(s.mail_rotate_accounts),
            s.telegram_exe_path or "",
            s.convert_output_dir or self._convert_output_dir,
        )

    @Slot(int, int, float, float, float, bool, str, str)
    def save_settings(
        self,
        max_tasks: int,
        max_checks: int,
        check_pause: float,
        mail_min: float,
        mail_max: float,
        mail_rotate: bool,
        telegram_path: str,
        convert_dir: str,
    ) -> None:
        self._settings = self._settings_store.update(
            max_concurrent_tasks=int(max_tasks),
            max_concurrent_checks=int(max_checks),
            check_pause_sec=float(check_pause),
            mail_delay_min=float(mail_min),
            mail_delay_max=float(mail_max),
            mail_rotate_accounts=bool(mail_rotate),
            telegram_exe_path=(telegram_path or "").strip(),
            convert_output_dir=(convert_dir or "").strip(),
        )
        if self._settings.convert_output_dir:
            self._convert_output_dir = self._settings.convert_output_dir
        self._telegram_exe = self._settings.telegram_exe_path
        self.settingsStatus.emit("Настройки сохранены")
        self._log.info("Settings saved")

    @Slot()
    def reset_settings(self) -> None:
        self._settings = AppSettings()
        self._settings_store.save(self._settings)
        self._convert_output_dir = str(DATA_DIR / "export")
        self._telegram_exe = ""
        self.load_settings_to_ui()
        self.settingsStatus.emit("Сброшено к значениям по умолчанию")

    @Slot()
    def pick_telegram_exe(self) -> None:
        path, _ = QFileDialog.getOpenFileName(
            None,
            "Telegram.exe",
            str(Path.home()),
            "Executable (*.exe);;All (*.*)",
        )
        if path:
            self._telegram_exe = path
            self._settings = self._settings_store.update(telegram_exe_path=path)
            self.load_settings_to_ui()
            self.settingsStatus.emit(f"Telegram.exe: {path}")

    # ---- Accounts ----

    @Slot()
    def load_test_accounts(self) -> None:
        self._accounts.generate_test_data(500)

    @Slot()
    def reload_accounts(self) -> None:
        asyncio.ensure_future(self._reload_accounts_async())

    async def _reload_accounts_async(self) -> None:
        try:
            if self._db._conn is None:
                await self._db.connect()
            rows = await self._db.list_accounts(limit=10000)
            self._accounts.set_accounts(rows)
            self.accountsReloaded.emit()
        except Exception as err:  # noqa: BLE001
            self._log.exception("Failed to load accounts: %s", err)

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

        self._tasks.submit("Demo task (5s)", factory, total=20)

    @Slot(str)
    def cancel_task(self, task_id: str) -> None:
        self._tasks.cancel(task_id)

    # ---- Import ----

    @Slot()
    def pick_import_folder(self) -> None:
        folder = QFileDialog.getExistingDirectory(None, "Select folder", str(Path.home()))
        if folder:
            self.start_import([folder])

    @Slot()
    def pick_import_archive(self) -> None:
        path, _ = QFileDialog.getOpenFileName(
            None, "Select archive", str(Path.home()), "Archives (*.zip);;All files (*.*)"
        )
        if path:
            self.start_import([path])

    @Slot("QVariantList")
    def start_import(self, paths: list) -> None:
        clean = [str(p) for p in paths if p]
        if not clean:
            return

        async def factory(info: TaskInfo) -> None:
            svc = ImportService(self._db, self._tasks)
            report = await svc.import_paths(clean, task_info=info)
            info.result = report
            self._last_import_report = report

        tid = self._tasks.submit(f"Import ({len(clean)})", factory, total=0)
        self._current_import_task_id = tid
        self.importStarted.emit(tid)

    @Slot()
    def save_import_report(self) -> None:
        if not self._last_import_report:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Save report", str(DATA_DIR / "import_report.txt"), "Text (*.txt)"
        )
        if path:
            Path(path).write_text(self._last_import_report.summary_text(), encoding="utf-8")

    # ---- Convert ----

    @Slot(result=str)
    def convert_output_dir(self) -> str:
        return self._convert_output_dir

    @Slot()
    def pick_convert_output_dir(self) -> None:
        folder = QFileDialog.getExistingDirectory(None, "Output folder", self._convert_output_dir)
        if folder:
            self._convert_output_dir = folder
            self._settings = self._settings_store.update(convert_output_dir=folder)
            self.load_settings_to_ui()

    @Slot(str, bool)
    def start_convert(self, target_format: str, verify: bool = False) -> None:
        ids = self._selected_ids()
        if not ids:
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
            self._last_convert_report = report

        tid = self._tasks.submit(f"Convert -> {target}", factory, total=len(ids))
        self._current_convert_task_id = tid
        self.convertStarted.emit(tid)

    @Slot()
    def save_convert_report(self) -> None:
        if not self._last_convert_report:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Save report", str(DATA_DIR / "convert_report.txt"), "Text (*.txt)"
        )
        if path:
            Path(path).write_text(self._last_convert_report.summary_text(), encoding="utf-8")

    # ---- Checks ----

    def _start_check(self, ids: List[int], check_spam: bool) -> None:
        if not ids:
            return
        max_c = int(self._settings.max_concurrent_checks)
        pause = float(self._settings.check_pause_sec)

        async def factory(info: TaskInfo) -> None:
            svc = CheckService(
                self._db, self._tasks, max_concurrent=max_c, pause_between=pause
            )
            report = await svc.check_many(ids, check_spam=check_spam, task_info=info)
            info.result = report
            self._last_check_report = report

        tid = self._tasks.submit(f"Check ({len(ids)})", factory, total=len(ids))
        self._current_check_task_id = tid
        self.checkStarted.emit(tid)

    @Slot(bool)
    def start_check_selected(self, check_spam: bool = True) -> None:
        self._start_check(self._selected_ids(), check_spam)

    @Slot(bool)
    def start_check_all(self, check_spam: bool = True) -> None:
        async def run() -> None:
            rows = await self._db.list_accounts(limit=10000)
            self._start_check([int(r["id"]) for r in rows], check_spam)

        asyncio.ensure_future(run())

    @Slot()
    def save_check_report(self) -> None:
        if not self._last_check_report:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Save report", str(DATA_DIR / "check_report.txt"), "Text (*.txt)"
        )
        if path:
            Path(path).write_text(self._last_check_report.summary_text(), encoding="utf-8")

    # ---- Manage ----

    @Slot(str)
    def set_group_selected(self, grp: str) -> None:
        ids = self._selected_ids()
        if not ids:
            self.manageStatus.emit("No accounts selected")
            return
        self.manageBusy.emit(True)

        async def run() -> None:
            report = await self._mgr.set_group_many(ids, grp)
            await self._reload_accounts_async()
            self.manageStatus.emit(f"Group set: ok={report.success} failed={report.failed}")
            self.manageBusy.emit(False)

        asyncio.ensure_future(run())

    @Slot(str)
    def add_tags_selected(self, tags: str) -> None:
        ids = self._selected_ids()
        if not ids:
            self.manageStatus.emit("No accounts selected")
            return
        self.manageBusy.emit(True)

        async def run() -> None:
            report = await self._mgr.add_tags_many(ids, tags)
            await self._reload_accounts_async()
            self.manageStatus.emit(f"Tags added: ok={report.success} failed={report.failed}")
            self.manageBusy.emit(False)

        asyncio.ensure_future(run())

    @Slot(str)
    def save_note_first_selected(self, note: str) -> None:
        ids = self._selected_ids()
        if not ids:
            self.manageStatus.emit("No accounts selected")
            return
        self.manageBusy.emit(True)

        async def run() -> None:
            ok = await self._mgr.update_metadata(int(ids[0]), note=note)
            await self._reload_accounts_async()
            self.manageStatus.emit("Note saved" if ok else "Failed to save note")
            self.manageBusy.emit(False)

        asyncio.ensure_future(run())

    @Slot(str, str, str)
    def update_profile_selected(self, first_name: str, last_name: str, about: str) -> None:
        ids = self._selected_ids()
        if not ids:
            self.manageStatus.emit("No accounts selected")
            return

        fn = first_name.strip() or None
        ln = last_name.strip() or None
        ab = about.strip() or None

        async def factory(info: TaskInfo) -> None:
            report = await self._mgr.update_profile_many(
                ids, first_name=fn, last_name=ln, about=ab, task_info=info
            )
            info.result = report
            info.message = f"Profile: ok={report.success} failed={report.failed}"

        tid = self._tasks.submit(f"Update profile ({len(ids)})", factory, total=len(ids))
        self._current_profile_task_id = tid
        self.manageBusy.emit(True)
        self.manageStatus.emit("Profile update started...")

    @Slot()
    def list_sessions_first_selected(self) -> None:
        self.manageBusy.emit(True)

        async def run() -> None:
            acc = await self._first_selected_account()
            if not acc:
                self.manageStatus.emit("No account selected")
                self.manageBusy.emit(False)
                return
            try:
                sessions = await self._mgr.list_sessions(acc)
                lines = []
                for s in sessions:
                    cur = " [current]" if s.current else ""
                    lines.append(
                        f"{s.device} | {s.platform} | {s.app_name} {s.app_version} | "
                        f"{s.ip} {s.country}{cur} hash={s.hash}"
                    )
                self.sessionsListed.emit("\n".join(lines) if lines else "(no sessions)")
                self.manageStatus.emit(f"Sessions: {len(sessions)}")
            except Exception as err:  # noqa: BLE001
                self.manageStatus.emit(f"Sessions error: {err}")
            finally:
                self.manageBusy.emit(False)

        asyncio.ensure_future(run())

    @Slot()
    def terminate_other_sessions_first(self) -> None:
        self.manageBusy.emit(True)

        async def run() -> None:
            acc = await self._first_selected_account()
            if not acc:
                self.manageStatus.emit("No account selected")
                self.manageBusy.emit(False)
                return
            try:
                n = await self._mgr.terminate_other_sessions(acc)
                self.manageStatus.emit(f"Terminated {n} other session(s)")
            except Exception as err:  # noqa: BLE001
                self.manageStatus.emit(f"Terminate error: {err}")
            finally:
                self.manageBusy.emit(False)

        asyncio.ensure_future(run())

    @Slot()
    def fetch_codes_first_selected(self) -> None:
        self.manageBusy.emit(True)

        async def run() -> None:
            acc = await self._first_selected_account()
            if not acc:
                self.manageStatus.emit("No account selected")
                self.manageBusy.emit(False)
                return
            try:
                codes = await self._mgr.fetch_login_codes(acc)
                if not codes:
                    self.codesFetched.emit("(кодов в чате 777000 не найдено)")
                else:
                    lines = []
                    for c in codes:
                        if c.date:
                            try:
                                ts = datetime.fromtimestamp(c.date).strftime("%d.%m.%Y %H:%M:%S")
                            except (OSError, ValueError, OverflowError):
                                ts = str(c.date)
                        else:
                            ts = "—"
                        lines.append(f"{c.code}  |  {ts}  |  {c.message[:70]}")
                    self.codesFetched.emit("\n".join(lines))
                self.manageStatus.emit(f"Кодов найдено: {len(codes)}")
            except Exception as err:  # noqa: BLE001
                self.manageStatus.emit(f"Codes error: {err}")
            finally:
                self.manageBusy.emit(False)

        asyncio.ensure_future(run())

    @Slot()
    def launch_portable_first_selected(self) -> None:
        async def run() -> None:
            acc = await self._first_selected_account()
            if not acc:
                self.manageStatus.emit("No account selected")
                return
            exe = self._telegram_exe or None
            res = self._mgr.launch_portable(acc, telegram_exe=exe)
            self.manageStatus.emit(res.message if res.ok else f"Error: {res.message}")

        asyncio.ensure_future(run())

    # ---- Mailing ----

    @Slot()
    def pick_mail_media(self) -> None:
        path, _ = QFileDialog.getOpenFileName(
            None,
            "Select media",
            str(Path.home()),
            "Media (*.jpg *.jpeg *.png *.gif *.webp *.mp4 *.pdf);;All (*.*)",
        )
        if path:
            self._mail_media_path = path
            self.mailMediaPicked.emit(path)

    @Slot()
    def clear_mail_media(self) -> None:
        self._mail_media_path = ""
        self.mailMediaPicked.emit("")

    @Slot(str, str, float, float, bool)
    def start_mailing(
        self,
        targets: str,
        text: str,
        delay_min: float = 1.5,
        delay_max: float = 4.0,
        rotate: bool = True,
    ) -> None:
        ids = self._selected_ids()
        if not ids:
            return
        if not (targets or "").strip():
            return
        if not (text or "").strip() and not self._mail_media_path:
            return

        media = self._mail_media_path or None

        async def factory(info: TaskInfo) -> None:
            svc = MailService(self._db, self._tasks)
            report = await svc.send_campaign(
                ids,
                targets,
                text or "",
                media_path=media,
                delay_min=float(delay_min),
                delay_max=float(delay_max),
                rotate_accounts=bool(rotate),
                task_info=info,
            )
            info.result = report
            info.message = f"Mail done: ok={report.success} fail={report.failed}"
            self._last_mail_report = report

        tid = self._tasks.submit(f"Mailing ({len(ids)})", factory, total=0)
        self._current_mail_task_id = tid
        self.mailStarted.emit(tid)

    @Slot()
    def save_mail_report(self) -> None:
        if not self._last_mail_report:
            return
        path, _ = QFileDialog.getSaveFileName(
            None, "Save report", str(DATA_DIR / "mail_report.txt"), "Text (*.txt)"
        )
        if path:
            Path(path).write_text(self._last_mail_report.summary_text(), encoding="utf-8")

    # ---- Task signals ----

    def _on_task_updated(self, task_id: str) -> None:
        info = self._tasks.get_task_info(task_id)
        if not info:
            return
        # progress уже 0–100
        pct = int(info.progress)
        msg = info.message or ""
        if task_id == self._current_import_task_id:
            self.importProgress.emit(pct, msg)
        elif task_id == self._current_convert_task_id:
            self.convertProgress.emit(pct, msg)
        elif task_id == self._current_check_task_id:
            self.checkProgress.emit(pct, msg)
        elif task_id == self._current_mail_task_id:
            self.mailProgress.emit(pct, msg)

    def _on_task_finished(self, task_id: str) -> None:
        info = self._tasks.get_task_info(task_id)
        if not info:
            return
        report = getattr(info, "result", None)
        summary = ""
        if report is not None and hasattr(report, "summary_text"):
            summary = report.summary_text()
        elif info.message:
            summary = info.message

        if task_id == self._current_import_task_id:
            self.importFinished.emit(task_id, summary)
            self._current_import_task_id = None
            asyncio.ensure_future(self._reload_accounts_async())
        elif task_id == self._current_convert_task_id:
            self.convertFinished.emit(task_id, summary)
            self._current_convert_task_id = None
        elif task_id == self._current_check_task_id:
            self.checkFinished.emit(task_id, summary)
            self._current_check_task_id = None
            asyncio.ensure_future(self._reload_accounts_async())
        elif task_id == self._current_mail_task_id:
            self.mailFinished.emit(task_id, summary)
            self._current_mail_task_id = None
        elif task_id == self._current_profile_task_id:
            self.manageBusy.emit(False)
            self.manageStatus.emit(summary or "Profile done")
            self._current_profile_task_id = None
            asyncio.ensure_future(self._reload_accounts_async())


def main() -> int:
    ensure_dirs()
    setup_logging()
    log = get_logger()
    log.info("Starting Telegram Accounts Panel")
    log.info("QML dir: %s", QML_DIR)

    app = QApplication(sys.argv)
    app.setApplicationName("TG Panel")
    app.setOrganizationName("TGPanel")

    loop = qasync.QEventLoop(app)
    asyncio.set_event_loop(loop)

    db = Database()
    settings_store = SettingsStore()
    task_manager = TaskManager()
    task_manager.set_loop(loop)
    accounts_model = AccountsModel()
    controller = AppController(accounts_model, task_manager, db, settings_store)

    engine = QQmlApplicationEngine()
    engine.addImportPath(str(QML_DIR))
    engine.rootContext().setContextProperty("appController", controller)
    engine.rootContext().setContextProperty("accountsModel", accounts_model)
    engine.rootContext().setContextProperty("taskManager", task_manager)
    engine.rootContext().setContextProperty("logEmitter", get_emitter())

    qml_main = QML_DIR / "main.qml"
    if not qml_main.is_file():
        log.error("QML not found: %s", qml_main)
        log.error("Expected structure: app/ui/qml/main.qml next to main.py")
        return 1

    engine.load(QUrl.fromLocalFile(str(qml_main)))
    if not engine.rootObjects():
        log.error("Failed to load QML from %s", qml_main)
        return 1

    async def _startup() -> None:
        try:
            await db.connect()
            log.info("Database connected: %s", db.db_path)
            await controller._reload_accounts_async()
            controller.load_settings_to_ui()
        except Exception as err:  # noqa: BLE001
            log.exception("Startup failed: %s", err)

    # Запускаем init после старта loop
    QTimer.singleShot(0, lambda: asyncio.ensure_future(_startup()))

    with loop:
        return loop.run_forever()


if __name__ == "__main__":
    sys.exit(main())
