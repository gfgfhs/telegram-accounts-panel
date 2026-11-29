"""
QAbstractListModel exposing accounts to QML.

Хранит полный список аккаунтов, фильтрует (поиск / статус / группа) и сортирует
в Python, выбор хранится по id аккаунта и переживает перезагрузку списка.
"""

from __future__ import annotations

import random
from datetime import datetime
from typing import Any, Callable, Optional

from PySide6.QtCore import (
    Property,
    QAbstractListModel,
    QModelIndex,
    QObject,
    Qt,
    Signal,
    Slot,
)

_STATUS_ALIASES = {"banned": "frozen", "unknown": "unchecked", "": "unchecked"}

# ключ сортировки из QML -> поле в БД
SORT_FIELDS = {
    "phone": "phone",
    "username": "username",
    "name": "name",
    "format": "format",
    "status": "status",
    "group": "grp",
    "checked": "checked_at",
}


def _norm_status(raw: Any) -> str:
    s = (raw or "").strip().lower() if isinstance(raw, str) else ""
    return _STATUS_ALIASES.get(s, s)


def _fmt_dt(iso: Any) -> str:
    if not iso:
        return ""
    try:
        dt = datetime.fromisoformat(str(iso))
        if dt.tzinfo is not None:
            dt = dt.astimezone()
        return dt.strftime("%d.%m.%Y %H:%M")
    except Exception:  # noqa: BLE001
        return str(iso)


_BASE = int(Qt.ItemDataRole.UserRole)


