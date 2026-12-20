$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$launch = Get-Content -LiteralPath (Join-Path $project '.vscode\logs\last-launch.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$gameProcesses = @(Get-CimInstance Win32_Process -Filter "Name='war3.exe'")
foreach ($gameProcess in $gameProcesses) {
    if ($gameProcess.ParentProcessId -ne $launch.launcherPid -or
        $gameProcess.CreationDate -lt [datetime]$launch.launchedAt) {
        throw 'Refusing to stop an unrelated game process.'
    }
    Stop-Process -Id $gameProcess.ProcessId
}
& (Join-Path $project 'tools\game.ps1') -Action Launch -SkipBuild

