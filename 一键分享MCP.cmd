@echo off
chcp 65001 >nul
setlocal
title Xiaotou MCP Share
node "%~dp0mcp\quick-share.mjs"
if errorlevel 1 pause
endlocal
