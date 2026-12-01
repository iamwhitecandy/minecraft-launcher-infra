@echo off
title Build Standalone ServerCandy.exe
color 0a

set ROOT=%~dp0
set CSC=C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe
set SRC=%ROOT%ServerCandyBootstrapper.cs
set ICO=%ROOT%icon.ico

set JAR=%ROOT%launchserver\updates\ServerCandy.jar
if not exist "%JAR%" set JAR=%ROOT%launchserver\updates\Launcher.jar

set OUT_UPD=%ROOT%launchserver\updates\ServerCandy.exe
set OUT_ROOT=%ROOT%ServerCandy.exe
set OUT_DESK=%USERPROFILE%\Desktop\ServerCandy.exe

if not exist "%ICO%" set ICO=%ROOT%icons\icon.ico
if not exist "%ICO%" set ICO=%ROOT%launchserver\runtime\icon.ico

if not exist "%CSC%" (
    echo [ERROR] csc.exe not found.
    pause
    exit /b 1
)

if not exist "%JAR%" (
    echo [ERROR] ServerCandy.jar / Launcher.jar not found in launchserver\updates\. Run 'build' in LaunchServer first.
    pause
    exit /b 1
)

if not exist "%SRC%" (
    echo [ERROR] ServerCandyBootstrapper.cs not found.
    pause
    exit /b 1
)

echo [1/3] Compiling ServerCandy.exe...
"%CSC%" /target:winexe /optimize+ /win32icon:"%ICO%" /resource:"%JAR%","ServerCandy.Launcher.jar" /out:"%OUT_UPD%" "%SRC%" /reference:System.Windows.Forms.dll,System.Drawing.dll,System.dll,System.IO.Compression.FileSystem.dll,System.IO.Compression.dll

if %ERRORLEVEL% equ 0 (
    echo [2/3] Copying output to project root and Desktop...
    copy /Y "%OUT_UPD%" "%OUT_ROOT%" >nul
    copy /Y "%OUT_UPD%" "%OUT_DESK%" >nul 2>nul
    echo [3/3] Done:
    echo   1. %OUT_UPD%
    echo   2. %OUT_ROOT%
    echo   3. %OUT_DESK%
) else (
    echo [ERROR] Compilation failed.
)

pause
