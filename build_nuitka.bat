@echo off
setlocal
cd /d "%~dp0"

echo === Telegram Accounts Panel - Nuitka build (single exe) ===
echo.

where python >nul 2>&1
if errorlevel 1 (
  echo Python not found in PATH.
  exit /b 1
)

echo Installing build dependencies...
pip install -r requirements.txt nuitka ordered-set zstandard
if errorlevel 1 (
  echo Dependency install failed.
  exit /b 1
)

rem One exe: the program unpacks itself to a temp folder on start (takes a few seconds),
rem data\ is created next to the exe. Add --onefile-no-compression for a faster build
rem (the exe gets bigger).
echo.
echo Building (first build can take 20-40 minutes, next ones are faster)...
python -m nuitka ^
  --onefile ^
  --jobs=%NUMBER_OF_PROCESSORS% ^
  --lto=no ^
  --windows-console-mode=disable ^
  --enable-plugin=pyside6 ^
  --include-qt-plugins=qml ^
  --include-package=app ^
  --include-data-dir=app/ui/qml=app/ui/qml ^
  --noinclude-pytest-mode=nofollow ^
  --noinclude-setuptools-mode=nofollow ^
  --noinclude-unittest-mode=nofollow ^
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
echo Send this single file. On first run it creates data\ next to itself.
endlocal
