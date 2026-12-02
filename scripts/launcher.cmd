@echo off
rem WorkDaddy Windows launcher (double-click entry)
rem Requires: launcher.cmd together with win-launcher.js / watchdog.js / daemon.js in the same folder
setlocal EnableExtensions
rem Hidden shortcut launches have no console; chcp can block while cmd creates
rem a hidden console host, so keep the inherited code page in that mode.
if /i not "%WBSWITCH_NO_PAUSE%"=="1" chcp 65001 >nul 2>&1
cd /d "%~dp0" >nul 2>&1

rem Print an ASCII status line so it is easy to tell "starting" from "entry not executed".
echo WorkDaddy launcher starting...

rem Pre-check: if a WorkBuddy process is already running, the single-instance lock
rem will prevent the debug port (9222) from binding.
echo [precheck] Checking for leftover WorkBuddy.exe processes...
tasklist /fi "imagename eq WorkBuddy.exe" 2>nul | find /i "WorkBuddy.exe" >nul 2>&1
if "%ERRORLEVEL%"=="0" (
  echo [WARN] WorkBuddy.exe is still running. The single-instance lock may block debug port 9222.
  echo [HINT] End all WorkBuddy.exe first - via Task Manager, or run: taskkill /IM WorkBuddy.exe /F - then rerun this script.
) else (
  echo [precheck] No leftover WorkBuddy process found, safe to continue.
)

rem Locate node: prefer bundled runtime, then WorkBuddy managed runtime, then PATH.
set "NODE="
if exist "%~dp0runtime\node\node.exe" set "NODE=%~dp0runtime\node\node.exe"
for /d %%d in ("%USERPROFILE%\.workbuddy\binaries\node\versions\*") do (
  if not defined NODE if exist "%%d\node.exe" set "NODE=%%d\node.exe"
)
if not defined NODE set "NODE=node"
echo [runtime] Node = %NODE%

if not exist "%~dp0win-launcher.js" (
  echo ERROR: win-launcher.js was not found in the launcher directory.
  pause
  exit /b 1
)

echo Checking the WorkDaddy Node runtime...
"%NODE%" --experimental-sqlite "%~dp0win-launcher.js" %*
set "EXIT_CODE=%ERRORLEVEL%"

echo.
if "%EXIT_CODE%"=="0" (
  echo Done: WorkDaddy is ready.
  exit /b 0
) else (
  echo ERROR: launcher exited with code %EXIT_CODE%.
  echo Log: %APPDATA%\WorkDaddy\launcher.log
  echo [troubleshoot] If the window shows no new output for a long time, it is stuck at some step; use the [WorkDaddy] hint printed just before to locate the stuck step.
  echo [troubleshoot] Common stuck points: old WorkBuddy process not exited, single-instance lock - end it then rerun; or privilege check is slow - that is normal waiting.
)
if /i "%WBSWITCH_NO_PAUSE%"=="1" exit /b %EXIT_CODE%
pause
