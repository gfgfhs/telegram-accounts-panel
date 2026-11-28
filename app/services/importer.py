"""
High-level import service: discover → detect → read → store → report.
Integrates with TaskManager for progress and cancellation.
"""

from __future__ import annotations

import asyncio
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Callable, List, Optional, Sequence

from app.core.log import get_logger
from app.core.task_manager import TaskInfo, TaskManager
from app.services.archive import extract_archive, scan_archive
from app.services.format_detect import detect_format
from app.services.scanner import Candidate, find_candidates, find_candidates_many
from app.services.session_reader import SessionMeta, read_session
from app.services.session_storage import store_candidate
from app.services.tdata_reader import TDataMeta, read_tdata
from app.storage.db import Database

log = get_logger()


@dataclass
class ImportItemResult:
    path: str
    format: str
    user_id: Optional[int] = None
    phone: Optional[str] = None
    status: str = "ok"  # ok | duplicate | broken | need_passcode
    reason: Optional[str] = None
    account_id: Optional[int] = None


@dataclass
class ImportReport:
    found: int = 0
    added: int = 0
    duplicates: int = 0
    broken: int = 0
    need_passcode: int = 0
    items: List[ImportItemResult] = field(default_factory=list)

    def summary_text(self) -> str:
        lines = [
            "Отчёт импорта",
            f"Найдено:        {self.found}",
            f"Добавлено:      {self.added}",
            f"Дубли:          {self.duplicates}",
            f"Битые:          {self.broken}",
            f"Нужен пароль:   {self.need_passcode}",
            "",
        ]
        for it in self.items:
            if it.status != "ok":
                lines.append(f"[{it.status}] {it.path} — {it.reason or ''}")
        return "\n".join(lines)


