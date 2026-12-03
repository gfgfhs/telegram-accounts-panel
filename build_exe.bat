@echo off
setlocal
cd /d "%~dp0"

rem ============================================================
rem  Telegram Accounts Panel — portable single-file .exe
rem  Быстрая сборка через PyInstaller (обычно 2–5 мин)
rem  Результат: dist\TelegramAccountsPanel.exe
rem ============================================================

echo === Telegram Accounts Panel — build portable exe ===
echo.

where python >nul 2>&1
if errorlevel 1 (
  echo [ERROR] Python не найден в PATH.
  echo Установи Python 3.11+ и отметь "Add to PATH".
  exit /b 1
)

echo [1/3] Зависимости проекта...
pip install -r requirements.txt >nul
if errorlevel 1 (
  echo [ERROR] Не удалось установить requirements.txt
  exit /b 1
)

echo [2/3] PyInstaller...
pip install pyinstaller >nul
if errorlevel 1 (
  echo [ERROR] Не удалось установить PyInstaller
  exit /b 1
)

echo [3/3] Сборка (может занять несколько минут)...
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
  echo.
  echo [ERROR] Сборка не удалась. Если в логе "multiple Qt bindings" —
  echo   пришли лог разработчику.
  exit /b 1
)

echo.
echo === Готово ===
echo Файл: dist\TelegramAccountsPanel.exe
echo Скопируй exe куда угодно. При первом запуске рядом появится папка data\
echo (БД, сессии, логи, настройки).
echo.
echo Опционально: положи Telegram.exe в data\Telegram\ для запуска Portable.
endlocal
