@echo off
setlocal enabledelayedexpansion
title Gravit Database Backup
cd /d "%~dp0"

if not defined DB_HOST set "DB_HOST=127.0.0.1"
if not defined DB_PORT set "DB_PORT=3306"
if not defined DB_USER set "DB_USER=gravit"
if not defined DB_PASS set "DB_PASS=CHANGE_ME_DB_PASSWORD"
if not defined DB_NAME set "DB_NAME=gravit"
set "BACKUP_DIR=%~dp0db_backups"
set "DUMP_EXE=%~dp0mariadb-11.4.2-winx64\bin\mariadb-dump.exe"
set "MAX_BACKUPS=30"

if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"

for /f "usebackq" %%I in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'"`) do set "TIMESTAMP=%%I"
set "BACKUP_SQL=%BACKUP_DIR%\gravit_%TIMESTAMP%.sql"
set "BACKUP_ZIP=%BACKUP_DIR%\gravit_%TIMESTAMP%.zip"

echo Database: %DB_NAME% (%DB_HOST%:%DB_PORT%)
echo Target:   %BACKUP_ZIP%
echo.

if not exist "%DUMP_EXE%" (
    echo [ERROR] mariadb-dump.exe not found at: %DUMP_EXE%
    pause
    exit /b 1
)

echo [1/3] Creating database dump...
"%DUMP_EXE%" -h %DB_HOST% -P %DB_PORT% -u %DB_USER% -p%DB_PASS% --single-transaction --quick --routines --triggers %DB_NAME% > "%BACKUP_SQL%" 2> "%BACKUP_DIR%\dump_error.log"

if %ERRORLEVEL% neq 0 (
    echo [ERROR] Dump failed. Check if MariaDB/MySQL is running on %DB_HOST%:%DB_PORT%.
    type "%BACKUP_DIR%\dump_error.log"
    if exist "%BACKUP_SQL%" del "%BACKUP_SQL%"
    pause
    exit /b 1
)

if exist "%BACKUP_DIR%\dump_error.log" del "%BACKUP_DIR%\dump_error.log"

echo [2/3] Compressing backup to ZIP...
powershell -NoProfile -Command "Compress-Archive -Path '%BACKUP_SQL%' -DestinationPath '%BACKUP_ZIP%' -Force"
if exist "%BACKUP_SQL%" del "%BACKUP_SQL%"

echo [3/3] Rotating old backups (keeping last %MAX_BACKUPS%)...
powershell -NoProfile -Command "Get-ChildItem -Path '%BACKUP_DIR%' -Filter 'gravit_*.zip' | Sort-Object LastWriteTime -Descending | Select-Object -Skip %MAX_BACKUPS% | Remove-Item -Force"

echo.
echo [OK] Backup created:
for %%A in ("%BACKUP_ZIP%") do echo File: %%~nxA ^| Size: %%~zA bytes
echo Location: %BACKUP_DIR%
pause