class ImportService:
    """Orchestrates the full import pipeline."""

    def __init__(self, db: Database, task_manager: Optional[TaskManager] = None) -> None:
        self.db = db
        self.tasks = task_manager

    async def import_paths(
        self,
        paths: Sequence[str | Path],
        *,
        passcodes: Optional[dict[str, str]] = None,
        task_info: Optional[TaskInfo] = None,
        progress_cb: Optional[Callable[[int, int, str], None]] = None,
    ) -> ImportReport:
        """
        Import accounts from folders and/or zip archives.

        passcodes: optional mapping {absolute_path_str: passcode} for protected tdata.
        """
        passcodes = passcodes or {}
        report = ImportReport()

        # 1. Discover candidates
        candidates: List[Candidate] = []
        archive_paths = []
        folder_paths = []

        for raw in paths:
            p = Path(raw)
            if not p.exists():
                report.items.append(
                    ImportItemResult(
                        path=str(p),
                        format="unknown",
                        status="broken",
                        reason="Путь не существует",
                    )
                )
                report.broken += 1
                continue
            if p.is_file() and p.suffix.lower() == ".zip":
                archive_paths.append(p)
            else:
                folder_paths.append(p)

        if folder_paths:
            candidates.extend(find_candidates_many(folder_paths))

        for arch in archive_paths:
            try:
                # scan_archive extracts temporarily and runs find_candidates
                found = await asyncio.to_thread(scan_archive, arch)
                candidates.extend(found)
            except Exception as exc:  # noqa: BLE001
                report.items.append(
                    ImportItemResult(
                        path=str(arch),
                        format="archive",
                        status="broken",
                        reason=f"Ошибка архива: {exc}",
                    )
                )
                report.broken += 1

        # Deduplicate by resolved path
        seen_paths: set[Path] = set()
        unique: List[Candidate] = []
        for c in candidates:
            rp = c.path.resolve()
            if rp not in seen_paths:
                seen_paths.add(rp)
                unique.append(c)
        candidates = unique
        report.found = len(candidates)

        if task_info:
            task_info.total = max(len(candidates), 1)

        # 2. Process each candidate
        for idx, cand in enumerate(candidates):
            if task_info and task_info._cancel_event.is_set():
                break

            msg = f"Обработка {cand.path.name}"
            if progress_cb:
                progress_cb(idx, len(candidates), msg)
            if task_info and self.tasks:
                self.tasks.update_progress(task_info.id, idx, msg)

            item = await self._process_one(cand, passcodes)
            report.items.append(item)

            if item.status == "ok":
                report.added += 1
            elif item.status == "duplicate":
                report.duplicates += 1
            elif item.status == "need_passcode":
                report.need_passcode += 1
            else:
                report.broken += 1

        if task_info and self.tasks:
            self.tasks.update_progress(
                task_info.id,
                len(candidates),
                f"Готово: +{report.added}, дубли {report.duplicates}, битые {report.broken}",
            )

        return report

    async def _process_one(
        self,
        cand: Candidate,
        passcodes: dict[str, str],
    ) -> ImportItemResult:
        path = cand.path
        fmt = detect_format(path)

        if fmt == "unknown":
            return ImportItemResult(
                path=str(path),
                format="unknown",
                status="broken",
                reason="Неизвестный формат",
            )

        user_id: Optional[int] = None
        phone: Optional[str] = None
        username: Optional[str] = None
        name: Optional[str] = None

        # --- Read metadata ---
        if fmt == "tdata":
            pc = passcodes.get(str(path.resolve())) or passcodes.get(str(path))
            meta: TDataMeta = await asyncio.to_thread(read_tdata, path, pc)
            if meta.error:
                status = "need_passcode" if meta.has_passcode else "broken"
                return ImportItemResult(
                    path=str(path),
                    format="tdata",
                    status=status,
                    reason=meta.error,
                )
            user_id = meta.user_id
            phone = meta.phone
            username = meta.username
            name = meta.name

        elif fmt in ("telethon", "pyrogram"):
            meta_s: SessionMeta = await asyncio.to_thread(read_session, path)
            if meta_s.error:
                return ImportItemResult(
                    path=str(path),
                    format=fmt,
                    status="broken",
                    reason=meta_s.error,
                )
            user_id = meta_s.user_id
            # phone/username usually not present offline for pure .session

        # --- Duplicate check ---
        if user_id is not None:
            existing = await self.db.get_by_user_id(user_id)
            if existing:
                return ImportItemResult(
                    path=str(path),
                    format=fmt,
                    user_id=user_id,
                    phone=phone,
                    status="duplicate",
                    reason=f"Уже есть в базе (id={existing['id']})",
                    account_id=existing["id"],
                )

        # --- Store files ---
        try:
            dest, rel_path = await asyncio.to_thread(
                store_candidate, path, fmt=fmt, user_id=user_id
            )
        except Exception as exc:  # noqa: BLE001
            log.exception("Ошибка копирования сессии %s", path)
            return ImportItemResult(
                path=str(path),
                format=fmt,
                user_id=user_id,
                status="broken",
                reason=f"Ошибка копирования: {exc}",
            )

        # --- Write to DB ---
        try:
            account_id = await self.db.add_account(
                user_id=user_id,
                phone=phone,
                username=username,
                name=name,
                format=fmt,
                session_path=rel_path,
                status="unchecked",
            )
        except Exception as exc:  # noqa: BLE001
            # Likely UNIQUE constraint on user_id (race)
            log.warning("DB insert failed for %s: %s", path, exc)
            return ImportItemResult(
                path=str(path),
                format=fmt,
                user_id=user_id,
                status="duplicate",
                reason=str(exc),
            )

        return ImportItemResult(
            path=str(path),
            format=fmt,
            user_id=user_id,
            phone=phone,
            status="ok",
            account_id=account_id,
        )


async def run_import_task(
    db: Database,
    task_manager: TaskManager,
    paths: Sequence[str | Path],
    passcodes: Optional[dict[str, str]] = None,
) -> str:
    """
    Submit an import job to TaskManager and return the task id.
    """

    async def factory(info: TaskInfo) -> None:
        svc = ImportService(db, task_manager)
        report = await svc.import_paths(paths, passcodes=passcodes, task_info=info)
        info.message = (
            f"И intermпорт завершён: +{report.added}, "
            f"дубли {report.duplicates}, битые {report.broken}, "
            f"пароль {report.need_passcode}"
        )
        # Store report text on the task for UI retrieval if needed
        info.result = report  # type: ignore[attr-defined]

    task_id = task_manager.submit(
        f"Импорт ({len(paths)} путь/ей)",
        factory,
        total=0,
    )
    return task_id
