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
pip install -r requirements.txt nuitka ordered-set zstandard
if errorlevel 1 (
  echo Dependency install failed.
  exit /b 1
)

rem --onefile removed: it adds a compression step (slower build), starts slowly
rem (unpacks to a temp folder) and breaks the portable data\ path.
echo.
echo Building (first build can take 20-40 minutes, next ones are faster)...
python -m nuitka ^
  --standalone ^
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

if not exist dist\main.dist\data mkdir dist\main.dist\data

echo.
echo Done: dist\main.dist\TelegramAccountsPanel.exe
echo Copy the whole dist\main.dist folder anywhere - data\ lives next to the exe.
endlocal
