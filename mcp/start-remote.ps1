param(
    [string]$BindAddress = '127.0.0.1',
    [ValidateRange(1,65535)][int]$Port = 8765
)
$ErrorActionPreference = 'Stop'
$nodeCommand = (Get-Command node.exe -ErrorAction Stop).Source
& $nodeCommand (Join-Path $PSScriptRoot 'http-server.mjs') --host $BindAddress --port $Port
exit $LASTEXITCODE
