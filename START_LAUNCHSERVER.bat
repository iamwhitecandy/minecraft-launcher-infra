@echo off
title Gravit LaunchServer
color 0b

set ROOT=%~dp0
set FOUND_JAVA=

for /d %%D in ("%ProgramFiles%\BellSoft\LibericaJDK-21*" "%ProgramFiles%\BellSoft\LibericaJRE-21*" "%ProgramFiles(x86)%\BellSoft\LibericaJDK-21*") do (
    if exist "%%D\bin\java.exe" set FOUND_JAVA=%%D
)

if "%FOUND_JAVA%"=="" (
    for /d %%D in ("%ProgramFiles%\Eclipse Adoptium\jdk-21*" "%ProgramFiles%\Zulu\zulu-21*" "%ProgramFiles%\Java\jdk-21*" "%ProgramFiles%\Java\jre-21*") do (
        if exist "%%D\bin\java.exe" set FOUND_JAVA=%%D
    )
)

if "%FOUND_JAVA%"=="" (
    if exist "%APPDATA%\ServerCandy\jre\bin\java.exe" set FOUND_JAVA=%APPDATA%\ServerCandy\jre
)

if "%FOUND_JAVA%"=="" (
    if defined JAVA_HOME (
        if exist "%JAVA_HOME%\bin\java.exe" set FOUND_JAVA=%JAVA_HOME%
    )
)

if "%FOUND_JAVA%"=="" (
    where java >nul 2>nul
    if %ERRORLEVEL% equ 0 (
        for /f "delims=" %%I in ('where java') do (
            if "%FOUND_JAVA%"=="" (
                if exist "%%~dpIjava.exe" set FOUND_JAVA=%%~dpI..
            )
        )
    )
)

if "%FOUND_JAVA%"=="" (
    echo [ERROR] Java 21 not found.
    echo Install BellSoft Liberica JDK 21 Full:
    echo https://download.bell-sw.com/java/21.0.6+10/bellsoft-jdk21.0.6+10-windows-amd64-full.msi
    pause
    exit /b 1
)

echo [OK] Using Java: "%FOUND_JAVA%"
set "JAVA_HOME=%FOUND_JAVA%"
set "JAVA_EXE=%FOUND_JAVA%\bin\java.exe"
echo.

cd /d "%ROOT%launchserver"

set JVM_OPTS=--add-modules ALL-MODULE-PATH --add-modules java.net.http --add-modules java.xml --add-opens java.base/java.lang.invoke=launchserver --enable-native-access io.netty.common,org.fusesource.jansi -Dlauncher.useSlf4j=true -Dio.netty.noUnsafe=true

"%JAVA_EXE%" %JVM_OPTS% -cp "lib/*" pro.gravit.launchserver.LaunchServer

if %ERRORLEVEL% neq 0 (
    echo.
    echo [INFO] Falling back to bin\launchserver.bat...
    call bin\launchserver.bat
)

pause
