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

## Development status

**Stage 1 — Framework** completed  
**Stage 2 — Import** completed  
**Stage 3 — Conversion** completed  

**Stage 4 — Account checks** completed

- [x] 4.1 Client factory (`get_client` / `open_client`) for tdata / Telethon / Pyrogram
- [x] 4.2 Alive / session dead detection via `get_me`
- [x] 4.3 Phone / username / name from profile
- [x] 4.4 SpamBot spamblock check (optional)
- [x] 4.5 Extended status (frozen / banned / need_2fa)
- [x] 4.6 Batch check with concurrency limit + DB update + report
- [x] 4.7 Checks page UI

**Next: Stage 5 — Account management** (card, groups/tags, sessions, mass profile, 777000 codes, Portable launch)

## Running

```bash
pip install -r requirements.txt
python main.py
```

## License

Private project. All rights reserved.
