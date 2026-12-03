"""
Read metadata from Telegram Desktop tdata folders via opentele.
Handles local passcode and returns structured result.
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Optional

from app.core.log import get_logger

log = get_logger()


@dataclass
class TDataMeta:
    """Metadata extracted from a tdata folder."""

    user_id: Optional[int] = None
    phone: Optional[str] = None
    username: Optional[str] = None
    name: Optional[str] = None
    dc_id: Optional[int] = None
    has_passcode: bool = False
    accounts_count: int = 0
    raw_path: Optional[Path] = None
    error: Optional[str] = None


def read_tdata(
    path: str | Path,
    passcode: Optional[str] = None,
) -> TDataMeta:
    """
    Load a tdata directory with opentele and extract basic account info.

    - If a local passcode is set and `passcode` is wrong/missing, returns
      a clear error (does not raise).
    - Does not establish a network connection to Telegram.
    """
    p = Path(path)
    if not p.is_dir():
        return TDataMeta(raw_path=p, error="Путь не является папкой tdata")

    try:
        from opentele.td import TDesktop
        from opentele.exception import TFileNotFound, TDataInvalidMagic, TDataInvalidCheckSum
    except ImportError as exc:
        return TDataMeta(
            raw_path=p,
            error=(
                f"Библиотека opentele не установлена: {exc}. "
                "Установи: pip install opentele-ng"
            ),
        )
    except BaseException as exc:
        # Original opentele raises BaseException("err") on Python 3.13+
        # due to __firstlineno__ / __static_attributes__ conflict.
        return TDataMeta(
            raw_path=p,
            error=(
                f"opentele несовместим с этой версией Python ({exc}). "
                "Установи форк: pip uninstall opentele -y && pip install opentele-ng"
            ),
        )

    try:
        # opentele expects the folder that contains key_datas
        tdesk = TDesktop(str(p), passcode=passcode or "")

        if not tdesk.isLoaded():
            # Common reason: wrong / missing local passcode
            if passcode is None:
                # Try to detect whether a passcode is required
                try:
                    tdesk_probe = TDesktop(str(p), passcode="")
                    if not tdesk_probe.isLoaded():
                        return TDataMeta(
                            raw_path=p,
                            has_passcode=True,
                            error="Требуется локальный пароль tdata (passcode)",
                        )
                except Exception:
                    pass
                return TDataMeta(
                    raw_path=p,
                    error="Не удалось загрузить tdata (возможно повреждена или нужен пароль)",
                )
            return TDataMeta(
                raw_path=p,
                has_passcode=True,
                error="Неверный локальный пароль tdata",
            )

        accounts = tdesk.accounts
        if not accounts:
            return TDataMeta(
                raw_path=p,
                accounts_count=0,
                error="В tdata нет аккаунтов",
            )

        # Take the first (main) account; multi-account tdata is rare for our use-case
        acc = accounts[0]
        user_id = getattr(acc, "UserId", None) or getattr(acc, "user_id", None)
        # Some versions expose phone via owner / User
        phone = None
        username = None
        name = None
        dc_id = getattr(acc, "MainDcId", None) or getattr(acc, "dc_id", None)

        # Try richer fields if available
        try:
            owner = getattr(acc, "owner", None) or getattr(acc, "User", None)
            if owner is not None:
                phone = getattr(owner, "phone", None) or getattr(owner, "Phone", None)
                username = getattr(owner, "username", None) or getattr(owner, "Username", None)
                first = getattr(owner, "first_name", None) or getattr(owner, "FirstName", None) or ""
                last = getattr(owner, "last_name", None) or getattr(owner, "LastName", None) or ""
                name = f"{first} {last}".strip() or None
        except Exception:  # noqa: BLE001
            pass

        return TDataMeta(
            user_id=int(user_id) if user_id else None,
            phone=str(phone) if phone else None,
            username=str(username) if username else None,
            name=name,
            dc_id=int(dc_id) if dc_id else None,
            has_passcode=bool(passcode),
            accounts_count=len(accounts),
            raw_path=p,
        )

    except TFileNotFound:
        return TDataMeta(raw_path=p, error="Файлы tdata не найдены")
    except (TDataInvalidMagic, TDataInvalidCheckSum) as exc:
        return TDataMeta(raw_path=p, error=f"Повреждённая tdata: {exc}")
    except Exception as exc:  # noqa: BLE001
        msg = str(exc).lower()
        if "passcode" in msg or "password" in msg or "local" in msg:
            return TDataMeta(
                raw_path=p,
                has_passcode=True,
                error="Неверный или отсутствующий локальный пароль tdata",
            )
        log.exception("Ошибка чтения tdata %s", p)
        return TDataMeta(raw_path=p, error=f"Ошибка чтения tdata: {exc}")
