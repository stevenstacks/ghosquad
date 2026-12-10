: << 'CMDBLOCK'
@echo off
REM Windows: find bash and run the named hook. Unix: sh runs the part below.
if "%~1"=="" exit /b 0
set "HOOK_DIR=%~dp0"
if exist "C:\Program Files\Git\bin\bash.exe" (
  "C:\Program Files\Git\bin\bash.exe" "%HOOK_DIR%%~1" %2 %3 %4
  exit /b %ERRORLEVEL%
)
if exist "%LOCALAPPDATA%\Programs\Git\bin\bash.exe" (
  "%LOCALAPPDATA%\Programs\Git\bin\bash.exe" "%HOOK_DIR%%~1" %2 %3 %4
  exit /b %ERRORLEVEL%
)
REM Skip the WSL launcher in System32.
for /f "delims=" %%i in ('where bash 2^>nul') do (
  echo %%i | findstr /i /c:"\System32\" >nul || (
    "%%i" "%HOOK_DIR%%~1" %2 %3 %4
    exit /b %ERRORLEVEL%
  )
)
exit /b 0
CMDBLOCK
name=$1; shift; exec bash "$(cd "$(dirname "$0")" && pwd)/$name" "$@"
