"""
Account health checks: alive/dead, spamblock, phone, extended status.
Batch mode with TaskManager integration and concurrency limit.
"""

from __future__ import annotations

import asyncio
import re
from dataclasses import dataclass, field
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Sequence

from app.core.log import get_logger
from app.core.task_manager import TaskInfo, TaskManager
from app.services.client_factory import ManagedClient, open_client
from app.storage.db import Database

log = get_logger()


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


@dataclass
class CheckResult:
    account_id: int
    user_id: Optional[int] = None
    status: str = "unchecked"  # active, dead, spamblock, frozen, banned, need_2fa, error
    status_reason: str = ""
    phone: Optional[str] = None
    username: Optional[str] = None
    name: Optional[str] = None
    spam_until: Optional[str] = None  # ISO or free text date from SpamBot
    error: Optional[str] = None


@dataclass
class CheckReport:
    total: int = 0
    active: int = 0
    dead: int = 0
    spamblock: int = 0
    frozen: int = 0
    banned: int = 0
    need_2fa: int = 0
    errors: int = 0
    items: List[CheckResult] = field(default_factory=list)

    def summary_text(self) -> str:
        lines = [
            "Отчёт проверок",
            f"Всего:       {self.total}",
            f"Активны:    {self.active}",
            f"Слетели:     {self.dead}",
            f"Спамблок:    {self.spamblock}",
            f"Заморожены:  {self.frozen}",
            f"Забанены:    {self.banned}",
            f"Нужен 2FA:  {self.need_2fa}",
            f"Ошибки:     {self.errors}",
            "",
        ]
        for it in self.items:
            if it.status != "active":
                lines.append(
                    f"[{it.status}] id={it.account_id} uid={it.user_id} "
                    f"{it.status_reason or it.error or ''}"
                )
        return "\n".join(lines)

    def tally(self) -> None:
        self.active = self.dead = self.spamblock = 0
        self.frozen = self.banned = self.need_2fa = self.errors = 0
        for it in self.items:
            if it.status == "active":
                self.active += 1
            elif it.status == "dead":
                self.dead += 1
            elif it.status == "spamblock":
                self.spamblock += 1
            elif it.status == "frozen":
                self.frozen += 1
            elif it.status == "banned":
                self.banned += 1
            elif it.status == "need_2fa":
                self.need_2fa += 1
            else:
                self.errors += 1


# ---------------------------------------------------------------------------
# Single-account checks
# ---------------------------------------------------------------------------

async def _get_me(managed: ManagedClient) -> Any:
    if managed.kind == "telethon":
        return await managed.client.get_me()
    return await managed.client.get_me()


async def _check_alive(managed: ManagedClient, result: CheckResult) -> bool:
    """
    Try get_me. On success fill profile fields and return True.
    On auth errors set status=dead and return False.
    """
    try:
        me = await _get_me(managed)
        if me is None:
            result.status = "dead"
            result.status_reason = "get_me returned None"
            return False

        result.user_id = getattr(me, "id", None)
        result.phone = getattr(me, "phone", None) or getattr(me, "phone_number", None)
        result.username = getattr(me, "username", None)
        first = getattr(me, "first_name", None) or ""
        last = getattr(me, "last_name", None) or ""
        result.name = f"{first} {last}".strip() or None
        result.status = "active"
        result.status_reason = "OK"
        return True

    except Exception as exc:  # noqa: BLE001
        text = str(exc)
        low = text.lower()
        if any(
            k in low
            for k in (
                "authkeyunregistered",
                "auth key unregistered",
                "userdeactivated",
                "user deactivated",
                "sessionrevoked",
                "session expired",
                "authkeyduplicated",
                "authorization key",
            )
        ):
            result.status = "dead"
            result.status_reason = text[:200]
            return False
        if "password" in low or "2fa" in low or "two-step" in low or "sessionpasswordneeded" in low:
            result.status = "need_2fa"
            result.status_reason = text[:200]
            return False
        if "frozen" in low:
            result.status = "frozen"
            result.status_reason = text[:200]
            return False
        if "banned" in low or "deactivate" in low:
            result.status = "banned"
            result.status_reason = text[:200]
            return False

        result.status = "error"
        result.error = text[:300]
        result.status_reason = text[:200]
        return False


