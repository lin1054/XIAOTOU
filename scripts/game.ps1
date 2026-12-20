param(
    [ValidateSet('Check', 'Build', 'Launch')]
    [string]$Action = 'Launch',
    [switch]$SkipBuild
)
$ErrorActionPreference = 'Stop'
$workspace = Split-Path -Parent $PSScriptRoot
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$project = Join-Path $workspace $config.project
$entry = Join-Path $project 'tools\game.ps1'
if (-not (Test-Path -LiteralPath (Join-Path $project '.w3x') -PathType Leaf) -or
    -not (Test-Path -LiteralPath $entry -PathType Leaf)) {
    throw "Missing LNI project: $project. Update scripts/local-tools.json."
}
# Both workspace and project tasks use the same build, map and tool configuration.
& $entry -Action $Action -SkipBuild:$SkipBuild