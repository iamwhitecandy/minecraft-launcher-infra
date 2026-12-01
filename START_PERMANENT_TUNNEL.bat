@echo off
title Cloudflare Tunnel
color 0b
setlocal

echo Starting Cloudflare Tunnel for:
echo  * https://auth.your-domain.example.com
echo  * https://site.your-domain.example.com
echo.

if not defined CLOUDFLARE_TUNNEL_TOKEN (
    echo [ERROR] CLOUDFLARE_TUNNEL_TOKEN environment variable is not set.
    echo Set it before running: set CLOUDFLARE_TUNNEL_TOKEN=YOUR_CLOUDFLARE_TUNNEL_TOKEN
    pause
    exit /b 1
)

set "DIR=%~dp0"
set "EXE=%DIR%cloudflared.exe"
if not exist "%EXE%" set "EXE=%USERPROFILE%\Desktop\cloudflared.exe"
if not exist "%EXE%" set "EXE=cloudflared.exe"

"%EXE%" tunnel run --token %CLOUDFLARE_TUNNEL_TOKEN%

pause
