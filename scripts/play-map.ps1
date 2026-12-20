param([switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
$workspace = Split-Path -Parent $PSScriptRoot
$project = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Encoding UTF8 -Raw | ConvertFrom-Json).project
$file = Join-Path (Join-Path $workspace $project) 'tools\local-tools.json'
$mapFile = Join-Path $workspace 'play\小偷大作战.w3x'
if (!(Test-Path -LiteralPath $mapFile -PathType Leaf)) { throw "找不到成品地图 $mapFile" }
function Test-PlayerConfig {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) {return $false}
    $value = Get-Content -LiteralPath $file -Encoding UTF8 -Raw | ConvertFrom-Json
    return $value.launcher -and $value.warcraft -and (Test-Path -LiteralPath $value.launcher -PathType Leaf) -and (Test-Path -LiteralPath $value.warcraft -PathType Leaf)
}
if (!(Test-PlayerConfig)) {
    if ($CheckOnly) {throw '请先运行首次配置，选择第 2 项或第 3 项。'}
    & (Join-Path $PSScriptRoot 'setup.ps1') -Mode Play
    if (!(Test-PlayerConfig)) {throw '尚未配置启动器和游戏。'}
}
$config = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
if ($CheckOnly) {Write-Output "已检查成品地图、启动器及游戏路径 $mapFile";return}
if (Get-Process -Name war3 -ErrorAction SilentlyContinue) {throw '请先退出正在运行的魔兽争霸。'}
Start-Process -FilePath $config.launcher -ArgumentList @('-launchwar3','-loadfile',('"' + $mapFile + '"')) -WorkingDirectory (Split-Path -Parent $config.launcher) -WindowStyle Hidden
Write-Output '已提交地图启动请求。'
