# Telegram Accounts Panel

Portable Windows desktop app for mass management of Telegram accounts.

**Стек:** Python · PySide6 + QML · asyncio · Telethon / Pyrogram / opentele

## Возможности

- Импорт tdata / Telethon / Pyrogram (папка или .zip)
- Конвертация между форматами
- Проверки: alive, spamblock, frozen, 2FA
- Группы, теги, заметки, профиль, сессии, коды 777000
- Запуск Telegram Portable с tdata аккаунта
- Мультиаккаунт-рассылка с обработкой FloodWait
- Настройки и данные рядом с exe (`data/`)

## Запуск из исходников

```bash
pip install -r requirements.txt
python main.py
```

Нужен **Python 3.11+**.

## Сборка portable .exe (Windows)

Самый простой способ — **PyInstaller** (2–5 минут):

```bat
build_exe.bat
```

Альтернативы:

| Скрипт | Движок | Время | Примечание |
|--------|--------|-------|------------|
| `build_exe.bat` | PyInstaller | ~2–5 мин | Рекомендуется |
| `build_fast.bat` | PyInstaller | ~2–5 мин | То же, старое имя |
| `build_nuitka.bat` | Nuitka | ~15–40 мин | Более «нативный» exe |

Результат: `dist\TelegramAccountsPanel.exe`

Скопируй один файл куда угодно. При первом запуске рядом создаётся:

```
TelegramAccountsPanel.exe
data/
  accounts.db
  settings.json
  sessions/
  logs/
  export/
  Telegram/          # опционально: положи сюда Telegram.exe
```

## Структура UI

- **Аккаунты** — список, фильтры, массовые действия
- **Управление** — группа, теги, профиль, сессии, коды, Portable
- **Импорт / Конвертация / Проверки**
- **Рассылка**
- **Задачи / Журнал / Настройки**

Тема: тёмный UI в стиле Telegram (QML + Theme singleton).

## License

Private project.
