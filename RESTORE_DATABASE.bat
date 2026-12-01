@echo off
setlocal enabledelayedexpansion
title Gravit Database Restore
cd /d "%~dp0"

if not defined DB_HOST set "DB_HOST=127.0.0.1"
if not defined DB_PORT set "DB_PORT=3306"
if not defined DB_USER set "DB_USER=gravit"
if not defined DB_PASS set "DB_PASS=CHANGE_ME_DB_PASSWORD"
if not defined DB_NAME set "DB_NAME=gravit"
set "BACKUP_DIR=%~dp0db_backups"
set "MYSQL_EXE=%~dp0mariadb-11.4.2-winx64\bin\mariadb.exe"

if not exist "%BACKUP_DIR%" (
    echo [ERROR] Backup directory %BACKUP_DIR% does not exist.
    pause
    exit /b 1
)

if not exist "%MYSQL_EXE%" (
    echo [ERROR] mariadb.exe not found at: %MYSQL_EXE%
    pause
    exit /b 1
)

for /f "delims=" %%I in ('dir /b /o-d "%BACKUP_DIR%\gravit_*.zip" 2^>nul') do (
    set "LATEST_BACKUP=%%I"
    goto :found_backup
)

echo [ERROR] No backups found in %BACKUP_DIR%.
pause
exit /b 1

:found_backup
echo Found latest backup: %LATEST_BACKUP%
echo.
set /p CONFIRM="Restore this backup to database '%DB_NAME%'? (y/n): "
if /i "%CONFIRM%" neq "y" (
    echo Aborted.
    pause
    exit /b 0
)

echo.
echo [1/2] Unpacking %LATEST_BACKUP%...
set "TEMP_SQL=%BACKUP_DIR%\temp_restore.sql"
if exist "%TEMP_SQL%" del "%TEMP_SQL%"

powershell -NoProfile -Command "Expand-Archive -Path '%BACKUP_DIR%\%LATEST_BACKUP%' -DestinationPath '%BACKUP_DIR%\temp_unpack' -Force; Move-Item -Path '%BACKUP_DIR%\temp_unpack\*.sql' -Destination '%TEMP_SQL%' -Force; Remove-Item -Path '%BACKUP_DIR%\temp_unpack' -Recurse -Force"

if not exist "%TEMP_SQL%" (
    echo [ERROR] Failed to unpack SQL file.
    pause
    exit /b 1
)

echo [2/2] Restoring database '%DB_NAME%'...
"%MYSQL_EXE%" -h %DB_HOST% -P %DB_PORT% -u %DB_USER% -p%DB_PASS% %DB_NAME% < "%TEMP_SQL%"

if %ERRORLEVEL% neq 0 (
    echo [ERROR] Restore failed.
    if exist "%TEMP_SQL%" del "%TEMP_SQL%"
    pause
    exit /b 1
)

if exist "%TEMP_SQL%" del "%TEMP_SQL%"

echo.
echo [OK] Database restored from: %LATEST_BACKUP%
pause
