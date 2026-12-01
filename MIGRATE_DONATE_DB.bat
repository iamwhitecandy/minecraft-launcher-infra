@echo off
setlocal enabledelayedexpansion
title Donate Schema Migration
cd /d "%~dp0"

if not defined DB_HOST set "DB_HOST=127.0.0.1"
if not defined DB_PORT set "DB_PORT=3306"
if not defined DB_USER set "DB_USER=gravit"
if not defined DB_PASS set "DB_PASS=CHANGE_ME_DB_PASSWORD"
if not defined DB_NAME set "DB_NAME=gravit"

echo [1/3] Creating safety backup...
if exist "BACKUP_DATABASE.bat" (
    call BACKUP_DATABASE.bat
) else (
    echo [WARN] BACKUP_DATABASE.bat not found.
)

set "MYSQL_EXE="
if exist "mariadb-11.4.2-winx64\bin\mysql.exe" (
    set "MYSQL_EXE=mariadb-11.4.2-winx64\bin\mysql.exe"
) else (
    where mysql >nul 2>nul
    if !errorlevel! equ 0 set "MYSQL_EXE=mysql"
)

if "%MYSQL_EXE%"=="" (
    echo [ERROR] MySQL/MariaDB client executable not found.
    pause
    exit /b 1
)

echo.
echo [2/3] Applying add_donate_tables.sql...
"%MYSQL_EXE%" --host=%DB_HOST% --port=%DB_PORT% --user=%DB_USER% --password=%DB_PASS% %DB_NAME% < add_donate_tables.sql
if %errorlevel% neq 0 (
    echo [ERROR] Migration failed. Check credentials or database status.
    pause
    exit /b 1
)

echo.
echo [3/3] Verifying database structure...
"%MYSQL_EXE%" --host=%DB_HOST% --port=%DB_PORT% --user=%DB_USER% --password=%DB_PASS% -e "DESCRIBE %DB_NAME%.users; DESCRIBE %DB_NAME%.donate_transactions;"

echo.
echo [OK] Migration completed.
pause
