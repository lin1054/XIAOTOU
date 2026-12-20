@echo off
setlocal
pushd "%~dp0.." || exit /b 1
node tools\import-tab-data.mjs %*
set "export_result=%errorlevel%"
popd
if not "%export_result%"=="0" (
    echo Export failed. Code: %export_result%
    exit /b %export_result%
)
echo Export complete.
exit /b 0
