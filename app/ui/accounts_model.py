"""
QAbstractListModel exposing accounts to QML ListView.
Supports virtualization for 500+ rows.
"""

from __future__ import annotations

from typing import Any, Optional

from PySide6.QtCore import (
    QAbstractListModel,
    QModelIndex,
    Qt,
    Slot,
    Signal,
    QObject,
)


class AccountsModel(QAbstractListModel):
    """List model for the accounts table."""

    # Roles exposed to QML
    IdRole = Qt.ItemDataRole.UserRole + 1
    UserIdRole = Qt.ItemDataRole.UserRole + 2
    PhoneRole = Qt.ItemDataRole.UserRole + 3
    UsernameRole = Qt.ItemDataRole.UserRole + 4
    NameRole = Qt.ItemDataRole.UserRole + 5
    FormatRole = Qt.ItemDataRole.UserRole + 6
    StatusRole = Qt.ItemDataRole.UserRole + 7
    StatusReasonRole = Qt.ItemDataRole.UserRole + 8
    CheckedAtRole = Qt.ItemDataRole.UserRole + 9
    GroupRole = Qt.ItemDataRole.UserRole + 10
    TagsRole = Qt.ItemDataRole.UserRole + 11
    NoteRole = Qt.ItemDataRole.UserRole + 12
    SelectedRole = Qt.ItemDataRole.UserRole + 13

    def __init__(self, parent: Optional[QObject] = None) -> None:
        super().__init__(parent)
        self._items: list[dict[str, Any]] = []
        self._selected: set[int] = set()  # set of account ids

    def rowCount(self, parent: QModelIndex = QModelIndex()) -> int:  # noqa: N802
        if parent.isValid():
            return 0
        return len(self._items)

    def data(self, index: QModelIndex, role: int = Qt.ItemDataRole.DisplayRole) -> Any:
        if not index.isValid() or not (0 <= index.row() < len(self._items)):
            return None
        item = self._items[index.row()]
        mapping = {
            self.IdRole: item.get("id"),
            self.UserIdRole: item.get("user_id"),
            self.PhoneRole: item.get("phone") or "",
            self.UsernameRole: item.get("username") or "",
            self.NameRole: item.get("name") or "",
            self.FormatRole: item.get("format") or "",
            self.StatusRole: item.get("status") or "unchecked",
            self.StatusReasonRole: item.get("status_reason") or "",
            self.CheckedAtRole: item.get("checked_at") or "",
            self.GroupRole: item.get("grp") or "",
            self.TagsRole: item.get("tags") or "",
            self.NoteRole: item.get("note") or "",
            self.SelectedRole: item.get("id") in self._selected,
            Qt.ItemDataRole.DisplayRole: item.get("name") or item.get("phone") or str(item.get("id")),
        }
        return mapping.get(role)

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
        }

    @Slot(result=int)
    def count(self) -> int:
        return len(self._items)

    # ------------------------------------------------------------------
    # Public API used from Python / QML
    # ------------------------------------------------------------------

    def set_accounts(self, accounts: list[dict[str, Any]]) -> None:
        """Replace the entire model content (e.g. after DB reload)."""
        self.beginResetModel()
        self._items = list(accounts)
        self._selected.clear()
        self.endResetModel()

    def append_accounts(self, accounts: list[dict[str, Any]]) -> None:
        if not accounts:
            return
        first = len(self._items)
        last = first + len(accounts) - 1
        self.beginInsertRows(QModelIndex(), first, last)
        self._items.extend(accounts)
        self.endInsertRows()

    @Slot(int, bool)
    def set_selected(self, account_id: int, selected: bool) -> None:
        if selected:
            self._selected.add(account_id)
        else:
            self._selected.discard(account_id)
        # Notify the specific row
        for row, item in enumerate(self._items):
            if item.get("id") == account_id:
                idx = self.index(row)
                self.dataChanged.emit(idx, idx, [self.SelectedRole])
                break

    @Slot()
    def select_all(self) -> None:
        self._selected = {item["id"] for item in self._items if "id" in item}
        if self._items:
            self.dataChanged.emit(
                self.index(0),
                self.index(len(self._items) - 1),
                [self.SelectedRole],
            )

    @Slot()
    def clear_selection(self) -> None:
        self._selected.clear()
        if self._items:
            self.dataChanged.emit(
                self.index(0),
                self.index(len(self._items) - 1),
                [self.SelectedRole],
            )

    @Slot(result="QVariantList")
    def selected_ids(self) -> list[int]:
        return list(self._selected)

    def generate_test_data(self, count: int = 500) -> None:
        """Fill the model with synthetic data for UI performance testing."""
        import random

        statuses = ["active", "spamblock", "dead", "frozen", "unchecked", "need_2fa"]
        formats = ["tdata", "telethon", "pyrogram"]
        groups = ["Основная", "Резерв", "Тест", ""]
        accounts = []
        for i in range(count):
            uid = 100000000 + i
            accounts.append({
                "id": i + 1,
                "user_id": uid,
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
