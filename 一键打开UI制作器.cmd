@echo off
chcp 65001 >nul
node "%~dp0scripts\ui-editor.mjs" --open
if errorlevel 1 pause
