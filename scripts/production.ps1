param(
    [ValidateSet('Quick','Verify','Build','Play','Release','Plan')]
    [string]$Action = 'Quick',
    [ValidateSet('auto','flow','gear','skill','ui','combat','profile','all','core')]
    [string]$Scope = 'auto',
    [switch]$ExportFlow,
    [string]$LockToken,
    [string]$ExpectedProject
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$OutputEncoding = [Console]::OutputEncoding
if ($ExpectedProject) {
    $cfg = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $configured = Join-Path (Split-Path -Parent $PSScriptRoot) $cfg.project
    if ((Resolve-Path -LiteralPath $configured).Path -ne (Resolve-Path -LiteralPath $ExpectedProject).Path) {
        throw 'The active project does not match scripts/local-tools.json.'
    }
}
$options = @($Action, $Scope)
if ($ExportFlow) { $options += '--export' }
if ($LockToken) { $options += @('--lock', $LockToken) }
& node (Join-Path $PSScriptRoot 'production.mjs') @options
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
