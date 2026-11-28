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

**Stage 2 (Account import) — completed**

- Scanner, zip, format detection, session readers, tdata reader, storage, ImportService, Import page

**Stage 3 (Session conversion) — completed**

- [x] 3.1 tdata → Telethon (opentele)
- [x] 3.2 tdata → Pyrogram (via Telethon)
- [x] 3.3 Telethon → tdata
- [x] 3.4 Pyrogram → tdata
- [x] 3.5 Batch conversion + report + TaskManager
- [x] 3.6 Convert page (format picker, output dir, selected accounts)
- [x] 3.7 Optional post-convert verify (get_me / isLoaded)

**Next: Stage 4 — Account checks**

## Running (development)

```bash
pip install -r requirements.txt
python main.py
```

Requires Python 3.11+ and a desktop environment.

## License

Private project. All rights reserved.
