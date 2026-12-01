@rem
@rem Copyright 2015 the original author or authors.
@rem
@rem Licensed under the Apache License, Version 2.0 (the "License");
@rem you may not use this file except in compliance with the License.
@rem You may obtain a copy of the License at
@rem
@rem      https://www.apache.org/licenses/LICENSE-2.0
@rem
@rem Unless required by applicable law or agreed to in writing, software
@rem distributed under the License is distributed on an "AS IS" BASIS,
@rem WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
@rem See the License for the specific language governing permissions and
@rem limitations under the License.
@rem
@rem SPDX-License-Identifier: Apache-2.0
@rem

@if "%DEBUG%"=="" @echo off
@rem ##########################################################################
@rem
@rem  launchserver startup script for Windows
@rem
@rem ##########################################################################

@rem Set local scope for the variables, and ensure extensions are enabled
setlocal EnableExtensions

set DIRNAME=%~dp0
if "%DIRNAME%"=="" set DIRNAME=.
@rem This is normally unused
set APP_BASE_NAME=%~n0
set APP_HOME=%DIRNAME%..

@rem Resolve any "." and ".." in APP_HOME to make it shorter.
for %%i in ("%APP_HOME%") do set APP_HOME=%%~fi

@rem Add default JVM options here. You can also use JAVA_OPTS and LAUNCHSERVER_OPTS to pass JVM options to this script.
set DEFAULT_JVM_OPTS="--add-modules" "ALL-MODULE-PATH" "--add-modules" "java.net.http" "--add-modules" "java.xml" "--add-opens" "java.base/java.lang.invoke=launchserver" "--enable-native-access" "io.netty.common,org.fusesource.jansi" "-Dlauncher.useSlf4j=true" "-Dio.netty.noUnsafe=true"

@rem Find java.exe
if defined JAVA_HOME goto findJavaFromJavaHome

set JAVA_EXE=java.exe
%JAVA_EXE% -version >NUL 2>&1
if %ERRORLEVEL% equ 0 goto execute

echo. 1>&2
echo ERROR: JAVA_HOME is not set and no 'java' command could be found in your PATH. 1>&2
echo. 1>&2
echo Please set the JAVA_HOME variable in your environment to match the 1>&2
echo location of your Java installation. 1>&2

"%COMSPEC%" /c exit 1

:findJavaFromJavaHome
set JAVA_HOME=%JAVA_HOME:"=%
set JAVA_EXE=%JAVA_HOME%/bin/java.exe

if exist "%JAVA_EXE%" goto execute

@rem If JAVA_HOME is invalid, fallback to auto-detection in Program Files
for /d %%D in ("%ProgramFiles%\BellSoft\LibericaJDK-21*" "%ProgramFiles%\BellSoft\LibericaJRE-21*" "%ProgramFiles%\Eclipse Adoptium\jdk-21*" "%ProgramFiles%\Java\jdk-21*") do (
    if exist "%%D\bin\java.exe" (
        set "JAVA_HOME=%%D"
        set "JAVA_EXE=%%D\bin\java.exe"
        goto execute
    )
)

set JAVA_EXE=java.exe
%JAVA_EXE% -version >NUL 2>&1
if %ERRORLEVEL% equ 0 goto execute
echo location of your Java installation. 1>&2

"%COMSPEC%" /c exit 1

:execute
@rem Setup the command line

set CLASSPATH=%APP_HOME%\lib\jjwt-impl-0.13.0.jar;%APP_HOME%\lib\jjwt-gson-0.13.0.jar;%APP_HOME%\lib\jjwt-api-0.13.0.jar;%APP_HOME%\lib\launcher-api-5.7.12.jar;%APP_HOME%\lib\mysql-connector-j-9.7.0.jar;%APP_HOME%\lib\totp-1.7.1.jar;%APP_HOME%\lib\launcher-core-5.7.12.jar;%APP_HOME%\lib\jcommander-1.72.jar;%APP_HOME%\lib\jai-imageio-core-1.4.0.jar
set MODULE_PATH=%APP_HOME%\lib\launchserver-5.7.12.jar;%APP_HOME%\lib\log4j-slf4j2-impl-2.26.0.jar;%APP_HOME%\lib\log4j-core-2.26.0.jar;%APP_HOME%\lib\log4j-api-2.26.0.jar;%APP_HOME%\lib\netty-codec-http-4.2.14.Final.jar;%APP_HOME%\lib\bcpkix-jdk18on-1.84.jar;%APP_HOME%\lib\netty-transport-native-epoll-4.2.14.Final.jar;%APP_HOME%\lib\netty-transport-native-io_uring-4.2.14.Final.jar;%APP_HOME%\lib\progressbar-0.10.2.jar;%APP_HOME%\lib\asm-tree-9.10.1.jar;%APP_HOME%\lib\asm-9.10.1.jar;%APP_HOME%\lib\HikariCP-7.0.2.jar;%APP_HOME%\lib\postgresql-42.7.11.jar;%APP_HOME%\lib\mariadb-java-client-3.5.8.jar;%APP_HOME%\lib\h2-2.4.240.jar;%APP_HOME%\lib\jline-reader-4.1.2.jar;%APP_HOME%\lib\jline-terminal-4.1.2.jar;%APP_HOME%\lib\jansi-2.4.3.jar;%APP_HOME%\lib\netty-codec-compression-4.2.14.Final.jar;%APP_HOME%\lib\netty-handler-4.2.14.Final.jar;%APP_HOME%\lib\netty-codec-base-4.2.14.Final.jar;%APP_HOME%\lib\netty-transport-classes-epoll-4.2.14.Final.jar;%APP_HOME%\lib\netty-transport-classes-io_uring-4.2.14.Final.jar;%APP_HOME%\lib\netty-transport-native-unix-common-4.2.14.Final.jar;%APP_HOME%\lib\netty-transport-4.2.14.Final.jar;%APP_HOME%\lib\netty-buffer-4.2.14.Final.jar;%APP_HOME%\lib\netty-resolver-4.2.14.Final.jar;%APP_HOME%\lib\netty-common-4.2.14.Final.jar;%APP_HOME%\lib\bcutil-jdk18on-1.84.jar;%APP_HOME%\lib\gson-2.14.0.jar;%APP_HOME%\lib\slf4j-api-2.0.18.jar;%APP_HOME%\lib\protobuf-java-4.31.1.jar;%APP_HOME%\lib\jline-native-4.1.2.jar;%APP_HOME%\lib\commons-codec-1.13.jar;%APP_HOME%\lib\javase-3.4.0.jar;%APP_HOME%\lib\core-3.4.0.jar;%APP_HOME%\lib\bcprov-jdk18on-1.84.jar;%APP_HOME%\lib\error_prone_annotations-2.48.0.jar

@rem Execute launchserver
@rem endlocal doesn't take effect until after the line is parsed and variables are expanded
@rem which allows us to clear the local environment before executing the java command
endlocal & "%JAVA_EXE%" %DEFAULT_JVM_OPTS% %JAVA_OPTS% %LAUNCHSERVER_OPTS%  -classpath "%CLASSPATH%" --module-path "%MODULE_PATH%" --module launchserver/pro.gravit.launchserver.LaunchServerStarter %* & call :exitWithErrorLevel

:exitWithErrorLevel
@rem Use "%COMSPEC%" /c exit to allow operators to work properly in scripts
"%COMSPEC%" /c exit %ERRORLEVEL%
