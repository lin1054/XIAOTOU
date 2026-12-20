@echo off
chcp 65001 >nul
setlocal
set "PROJECT=%~dp0.."
if /i "%~1"=="--check" goto check
if not "%~1"=="" set "PROJECT=%~1"
if not exist "%PROJECT%\tools\game.ps1" (
    echo Project entry not found: "%PROJECT%\tools\game.ps1"
    exit /b 1
)
if /i "%~2"=="--check" goto check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PROJECT%\tools\game.ps1" -Action Launch
exit /b %errorlevel%
:check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PROJECT%\tools\game.ps1" -Action Check
exit /b %errorlevel%
