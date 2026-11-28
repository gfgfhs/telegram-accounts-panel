#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

echo "=== Telegram Accounts Panel - Nuitka build ==="

pip install -r requirements.txt nuitka ordered-set zstandard

python -m nuitka \
  --standalone \
  --onefile \
  --enable-plugin=pyside6 \
  --include-package=app \
  --include-package-data=app \
  --include-data-dir=app/ui/qml=app/ui/qml \
  --output-dir=dist \
  --output-filename=TelegramAccountsPanel \
  --assume-yes-for-downloads \
  main.py

echo "Done: dist/TelegramAccountsPanel"
