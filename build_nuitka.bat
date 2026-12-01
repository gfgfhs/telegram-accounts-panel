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

rem Speed-ups compared to the previous version:
rem  --onefile-no-compression : skips the final compression step (exe is bigger, build is faster)
rem  --python-flag=no_docstrings : less code to compile
rem  --nofollow-import-to : do not compile unused stdlib/dev packages
rem  --jobs : use all CPU cores, --lto=no : skip slow link-time optimisation
rem Tip: add the project folder and %%TEMP%% to Windows Defender exclusions - it scans
rem thousands of generated C files and slows the build a lot.
rem Tip: do not delete dist\main.build between builds, repeat builds reuse it.
echo.
echo Building (first build is long, next ones are faster)...
python -m nuitka ^
  --onefile ^
  --onefile-no-compression ^
  --jobs=%NUMBER_OF_PROCESSORS% ^
  --lto=no ^
  --python-flag=no_docstrings ^
  --windows-console-mode=disable ^
  --enable-plugin=pyside6 ^
  --include-qt-plugins=qml ^
  --include-package=app ^
  --include-data-dir=app/ui/qml=app/ui/qml ^
  --nofollow-import-to=tkinter,unittest,pytest,setuptools,pip,test ^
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
