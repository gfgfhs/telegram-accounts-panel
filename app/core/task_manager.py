"""
Background task manager with queue, concurrency limit, progress and cancellation.
"""

from __future__ import annotations

import asyncio
import uuid
from dataclasses import dataclass, field
from datetime import datetime, timezone
from enum import Enum
from typing import Any, Awaitable, Callable, Optional

from PySide6.QtCore import QObject, Signal, Slot


class TaskStatus(str, Enum):
    PENDING = "pending"
    RUNNING = "running"
    PAUSED = "paused"
    COMPLETED = "completed"
    FAILED = "failed"
    CANCELLED = "cancelled"


@dataclass
class TaskInfo:
    id: str
    name: str
    status: TaskStatus = TaskStatus.PENDING
    progress: int = 0          # 0–100
    message: str = ""
    total: int = 0
    done: int = 0
    error: Optional[str] = None
    result: Any = None         # free-form result (e.g. ImportReport)
    created_at: str = field(default_factory=lambda: datetime.now(timezone.utc).isoformat())
    started_at: Optional[str] = None
    finished_at: Optional[str] = None
    _cancel_event: asyncio.Event = field(default_factory=asyncio.Event, repr=False)
    _pause_event: asyncio.Event = field(default_factory=asyncio.Event, repr=False)

    def to_dict(self) -> dict[str, Any]:
        return {
            "id": self.id,
            "name": self.name,
            "status": self.status.value,
            "progress": self.progress,
            "message": self.message,
            "total": self.total,
            "done": self.done,
            "error": self.error,
            "created_at": self.created_at,
            "started_at": self.started_at,
            "finished_at": self.finished_at,
        }


# Type for the coroutine factory that receives a TaskInfo and must respect cancel/pause
TaskFactory = Callable[[TaskInfo], Awaitable[None]]


class TaskManager(QObject):
    """
    Manages a queue of asynchronous tasks with a concurrency semaphore.
    Emits Qt signals so the UI can react in real time.
    """

    taskAdded = Signal(str)          # task_id
    taskUpdated = Signal(str)        # task_id
    taskFinished = Signal(str)       # task_id

    def __init__(self, max_concurrent: int = 20, parent: Optional[QObject] = None) -> None:
        super().__init__(parent)
        self._max_concurrent = max_concurrent
        self._semaphore = asyncio.Semaphore(max_concurrent)
        self._tasks: dict[str, TaskInfo] = {}
        self._running: dict[str, asyncio.Task] = {}
        self._queue: asyncio.Queue[str] = asyncio.Queue()
        self._worker_started = False
        self._loop: Optional[asyncio.AbstractEventLoop] = None

    def set_loop(self, loop: asyncio.AbstractEventLoop) -> None:
        self._loop = loop

    @property
    def max_concurrent(self) -> int:
        return self._max_concurrent

    def set_max_concurrent(self, value: int) -> None:
        self._max_concurrent = max(1, value)

    @Slot(str, result="QVariant")
    def get_task(self, task_id: str):
        info = self._tasks.get(task_id)
        return info.to_dict() if info else None

    def get_task_info(self, task_id: str) -> Optional[TaskInfo]:
        """Return the full TaskInfo object (including result)."""
        return self._tasks.get(task_id)

    @Slot(result="QVariantList")
    def list_tasks(self):
        return [t.to_dict() for t in self._tasks.values()]

    def submit(
        self,
        name: str,
        factory: TaskFactory,
        total: int = 0,
    ) -> str:
        """
        Enqueue a new task. Returns the task id.
        The factory receives a TaskInfo and should periodically check
        info._cancel_event and info._pause_event.
        """
        task_id = str(uuid.uuid4())
        info = TaskInfo(id=task_id, name=name, total=total)
        self._tasks[task_id] = info
        self.taskAdded.emit(task_id)

        async def _runner() -> None:
            async with self._semaphore:
                if info._cancel_event.is_set():
                    info.status = TaskStatus.CANCELLED
                    info.finished_at = datetime.now(timezone.utc).isoformat()
                    self.taskUpdated.emit(task_id)
                    self.taskFinished.emit(task_id)
                    return

                info.status = TaskStatus.RUNNING
                info.started_at = datetime.now(timezone.utc).isoformat()
                self.taskUpdated.emit(task_id)

                try:
                    await factory(info)
                    if info._cancel_event.is_set():
                        info.status = TaskStatus.CANCELLED
                    else:
                        info.status = TaskStatus.COMPLETED
                        info.progress = 100
                except asyncio.CancelledError:
                    info.status = TaskStatus.CANCELLED
                except Exception as exc:  # noqa: BLE001
                    info.status = TaskStatus.FAILED
                    info.error = str(exc)
                finally:
                    info.finished_at = datetime.now(timezone.utc).isoformat()
                    self.taskUpdated.emit(task_id)
                    self.taskFinished.emit(task_id)
                    self._running.pop(task_id, None)

        if self._loop is None:
            raise RuntimeError("Event loop is not set on TaskManager")

        atask = asyncio.ensure_future(_runner(), loop=self._loop)
        self._running[task_id] = atask
        return task_id

    @Slot(str)
    def cancel(self, task_id: str) -> None:
        info = self._tasks.get(task_id)
        if info is None:
            return
        info._cancel_event.set()
        atask = self._running.get(task_id)
        if atask and not atask.done():
            atask.cancel()

    def update_progress(self, task_id: str, done: int, message: str = "") -> None:
        info = self._tasks.get(task_id)
        if info is None:
            return
        info.done = done
        if info.total > 0:
            info.progress = min(100, int(done / info.total * 100))
        if message:
            info.message = message
        self.taskUpdated.emit(task_id)

    def set_message(self, task_id: str, message: str) -> None:
        info = self._tasks.get(task_id)
        if info is None:
            return
        info.message = message
        self.taskUpdated.emit(task_id)
