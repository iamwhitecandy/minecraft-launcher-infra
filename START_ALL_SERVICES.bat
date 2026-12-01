@echo off
title ServerCandy - Master Service Launcher
color 0b
cd /d "%~dp0"

echo Starting core stack services in separate windows...
echo.

echo [1/5] MariaDB Database (port 3306)...
if exist "%~dp0DATABASE.bat" (
    start "MariaDB Database" cmd /k "cd /d "%~dp0" && call DATABASE.bat"
) else (
    echo [ERROR] DATABASE.bat not found.
)
timeout /t 3 /nobreak >nul

echo [2/5] Cloudflare Tunnel (auth.your-domain.example.com + site.your-domain.example.com)...
if exist "%~dp0START_PERMANENT_TUNNEL.bat" (
    start "Cloudflare Tunnel" cmd /k "cd /d "%~dp0" && call START_PERMANENT_TUNNEL.bat"
) else (
    echo [ERROR] START_PERMANENT_TUNNEL.bat not found.
)
timeout /t 2 /nobreak >nul

echo [3/5] Gravit LaunchServer (port 9274)...
if exist "%~dp0START_LAUNCHSERVER.bat" (
    start "LaunchServer" cmd /k "cd /d "%~dp0" && call START_LAUNCHSERVER.bat"
) else (
    echo [ERROR] START_LAUNCHSERVER.bat not found.
)
timeout /t 2 /nobreak >nul

echo [4/5] Game Portal (port 3000)...
if exist "%~dp0..\gameportal-fabric-1.21.1\start_portal.bat" (
    start "Game Portal" cmd /k "cd /d "%~dp0..\gameportal-fabric-1.21.1" && call start_portal.bat"
) else (
    echo [WARN] ..\gameportal-fabric-1.21.1\start_portal.bat not found.
)
timeout /t 2 /nobreak >nul

echo [5/5] Telegram Donate Bot...
if exist "%~dp0..\candy-donate-bot\run.bat" (
    start "Telegram Donate Bot" cmd /k "cd /d "%~dp0..\candy-donate-bot" && call run.bat"
) else (
    echo [WARN] ..\candy-donate-bot\run.bat not found.
)

echo.
echo [OK] Stack services launched.
echo.

if exist "%~dp0..\server-fabric-1.21.1\start.bat" (
    echo [Optional] Minecraft Fabric Game Server (server-fabric-1.21.1):
    echo Press 'S' within 5 seconds to also start the Fabric server.
    echo.
    choice /c SY /n /t 5 /d Y /m "[S] Start Game Server  |  [Wait / Y] Skip: "
    if errorlevel 2 goto done
    if errorlevel 1 (
        echo Starting Fabric Game Server (port 25565)...
        start "Fabric Minecraft Server" cmd /k "cd /d "%~dp0..\server-fabric-1.21.1" && call start.bat"
    )
)

:done
timeout /t 3 >nul
exit /b 0
