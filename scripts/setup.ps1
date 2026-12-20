#Requires -Version 5.1
param(
    [ValidateSet('Build', 'Play', 'All')][string]$Mode,
    [ValidateNotNullOrEmpty()][string]$W2l,
    [ValidateNotNullOrEmpty()][string]$Launcher,
    [ValidateNotNullOrEmpty()][string]$Warcraft,
    [switch]$NonInteractive
)

$ErrorActionPreference = 'Stop'
$workspace = Split-Path -Parent $PSScriptRoot
$project = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json).project
if (!$project -or [IO.Path]::IsPathRooted($project) -or $project -match '(^|[\\/])\.\.([\\/]|$)') {
    throw '请检查 scripts/local-tools.json 中的 project 相对目录。'
}
$tools = Join-Path (Join-Path $workspace $project) 'tools'
if (!(Test-Path -LiteralPath $tools -PathType Container)) { throw "工程工具目录不存在：$tools" }
$file = Join-Path $tools 'local-tools.json'
$external = Join-Path $workspace 'external'
$names = [ordered]@{ w2l = 'w2l.exe'; launcher = 'YDWEConfig.exe'; warcraft = 'War3.exe' }
$given = @{ w2l = $W2l; launcher = $Launcher; warcraft = $Warcraft }

function Resolve-ToolFile([string]$Name, [string]$Candidate) {
    if ([string]::IsNullOrWhiteSpace($Candidate)) { return }
    $path = [Environment]::ExpandEnvironmentVariables($Candidate.Trim().Trim('"').Trim("'"))
    $item = Get-Item -LiteralPath $path -ErrorAction SilentlyContinue
    if ($item -is [IO.DirectoryInfo]) {
        $item = Get-Item -LiteralPath (Join-Path $item.FullName $Name) -ErrorAction SilentlyContinue
    }
    if ($item -isnot [IO.FileInfo] -or $item.Name -ne $Name) { return }
    if ($Name -eq 'w2l.exe' -and !(Test-Path -LiteralPath (Join-Path $item.DirectoryName 'bin\w3x2lni-lua.exe') -PathType Leaf)) { return }
    return $item.FullName
}

function Find-ToolFile([string]$Name) {
    if (Test-Path -LiteralPath $external -PathType Container) {
        $candidates = Get-ChildItem -LiteralPath $external -File -Filter $Name -Recurse -Depth 4 -ErrorAction SilentlyContinue |
            Sort-Object { $_.FullName.Length }, FullName
        foreach ($candidate in $candidates) {
            $match = Resolve-ToolFile $Name $candidate.FullName
            if ($match) { return $match }
        }
    }
    $command = Get-Command -Name $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    return Resolve-ToolFile $Name $command.Source
}

function Read-ToolFile([string]$Name, [string]$Current, [string]$Hint) {
    while ($true) {
        Write-Host ""
        Write-Host $Hint
        if ($Current) { Write-Host "已找到 $Current" -ForegroundColor Green }
        $answer = Read-Host '粘贴路径，或按回车使用已找到的文件，输入 ? 浏览，输入 Q 取消'
        if ($answer -eq 'Q') { throw '已取消，配置未写入。' }
        if (!$answer -and $Current) { return $Current }
        if (!$answer -or $answer -eq '?') {
            Add-Type -AssemblyName System.Windows.Forms
            $dialog = New-Object System.Windows.Forms.OpenFileDialog
            try {
                $dialog.Title = "选择 $Name"
                $dialog.Filter = "$Name|$Name"
                if ($dialog.ShowDialog() -ne 'OK') { continue }
                $answer = $dialog.FileName
            } finally { $dialog.Dispose() }
        }
        $selected = Resolve-ToolFile $Name $answer
        if ($selected) { return $selected }
        Write-Warning "路径无效。$Hint"
    }
}

if (!$Mode) {
    if ($W2l -and !$Launcher -and !$Warcraft) { $Mode = 'Build' }
    elseif (!$W2l -and ($Launcher -or $Warcraft)) { $Mode = 'Play' }
    elseif ($NonInteractive -or $W2l) { $Mode = 'All' }
    else {
        Write-Host '首次配置 · 只检查工具文件，不会启动游戏'
        Write-Host '1  测试和打包（W2L）'
        Write-Host '2  试玩已有地图（YDWE 和魔兽）'
        Write-Host '3  全部配置'
        switch (Read-Host '请选择 1、2 或 3') {
            '1' { $Mode = 'Build' }
            '2' { $Mode = 'Play' }
            '3' { $Mode = 'All' }
            default { throw '已取消，配置未写入。' }
        }
    }
}
$required = switch ($Mode) {
    Build { 'w2l' }
    Play  { 'launcher'; 'warcraft' }
    All   { $names.Keys }
}
$previous = if (Test-Path -LiteralPath $file -PathType Leaf) {
    Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
}
$config = [ordered]@{}
foreach ($key in $names.Keys) {
    $name = $names[$key]
    $hint = "请选择 $name。"
    if ($key -eq 'w2l') { $hint = '请选择 w2l.exe 或它的目录。该目录中必须包含 bin\w3x2lni-lua.exe。' }
    if ($given[$key]) {
        $selected = Resolve-ToolFile $name $given[$key]
    } else {
        $selected = Resolve-ToolFile $name $previous.$key
        if ($key -in $required) {
            if (!$selected) { $selected = Find-ToolFile $name }
            if (!$NonInteractive) { $selected = Read-ToolFile $name $selected $hint }
        }
    }
    if (!$selected -and ($given[$key] -or $key -in $required)) { throw "未找到有效的 $name。$hint" }
    if ($selected) { $config[$key] = $selected }
}

# Only persist the machine-specific paths after all requested checks have succeeded.
$json = ($config | ConvertTo-Json) + [Environment]::NewLine
[IO.File]::WriteAllText($file, $json, (New-Object Text.UTF8Encoding($false)))
Write-Host "已保存到 $file" -ForegroundColor Green
foreach ($key in $config.Keys) { Write-Host "$($names[$key])  $($config[$key])" }
