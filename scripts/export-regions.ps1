param([string]$ProjectPath)
$ErrorActionPreference = 'Stop'
if (-not $ProjectPath) {
    $workspace = Split-Path -Parent $PSScriptRoot
    $config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $ProjectPath = Join-Path $workspace $config.project
}
$entry = Join-Path $ProjectPath 'tools\export-regions.ps1'
if (-not (Test-Path -LiteralPath $entry -PathType Leaf)) { throw "Missing region exporter: $entry" }
& $entry -ProjectPath $ProjectPath