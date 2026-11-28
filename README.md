# Telegram Accounts Panel

Portable Windows desktop application for mass management of Telegram accounts.

## Development status

| Stage | Status |
|-------|--------|
| 1 Framework | done |
| 2 Import | done |
| 3 Conversion | done |
| 4 Checks | done |
| **5 Account management** | **done** |
| 6 Mailing | next |

### Stage 5

- Groups / tags / notes (batch)
- Mass profile update (first/last name, about)
- List active sessions + terminate others
- Login codes from service peer 777000
- Launch Telegram Portable (`-workdir`) for tdata accounts

## Running

```bash
pip install -r requirements.txt
python main.py
```

Place `Telegram.exe` (portable) in `data/Telegram/` for Portable launch.

## License

Private project. All rights reserved.
