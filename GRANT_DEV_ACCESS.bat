@echo off
title Grant Dev Server Access
chcp 65001 >nul
setlocal

if "%~1"=="" (
    echo Usage: %~nx0 ^<username^>
    exit /b 1
)

set "USERNAME=%~1"
if not defined DB_HOST set "DB_HOST=127.0.0.1"
if not defined DB_PORT set "DB_PORT=3306"
if not defined DB_USER set "DB_USER=gravit"
if not defined DB_PASS set "DB_PASS=CHANGE_ME_DB_PASSWORD"
if not defined DB_NAME set "DB_NAME=gravit"

set "ROOT=%~dp0"
set "BIN_DIR=%ROOT%mariadb-11.4.2-winx64\bin"
if not exist "%BIN_DIR%\mariadb.exe" (
    set "BIN_DIR=%ROOT%gravit-fabric-1.21.1\mariadb-11.4.2-winx64\bin"
)

if not exist "%BIN_DIR%\mariadb.exe" (
    echo [ERROR] MariaDB binaries not found.
    pause
    exit /b 1
)

cd /d "%BIN_DIR%"

echo Granting Dev Server profile permission to: %USERNAME%
echo.

set "SQL=INSERT INTO user_permissions (uuid, permission) SELECT uuid, 'launchserver.profile.f8c37d8e-8e9b-4d39-a9f7-23456789abcd.show' FROM users WHERE username = '%USERNAME%' AND NOT EXISTS (SELECT 1 FROM user_permissions p WHERE p.uuid = users.uuid AND p.permission = 'launchserver.profile.f8c37d8e-8e9b-4d39-a9f7-23456789abcd.show');"

mariadb.exe -h %DB_HOST% -P %DB_PORT% -u %DB_USER% -p%DB_PASS% %DB_NAME% -e "%SQL%"
if %ERRORLEVEL% neq 0 (
    echo [ERROR] Could not connect to MariaDB. Make sure DATABASE.bat is running.
    pause
    exit /b 1
)

echo [OK] Permission granted. Current permissions for %USERNAME%:
mariadb.exe -h %DB_HOST% -P %DB_PORT% -u %DB_USER% -p%DB_PASS% %DB_NAME% -e "SELECT u.username, p.permission FROM user_permissions p JOIN users u ON p.uuid = u.uuid WHERE u.username = '%USERNAME%';"
pause
