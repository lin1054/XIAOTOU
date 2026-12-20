param(
    [ValidateSet('Check', 'Build', 'Launch')]
    [string]$Action = 'Launch',
    [switch]$SkipBuild,
    [switch]$VerifyPackage
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$mapFile = Join-Path $project '.vscode\build\new_SLK.w3x'
$logDir = Join-Path $project '.vscode\logs'
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$requiredTools = @('w2l')
if ($Action -in @('Check', 'Launch')) { $requiredTools += @('launcher', 'warcraft') }
foreach ($tool in $requiredTools) {
    if (-not $config.$tool -or -not (Test-Path -LiteralPath $config.$tool -PathType Leaf)) {
        throw "Missing $tool : $($config.$tool). Update tools/local-tools.json."
    }
}
foreach ($entry in @('.w3x', 'map\plugin_main.lua', 'map\path.lua', 'excelData\区域数据.xlsx', 'tools\export-regions.ps1')) {
    if (-not (Test-Path -LiteralPath (Join-Path $project $entry) -PathType Leaf)) { throw "Missing project input: $entry" }
}
if ($Action -eq 'Check') {
    Write-Output "Project: $project"
    Write-Output "Map: $mapFile"
    Write-Output 'All configured paths exist.'
    return
}
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
if ($Action -eq 'Build' -or -not $SkipBuild) {
    $build = Join-Path $project ('.vscode\build\paths-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    $stage = Join-Path $build 'input'
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    foreach ($regionName in @('region_config', 'region_rows')) {
        $regionOutput = Join-Path $project ("map\script\data\$regionName.lua")
        if (Test-Path -LiteralPath $regionOutput) { Copy-Item -LiteralPath $regionOutput -Destination (Join-Path $build "previous-$regionName.lua") }
    }
    & (Join-Path $PSScriptRoot 'export-regions.ps1') -ProjectPath $project
    # Portable maps always use their own Lua files.
    # Stage runtime inputs only; exclude Excel lock files, editor caches and backups.
    foreach ($entry in @('map', 'table', 'resource', 'trigger', 'w3x2lni', '.w3x')) {
        Copy-Item -LiteralPath (Join-Path $project $entry) -Destination $stage -Recurse
    }
    $pending = Join-Path $build 'new_SLK.w3x'
    $toolDir = Split-Path -Parent $config.w2l
    $reportFile = Join-Path $toolDir 'log\report.log'
    $started = Get-Date
    & $config.w2l slk $stage $pending 2>&1 | Tee-Object -FilePath (Join-Path $build 'console.log')
    $toolExit = $LASTEXITCODE
    if (-not (Test-Path -LiteralPath $reportFile)) { throw 'W2l did not produce a report.' }
    if ((Get-Item -LiteralPath $reportFile).LastWriteTime -lt $started.AddSeconds(-2)) { throw 'W2l report was not refreshed.' }
    Copy-Item -LiteralPath $reportFile -Destination (Join-Path $build 'report.log')
    $report = Get-Content -LiteralPath $reportFile -Raw -Encoding UTF8
    if ($toolExit -ne 0 -or -not (Test-Path -LiteralPath $pending)) { throw "Build failed. See $build" }
    if ($report -notmatch '0 个错误' -or $report -match '(?m)^\s*[1-9]\d* 个错误') { throw "Build reported errors. See $build" }
    if ($VerifyPackage) {
        # Verify the candidate before replacing the last playable map.
        $lua = Join-Path $toolDir 'bin\w3x2lni-lua.exe'
        foreach ($suite in @('thief-packed', 'packed-paths')) {
            & $lua (Join-Path $project ".vscode\tests\$suite.lua") $project $toolDir $pending
            if ($LASTEXITCODE -ne 0) { throw "Package verification failed: $suite" }
        }
        Write-Output 'PACKAGE_OK count=2'
    }
    if (Test-Path -LiteralPath $mapFile) { Copy-Item -LiteralPath $mapFile -Destination (Join-Path $build 'previous-new_SLK.w3x') }
    Copy-Item -LiteralPath $pending -Destination $mapFile -Force
    [ordered]@{ project=$project; map=$mapFile; build=$build; sha256=(Get-FileHash -LiteralPath $mapFile -Algorithm SHA256).Hash; builtAt=(Get-Date -Format o) } |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $logDir 'last-build.json') -Encoding UTF8
    Write-Output "Built: $mapFile"
}
if ($Action -eq 'Launch') {
    if (-not (Test-Path -LiteralPath $mapFile)) { throw "Map does not exist: $mapFile" }
    if (@(Get-Process -Name war3 -ErrorAction SilentlyContinue).Count -gt 0) { throw 'Warcraft III is already running. Close the current game before launching another test.' }
    $launcher = Start-Process -FilePath $config.launcher -ArgumentList @('-launchwar3', '-loadfile', ('"' + $mapFile + '"')) -WorkingDirectory (Split-Path -Parent $config.launcher) -WindowStyle Hidden -PassThru
    [ordered]@{ launcherPid=$launcher.Id; map=$mapFile; launchedAt=(Get-Date -Format o) } |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $logDir 'last-launch.json') -Encoding UTF8
    Write-Output "Launch requested: $mapFile (launcher PID $($launcher.Id))"
}
