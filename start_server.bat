@echo off
title GravitLauncher Fabric 1.21.1 Server
cd /d "%~dp0"

if exist "%~dp0.jdk" (
    set "JAVA_HOME=%~dp0.jdk"
    set "PATH=%JAVA_HOME%\bin;%PATH%"
) else if defined JAVA_HOME (
    set "PATH=%JAVA_HOME%\bin;%PATH%"
)

echo Starting LaunchServer...
cd /d "%~dp0launchserver"
call "bin\launchserver.bat"
echo LaunchServer stopped.
pause
