: << 'CMDBLOCK'
@echo off
REM Windows: find bash and run the named hook. Unix: bash runs the part below.
if "%~1"=="" exit /b 0
set "HOOK_DIR=%~dp0"
if exist "C:\Program Files\Git\bin\bash.exe" (
  "C:\Program Files\Git\bin\bash.exe" "%HOOK_DIR%%~1" %2 %3 %4
  exit /b %ERRORLEVEL%
)
where bash >nul 2>nul
if %ERRORLEVEL% equ 0 (
  bash "%HOOK_DIR%%~1" %2 %3 %4
  exit /b %ERRORLEVEL%
)
exit /b 0
CMDBLOCK
name=$1; shift; exec bash "$(cd "$(dirname "$0")" && pwd)/$name" "$@"
