param(
    [Parameter(Mandatory=$true)][string]$ProjectRoot,
    [Parameter(Mandatory=$true)][ValidateSet('Check','Build','Launch','Tests','Processes')][string]$Action
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$OutputEncoding = [Console]::OutputEncoding
Set-Location -LiteralPath $ProjectRoot
switch ($Action) {
    'Processes' {
        # Match the launcher's process check without requiring access to WMI/CIM.
        $items = @(Get-Process -ErrorAction Stop |
            Where-Object { $_.ProcessName -eq 'war3' } |
            Select-Object @{Name='ProcessId'; Expression={$_.Id}}, @{Name='ExecutablePath'; Expression={$_.Path}})
        ConvertTo-Json -InputObject $items -Compress
    }
    'Tests' {
        & (Join-Path $ProjectRoot 'tools/test-thief.ps1')
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }
    'Launch' {
        # Building is a separate worker, so timeout cleanup never includes a game.
        & (Join-Path $ProjectRoot 'tools/game.ps1') -Action Launch -SkipBuild
    }
    default { & (Join-Path $ProjectRoot 'tools/game.ps1') -Action $Action }
}