class AccountsModel(QAbstractListModel):
    """List model for the accounts table."""

    IdRole = _BASE + 1
    UserIdRole = _BASE + 2
    PhoneRole = _BASE + 3
    UsernameRole = _BASE + 4
    NameRole = _BASE + 5
    FormatRole = _BASE + 6
    StatusRole = _BASE + 7
    StatusReasonRole = _BASE + 8
    CheckedAtRole = _BASE + 9
    GroupRole = _BASE + 10
    TagsRole = _BASE + 11
    NoteRole = _BASE + 12
    SelectedRole = _BASE + 13
    CheckedAtTextRole = _BASE + 14

    countsChanged = Signal()
    selectionChanged = Signal()
    sortChanged = Signal()

    def __init__(self, parent: Optional[QObject] = None) -> None:
        super().__init__(parent)
        self._all: list[dict[str, Any]] = []
        self._items: list[dict[str, Any]] = []     # видимые строки
        self._rows: dict[Any, int] = {}            # id -> строка в _items
        self._selected: set[int] = set()
        self._counts: dict[str, int] = {"all": 0}
        self._groups: list[str] = []

        self._f_text = ""
        self._f_status = ""
        self._f_group = ""
        self._sort_key = ""
        self._sort_asc = True

        self._getters: dict[int, Callable[[dict[str, Any]], Any]] = {
            self.IdRole: lambda it: it.get("id"),
            self.UserIdRole: lambda it: it.get("user_id"),
            self.PhoneRole: lambda it: it.get("phone") or "",
            self.UsernameRole: lambda it: it.get("username") or "",
            self.NameRole: lambda it: it.get("name") or "",
            self.FormatRole: lambda it: it.get("format") or "",
            self.StatusRole: lambda it: _norm_status(it.get("status")) or "unchecked",
            self.StatusReasonRole: lambda it: it.get("status_reason") or "",
            self.CheckedAtRole: lambda it: it.get("checked_at") or "",
            self.GroupRole: lambda it: it.get("grp") or "",
            self.TagsRole: lambda it: it.get("tags") or "",
            self.NoteRole: lambda it: it.get("note") or "",
            self.SelectedRole: lambda it: it.get("id") in self._selected,
            self.CheckedAtTextRole: lambda it: _fmt_dt(it.get("checked_at")),
            int(Qt.ItemDataRole.DisplayRole): lambda it: (
                it.get("name") or it.get("phone") or str(it.get("id"))
            ),
        }

    # ------------------------------------------------------------------
    # QAbstractListModel
    # ------------------------------------------------------------------

    def rowCount(self, parent: QModelIndex = QModelIndex()) -> int:  # noqa: N802
        if parent.isValid():
            return 0
        return len(self._items)

    def data(self, index: QModelIndex, role: int = int(Qt.ItemDataRole.DisplayRole)) -> Any:
        if not index.isValid() or not (0 <= index.row() < len(self._items)):
            return None
        getter = self._getters.get(int(role))
        return getter(self._items[index.row()]) if getter else None

    def roleNames(self) -> dict[int, bytes]:  # noqa: N802
        return {
            self.IdRole: b"accountId",
            self.UserIdRole: b"userId",
            self.PhoneRole: b"phone",
            self.UsernameRole: b"username",
            self.NameRole: b"name",
            self.FormatRole: b"format",
            self.StatusRole: b"status",
            self.StatusReasonRole: b"statusReason",
            self.CheckedAtRole: b"checkedAt",
            self.GroupRole: b"group",
            self.TagsRole: b"tags",
            self.NoteRole: b"note",
            self.SelectedRole: b"selected",
            self.CheckedAtTextRole: b"checkedAtText",
        }

    # ------------------------------------------------------------------
    # Свойства для QML
    # ------------------------------------------------------------------

    @Property(int, notify=countsChanged)
    def shown(self) -> int:
        return len(self._items)

    @Property(int, notify=countsChanged)
    def total(self) -> int:
        return len(self._all)

    @Property("QVariantMap", notify=countsChanged)
    def statusCounts(self) -> dict:  # noqa: N802
        return dict(self._counts)

    @Property("QVariantList", notify=countsChanged)
    def groups(self) -> list:
        return list(self._groups)

    @Property(int, notify=selectionChanged)
    def selectedCount(self) -> int:  # noqa: N802
        return len(self._selected)

    @Property(str, notify=sortChanged)
    def sortKey(self) -> str:  # noqa: N802
        return self._sort_key

    @Property(bool, notify=sortChanged)
    def sortAsc(self) -> bool:  # noqa: N802
        return self._sort_asc

    @Slot(result=int)
    def count(self) -> int:
        """Число видимых (после фильтра) строк."""
        return len(self._items)

    @Slot(result=int)
    def totalCount(self) -> int:  # noqa: N802
        return len(self._all)

    # ------------------------------------------------------------------
    # Данные
    # ------------------------------------------------------------------

    def set_accounts(self, accounts: list[dict[str, Any]]) -> None:
        """Replace the entire content (e.g. after DB reload). Selection is preserved."""
        self._all = list(accounts)
        ids = {it.get("id") for it in self._all}
        had = len(self._selected)
        self._selected &= ids
        self._recount()
        self._apply()
        if len(self._selected) != had:
            self.selectionChanged.emit()

    def append_accounts(self, accounts: list[dict[str, Any]]) -> None:
        if not accounts:
            return
        self._all.extend(accounts)
        self._recount()
        self._apply()

    def _recount(self) -> None:
        counts: dict[str, int] = {"all": len(self._all)}
        groups: set[str] = set()
        for it in self._all:
            s = _norm_status(it.get("status")) or "unchecked"
            counts[s] = counts.get(s, 0) + 1
            g = it.get("grp")
            if g:
                groups.add(g)
        self._counts = counts
        self._groups = sorted(groups)

    def _apply(self) -> None:
        text, status, group = self._f_text, self._f_status, self._f_group

        def ok(it: dict[str, Any]) -> bool:
            if status and (_norm_status(it.get("status")) or "unchecked") != status:
                return False
            if group and (it.get("grp") or "") != group:
                return False
            if text:
                hay = " ".join(
                    str(it.get(k) or "")
                    for k in ("phone", "username", "name", "note", "tags", "grp")
                ).lower()
                if text not in hay:
                    return False
            return True

        items = [it for it in self._all if ok(it)]
        field = SORT_FIELDS.get(self._sort_key)
        if field:
            items.sort(
                key=lambda it: (not it.get(field), str(it.get(field) or "").lower()),
                reverse=not self._sort_asc,
            )

        self.beginResetModel()
        self._items = items
        self._rows = {it.get("id"): i for i, it in enumerate(items)}
        self.endResetModel()
        self.countsChanged.emit()

    # ------------------------------------------------------------------
    # Фильтр и сортировка (вызываются из QML)
    # ------------------------------------------------------------------

    @Slot(str, str, str)
    def set_filter(self, text: str, status: str, group: str) -> None:
        self._f_text = (text or "").strip().lower()
        self._f_status = status or ""
        self._f_group = group or ""
        self._apply()

    @Slot(str)
    def sort_by(self, key: str) -> None:
        if key not in SORT_FIELDS:
            return
        if key == self._sort_key:
            self._sort_asc = not self._sort_asc
        else:
            self._sort_key = key
            self._sort_asc = True
        self._apply()
        self.sortChanged.emit()

    # ------------------------------------------------------------------
    # Выбор
    # ------------------------------------------------------------------

    @Slot(int, bool)
    def set_selected(self, account_id: int, selected: bool) -> None:
        if selected:
            self._selected.add(account_id)
        else:
            self._selected.discard(account_id)
        row = self._rows.get(account_id)
        if row is not None:
            idx = self.index(row, 0)
            self.dataChanged.emit(idx, idx, [self.SelectedRole])
        self.selectionChanged.emit()

    @Slot()
    def select_all(self) -> None:
        """Выбрать все ВИДИМЫЕ строки (т.е. все по текущему фильтру)."""
        self._selected |= {it.get("id") for it in self._items if it.get("id") is not None}
        self._emit_all_selected_changed()

    @Slot()
    def clear_selection(self) -> None:
        self._selected.clear()
        self._emit_all_selected_changed()

    def _emit_all_selected_changed(self) -> None:
        if self._items:
            self.dataChanged.emit(
                self.index(0, 0),
                self.index(len(self._items) - 1, 0),
                [self.SelectedRole],
            )
        self.selectionChanged.emit()

    @Slot(result="QVariantList")
    def selected_ids(self) -> list[int]:
        return list(self._selected)

    # ------------------------------------------------------------------
    # Тестовые данные
    # ------------------------------------------------------------------

    def generate_test_data(self, count: int = 500) -> None:
        """Fill the model with synthetic data for UI performance testing.

        Данные только в модели (не в БД): проверки/рассылка по ним работать не будут.
        """
        statuses = ["active", "spamblock", "dead", "frozen", "unchecked", "need_2fa"]
        formats = ["tdata", "telethon", "pyrogram"]
        groups = ["Основная", "Резерв", "Тест", ""]
        accounts = []
        for i in range(count):
            accounts.append({
                "id": i + 1,
                "user_id": 100000000 + i,
                "phone": f"+7900{i:07d}",
                "username": f"user_{i}" if i % 3 != 0 else "",
                "name": f"Test Account {i}",
                "format": random.choice(formats),
                "status": random.choice(statuses),
                "status_reason": "",
                "checked_at": "",
                "grp": random.choice(groups),
                "tags": "tag1,tag2" if i % 5 == 0 else "",
                "note": f"Note for account {i}" if i % 7 == 0 else "",
            })
        self.set_accounts(accounts)
