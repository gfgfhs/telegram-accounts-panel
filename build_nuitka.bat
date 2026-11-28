@echo off
setlocal
cd /d "%~dp0"

echo === Telegram Accounts Panel - Nuitka build ===
echo.

where python >nul 2>&1
if errorlevel 1 (
  echo Python not found in PATH.
  exit /b 1
)

echo Installing build dependencies...
pip install -r requirements.txt nuitka ordered-set zstandard >nul

echo.
echo Building (this may take several minutes)...
python -m nuitka ^
  --standalone ^
  --onefile ^
  --windows-console-mode=disable ^
  --enable-plugin=pyside6 ^
  --include-package=app ^
  --include-package-data=app ^
  --include-data-dir=app/ui/qml=app/ui/qml ^
  --output-dir=dist ^
  --output-filename=TelegramAccountsPanel.exe ^
  --assume-yes-for-downloads ^
  main.py

if errorlevel 1 (
  echo Build failed.
  exit /b 1
)

echo.
echo Done: dist\TelegramAccountsPanel.exe
echo Place data\ next to the exe for portable use.
endlocal
