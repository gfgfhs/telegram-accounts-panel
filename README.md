# Telegram Accounts Panel

Portable Windows desktop application for mass management of Telegram accounts.

## Features (v1.0 roadmap)

- Import of **tdata** (zip / folder), **Telethon** and **Pyrogram** sessions
- Session conversion between formats
- Account health checks (alive / spamblock / frozen / 2FA)
- Profile management, active sessions, mass profile updates
- Mass and single messaging with FloodWait handling
- Modern dark-themed QML interface
- Fully portable: no installation, no AppData, runs from USB

## Tech stack

| Layer          | Technology                          |
|----------------|-------------------------------------|
| Language       | Python 3.11+                        |
| UI             | PySide6 (Qt 6) + QML                |
| Async          | asyncio + qasync                    |
| Telegram       | Telethon, Pyrogram, opentele        |
| Storage        | SQLite (aiosqlite)                  |
| Build          | Nuitka (primary), PyInstaller       |

## Project structure

```
app/
  core/          # paths, logging, task manager, async bridge
  storage/       # SQLite database layer
  services/      # business logic (import, convert, checks, mailing)
  ui/            # QML + Python models
main.py          # entry point
data/            # created at runtime (sessions, logs, db)
```

## Development status

**Stage 1 (Framework) — completed**

- Project structure & portable paths
- QML main window with side navigation
- Dark theme + base components (Card, Button, Badge)
- qasync integration
- SQLite accounts table
- AccountsModel with virtualization (500+ rows)
- Logging with file rotation + live UI log
- TaskManager (queue, progress, cancel, concurrency limit)

**Next: Stage 2 — Account import**

## Running (development)

```bash
pip install -r requirements.txt
python main.py
```

Requires Python 3.11+ and a desktop environment (or `QT_QPA_PLATFORM=offscreen` for headless tests).

## License

Private project. All rights reserved.
