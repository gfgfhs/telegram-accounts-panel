"""
Mass and single messaging: text / media, delays, FloodWait, multi-account.
"""

from __future__ import annotations

import asyncio
import random
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, List, Optional, Sequence

from app.core.log import get_logger
from app.core.task_manager import TaskInfo, TaskManager
from app.services.client_factory import open_client
from app.storage.db import Database

log = get_logger()


@dataclass
class SendItemResult:
    account_id: int
    target: str
    ok: bool
    message: str = ""


@dataclass
class MailReport:
    total: int = 0
    success: int = 0
    failed: int = 0
    flood_waits: int = 0
    items: List[SendItemResult] = field(default_factory=list)

    def summary_text(self) -> str:
        lines = [
            "Отчёт рассылки",
            f"Всего:       {self.total}",
            f"Успешно:    {self.success}",
            f"Ошибок:     {self.failed}",
            f"FloodWait:   {self.flood_waits}",
            "",
        ]
        for it in self.items:
            if not it.ok:
                lines.append(f"[ERR] acc={it.account_id} -> {it.target}: {it.message}")
        return "\n".join(lines)


def _parse_targets(raw: str) -> List[str]:
    """Split recipients by newline / comma / semicolon."""
    out: List[str] = []
    for line in raw.replace(";", "\n").replace(",", "\n").splitlines():
        t = line.strip()
        if t:
            out.append(t)
    # dedupe keep order
    return list(dict.fromkeys(out))


async def _resolve_peer(managed, target: str) -> Any:
    """Resolve username / phone / id to a peer entity."""
    t = target.strip()
    if managed.kind == "telethon":
        if t.startswith("+"):
            return await managed.client.get_entity(t)
        if t.lstrip("-").isdigit():
            return await managed.client.get_entity(int(t))
        return await managed.client.get_entity(t)
    # pyrogram
    if t.lstrip("-").isdigit():
        return int(t)
    return t


async def _send_one(
    managed,
    target: str,
    text: str,
    media_path: Optional[str],
) -> None:
    peer = await _resolve_peer(managed, target)
    path = Path(media_path) if media_path else None

    if managed.kind == "telethon":
        if path and path.is_file():
            await managed.client.send_file(peer, str(path), caption=text or None)
        else:
            await managed.client.send_message(peer, text)
    else:
        if path and path.is_file():
            await managed.client.send_photo(peer, str(path), caption=text or None)
        else:
            await managed.client.send_message(peer, text)


async def _send_with_flood_retry(
    managed,
    target: str,
    text: str,
    media_path: Optional[str],
    max_retries: int = 3,
) -> tuple[bool, str, int]:
    """
    Returns (ok, message, flood_wait_count).
    On FloodWait sleeps and retries up to max_retries.
    """
    flood_count = 0
    last_err = ""

    for attempt in range(max_retries + 1):
        try:
            await _send_one(managed, target, text, media_path)
            return True, "ok", flood_count
        except Exception as err:  # noqa: BLE001
            last_err = str(err)
            low = last_err.lower()

            # Telethon FloodWaitError has .seconds
            seconds = getattr(err, "seconds", None)
            if seconds is None and "flood" in low:
                # try parse "A wait of N seconds is required"
                import re

                m = re.search(r"(\d+)\s*sec", last_err, re.I)
                seconds = int(m.group(1)) if m else None

            if seconds is not None and attempt < max_retries:
                wait = int(seconds) + 1
                flood_count += 1
                log.info("FloodWait %ss for %s (attempt %s)", wait, target, attempt + 1)
                await asyncio.sleep(wait)
                continue

            return False, last_err[:200], flood_count

    return False, last_err[:200], flood_count


class MailService:
    def __init__(
        self,
        db: Database,
        task_manager: Optional[TaskManager] = None,
    ) -> None:
        self.db = db
        self.tasks = task_manager

    async def send_campaign(
        self,
        account_ids: Sequence[int],
        targets_raw: str,
        text: str,
        *,
        media_path: Optional[str] = None,
        delay_min: float = 1.0,
        delay_max: float = 3.0,
        rotate_accounts: bool = True,
        task_info: Optional[TaskInfo] = None,
    ) -> MailReport:
        """
        Send text (and optional media) to each target.

        If rotate_accounts: cycle through accounts for successive targets.
        Else: each account sends to all targets (N accounts * M targets).
        """
        targets = _parse_targets(targets_raw)
        report = MailReport()

        accounts: List[dict] = []
        for aid in account_ids:
            row = await self.db.get_account(int(aid))
            if row:
                accounts.append(row)

        if not accounts:
            report.total = 0
            return report
        if not targets:
            report.total = 0
            return report
        if not (text or "").strip() and not (media_path and Path(media_path).is_file()):
            report.total = 0
            return report

        # Build job list: (account, target)
        jobs: List[tuple[dict, str]] = []
        if rotate_accounts:
            for i, target in enumerate(targets):
                acc = accounts[i % len(accounts)]
                jobs.append((acc, target))
        else:
            for acc in accounts:
                for target in targets:
                    jobs.append((acc, target))

        report.total = len(jobs)
        if task_info:
            task_info.total = max(report.total, 1)

        # Keep one open client per account_id to avoid reconnect spam
        open_clients: dict[int, Any] = {}

        async def get_managed(acc: dict):
            aid = int(acc["id"])
            if aid not in open_clients:
                # manual open without context for reuse
                from app.services.client_factory import get_client

                open_clients[aid] = await get_client(acc)
            return open_clients[aid]

        try:
            for idx, (acc, target) in enumerate(jobs):
                if task_info and task_info._cancel_event.is_set():
                    break

                label = f"acc={acc.get('phone') or acc['id']} -> {target}"
                try:
                    managed = await get_managed(acc)
                    ok, msg, floods = await _send_with_flood_retry(
                        managed, target, text, media_path
                    )
                    report.flood_waits += floods
                    report.items.append(
                        SendItemResult(int(acc["id"]), target, ok, msg)
                    )
                    if ok:
                        report.success += 1
                    else:
                        report.failed += 1
                except Exception as err:  # noqa: BLE001
                    report.items.append(
                        SendItemResult(int(acc["id"]), target, False, str(err)[:200])
                    )
                    report.failed += 1
                    msg = str(err)[:80]

                if task_info and self.tasks:
                    self.tasks.update_progress(
                        task_info.id,
                        idx + 1,
                        f"{label}: {'ok' if report.items[-1].ok else msg}",
                    )

                # delay between sends
                if idx < len(jobs) - 1:
                    dmin = max(0.0, float(delay_min))
                    dmax = max(dmin, float(delay_max))
                    await asyncio.sleep(random.uniform(dmin, dmax))
        finally:
            for managed in open_clients.values():
                try:
                    await managed.disconnect()
                except Exception:  # noqa: BLE001
                    pass

        if task_info and self.tasks:
            self.tasks.update_progress(
                task_info.id,
                report.total,
                f"Done: ok={report.success} fail={report.failed} flood={report.flood_waits}",
            )
        return report
