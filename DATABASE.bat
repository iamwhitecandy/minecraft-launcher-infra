@echo off
setlocal enabledelayedexpansion
title MariaDB Portable + LaunchServer Schema
cd /d "%~dp0"

set "MARIA_VER=11.4.2"
set "ZIP_NAME=mariadb-%MARIA_VER%-winx64.zip"
set "FOLDER_NAME=mariadb-%MARIA_VER%-winx64"
set "URL=https://archive.mariadb.org/mariadb-%MARIA_VER%/winx64-packages/%ZIP_NAME%"
set "INIT_SQL=%~dp0init_tables.sql"

echo [1/4] Checking MariaDB Portable (%MARIA_VER%)...
if not exist "%ZIP_NAME%" (
    if not exist "%FOLDER_NAME%" (
        echo Downloading MariaDB Portable...
        curl -L -o "%ZIP_NAME%" "%URL%"
        if %ERRORLEVEL% neq 0 (
            echo Download failed. Check internet connection.
            pause
            exit /b 1
        )
    )
)

echo [2/4] Extracting archive...
if not exist "%FOLDER_NAME%" tar -xf "%ZIP_NAME%"

cd /d "%FOLDER_NAME%"

echo [3/4] Initializing data directory...
if not exist "data" bin\mysql_install_db.exe

echo [4/4] Starting MariaDB and applying schema...
echo   DB: gravit ^| User: gravit ^| Password: see init_tables.sql
echo   Tables: users, donate_transactions, user_permissions, hwids, hwidLog
echo.

if exist "%INIT_SQL%" (
    bin\mysqld.exe --init-file="%INIT_SQL%" --console
) else (
    bin\mysqld.exe --console
)

pause
