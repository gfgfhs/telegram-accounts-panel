# Telegram Accounts Panel

Portable Windows desktop app for mass management of Telegram accounts.

## Features

- Import tdata / Telethon / Pyrogram sessions
- Convert between formats
- Health checks (alive, spamblock, frozen, 2FA)
- Groups, tags, notes, profile updates, sessions, 777000 codes
- Launch Telegram Portable with account tdata
- Multi-account mailing with FloodWait handling
- Settings stored next to the executable (`data/`)

## Status

All planned stages (1–7) implemented.

## Run from source

```bash
pip install -r requirements.txt
python main.py
```

## Build portable .exe (Windows)

```bat
build_nuitka.bat
```

Result: `dist\TelegramAccountsPanel.exe`

Copy the exe anywhere. On first run it creates `data/` beside itself (DB, sessions, logs, settings).

Optional: put `Telegram.exe` in `data\Telegram\` for Portable launch.

## Layout

```
TelegramAccountsPanel.exe
data/
  accounts.db
  settings.json
  sessions/
  logs/
  export/
  Telegram/          # optional Telegram.exe
```

## License

Private project.