async def _check_spambot(managed: ManagedClient, result: CheckResult) -> None:
    """Talk to @SpamBot and parse restriction status."""
    try:
        if managed.kind == "telethon":
            entity = await managed.client.get_entity("SpamBot")
            await managed.client.send_message(entity, "/start")
            await asyncio.sleep(1.5)
            messages = await managed.client.get_messages(entity, limit=3)
            texts = [m.message or "" for m in messages if m and m.message]
        else:
            await managed.client.send_message("SpamBot", "/start")
            await asyncio.sleep(1.5)
            messages = []
            async for m in managed.client.get_chat_history("SpamBot", limit=3):
                messages.append(m)
            texts = [getattr(m, "text", None) or "" for m in messages]

        full = "\n".join(texts).lower()

        if any(
            p in full
            for p in (
                "good news",
                "no limits",
                "хорошие новости",
                "нет ограничений",
                "ограничений нет",
                "your account is free",
            )
        ):
            if result.status == "active":
                result.status_reason = "Нет ограничений (SpamBot)"
            return

        until = None
        m = re.search(
            r"(\d{1,2}\s+\w+\s+\d{4}|\d{4}-\d{2}-\d{2}|until[:\s]+[^\n.]+)",
            full,
            re.I,
        )
        if m:
            until = m.group(0).strip()

        if any(
            p in full
            for p in (
                "limited",
                "restrict",
                "огранич",
                "spam",
                "block",
                "заблок",
            )
        ):
            result.status = "spamblock"
            result.spam_until = until
            result.status_reason = (
                f"Спамблок" + (f" до {until}" if until else "")
            )[:200]

    except Exception as exc:  # noqa: BLE001
        log.debug("SpamBot check failed for %s: %s", result.account_id, exc)


async def check_account(
    account: dict[str, Any],
    *,
    check_spam: bool = True,
    passcode: Optional[str] = None,
) -> CheckResult:
    """Run full check pipeline for one account."""
    result = CheckResult(
        account_id=int(account["id"]),
        user_id=account.get("user_id"),
    )

    try:
        async with open_client(account, passcode=passcode) as managed:
            alive = await _check_alive(managed, result)
            if alive and check_spam:
                await _check_spambot(managed, result)

            if not result.phone and account.get("phone"):
                result.phone = account["phone"]

    except FileNotFoundError as exc:
        result.status = "error"
        result.error = str(exc)
        result.status_reason = "Сессия не найдена на диске"
    except Exception as exc:  # noqa: BLE001
        low = str(exc).lower()
        if "passcode" in low or "password" in low:
            result.status = "need_2fa"
            result.status_reason = str(exc)[:200]
        else:
            result.status = "error"
            result.error = str(exc)[:300]
            result.status_reason = str(exc)[:200]

    return result


# ---------------------------------------------------------------------------
# Batch
# ---------------------------------------------------------------------------

class CheckService:
    """Mass account checking with limited concurrency."""

    def __init__(
        self,
        db: Database,
        task_manager: Optional[TaskManager] = None,
        max_concurrent: int = 2,
        pause_between: float = 0.5,
    ) -> None:
        self.db = db
        self.tasks = task_manager
        self.max_concurrent = max_concurrent
        self.pause_between = pause_between

    async def check_many(
        self,
        account_ids: Sequence[int],
        *,
        check_spam: bool = True,
        task_info: Optional[TaskInfo] = None,
    ) -> CheckReport:
        report = CheckReport()
        sem = asyncio.Semaphore(self.max_concurrent)

        accounts: List[dict] = []
        for aid in account_ids:
            row = await self.db.get_account(int(aid))
            if row:
                accounts.append(row)
            else:
                report.items.append(
                    CheckResult(
                        account_id=int(aid),
                        status="error",
                        status_reason="Не найден в БД",
                    )
                )

        report.total = len(accounts) + len([i for i in report.items if i.status == "error"])
        if task_info:
            task_info.total = max(report.total, 1)

        done = 0
        lock = asyncio.Lock()

        async def worker(acc: dict) -> None:
            nonlocal done
            if task_info and task_info._cancel_event.is_set():
                return
            async with sem:
                if task_info and task_info._cancel_event.is_set():
                    return
                label = acc.get("phone") or acc.get("username") or acc.get("user_id") or acc["id"]
                try:
                    # Жёсткий потолок на один аккаунт — иначе UI "Python не отвечает"
                    result = await asyncio.wait_for(
                        check_account(acc, check_spam=check_spam),
                        timeout=60.0,
                    )
                except asyncio.TimeoutError:
                    result = CheckResult(
                        account_id=int(acc["id"]),
                        user_id=acc.get("user_id"),
                        status="error",
                        status_reason="Таймаут проверки (60с)",
                        error="timeout",
                    )

                # Persist to DB
                try:
                    fields: Dict[str, Any] = {
                        "status": result.status,
                        "status_reason": result.status_reason,
                        "checked_at": _now(),
                    }
                    if result.phone:
                        fields["phone"] = result.phone
                    if result.username:
                        fields["username"] = result.username
                    if result.name:
                        fields["name"] = result.name
                    if result.user_id:
                        fields["user_id"] = result.user_id
                    await self.db.update_account(result.account_id, **fields)
                except Exception as exc:  # noqa: BLE001
                    log.warning("DB update after check failed id=%s: %s", result.account_id, exc)

                async with lock:
                    report.items.append(result)
                    done += 1
                    if task_info and self.tasks:
                        self.tasks.update_progress(
                            task_info.id,
                            done,
                            f"{label}: {result.status}",
                        )

                if self.pause_between > 0:
                    await asyncio.sleep(self.pause_between)

        await asyncio.gather(*(worker(a) for a in accounts))

        report.tally()
        if task_info and self.tasks:
            self.tasks.update_progress(
                task_info.id,
                report.total,
                f"Готово: active={report.active} dead={report.dead} spam={report.spamblock}",
            )
        return report
