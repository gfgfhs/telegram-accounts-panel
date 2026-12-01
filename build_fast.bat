@echo off
setlocal
cd /d "%~dp0"

rem ============================================================
rem  Fast single-exe build (PyInstaller). Usually 2-5 minutes instead of 20+ with Nuitka.
rem  Result: dist\TelegramAccountsPanel.exe  (data\ is created next to it)
rem ============================================================

where python >nul 2>&1
if errorlevel 1 (
  echo Python not found in PATH.
  exit /b 1
)

python -c "import PyInstaller" >nul 2>&1
if errorlevel 1 (
  echo Installing PyInstaller...
  pip install pyinstaller
  if errorlevel 1 exit /b 1
)

python -c "import PySide6, PyQt5.QtCore, qasync, telethon, pyrogram, opentele, aiosqlite" >nul 2>&1
if errorlevel 1 (
  echo Installing project dependencies...
  pip install -r requirements.txt
  if errorlevel 1 exit /b 1
)

echo Building...
python -m PyInstaller --noconfirm --onefile --windowed ^
  --name TelegramAccountsPanel ^
  --add-data "app/ui/qml;app/ui/qml" ^
  --collect-submodules app ^
  --hidden-import PySide6.QtQuick ^
  --hidden-import PySide6.QtQuickControls2 ^
  --hidden-import PyQt5.QtCore ^
  --hidden-import PyQt5.sip ^
  --collect-all opentele ^
  --exclude-module tkinter ^
  --exclude-module unittest ^
  --exclude-module pytest ^
  main.py

if errorlevel 1 (
  echo Build failed. If the log mentions "multiple Qt bindings" - send it to the developer.
  exit /b 1
)

echo.
echo Done: dist\TelegramAccountsPanel.exe
endlocal
