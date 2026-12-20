param([switch]$SelfTest)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$workspace = Split-Path -Parent $PSScriptRoot
$runner = Join-Path $PSScriptRoot 'production.ps1'
$shell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
try {
    $local = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $project = (Resolve-Path -LiteralPath (Join-Path $workspace $local.project)).Path
    if (!(Test-Path -LiteralPath (Join-Path $project '.w3x'))) { throw "找不到地图工程 $project" }
} catch {
    if ($SelfTest) { throw }
    [void][Windows.Forms.MessageBox]::Show("请检查 scripts\local-tools.json`n$($_.Exception.Message)", '小偷 · 制作台')
    return
}

$links = [ordered]@{
    Editor = Join-Path $workspace '一键打开UI制作器.cmd'
    Data   = Join-Path $project 'tools\data'
    Docs   = Join-Path $workspace 'war3lua知识库\README.md'
    Maps   = Join-Path $project '.vscode\build'
    Logs   = Join-Path $project '.vscode\logs'
}
$reportPath = Join-Path $links.Logs 'last-production.json'
foreach ($folder in @($links.Logs,$links.Maps)) { [void][IO.Directory]::CreateDirectory($folder) }
$actions = [ordered]@{ Quick='快速检查'; Play='打包试玩'; Release='完整验收'; Build='只打包'; Verify='完整测试' }
$tools = [ordered]@{ Editor='打开 UI 制作器'; Data='配置目录'; Docs='知识库'; Maps='地图目录'; Logs='查看日志' }
$scopes = [ordered]@{ auto='自动识别改动'; flow='游戏流程'; gear='装备与背包'; skill='技能'; ui='界面'; combat='战斗'; profile='存档与养成'; all='全部测试' }
$scoped = @('Quick','Play','Build')
$task = $null

$form = [Windows.Forms.Form]::new()
$form.Text = '小偷 · 制作台'
$form.StartPosition = 'CenterScreen'
$form.AutoScaleMode = 'None'
$form.BackColor = [Drawing.ColorTranslator]::FromHtml('#F3F6F8')
$form.ShowIcon = $false
$form.SuspendLayout()
$graphics = $form.CreateGraphics()
$area = [Windows.Forms.Screen]::FromControl($form).WorkingArea
$scale = [Math]::Min($graphics.DpiX / 96.0, [Math]::Min($area.Width / 790.0, $area.Height / 530.0))
$graphics.Dispose()
$form.ClientSize = [Drawing.Size]::new([int][Math]::Min(864*$scale, $area.Width-36), [int][Math]::Min(536*$scale, $area.Height-80))
$form.MinimumSize = [Drawing.Size]::new([int](748*$scale)+$form.Width-$form.ClientSize.Width,[int](432*$scale)+$form.Height-$form.ClientSize.Height)
$ink   = [Drawing.ColorTranslator]::FromHtml('#172F42')
$teal  = [Drawing.ColorTranslator]::FromHtml('#006D64')
$muted = [Drawing.ColorTranslator]::FromHtml('#506578')
$red   = [Drawing.ColorTranslator]::FromHtml('#A63929')
$normal = [Drawing.Font]::new('Microsoft YaHei UI', [single](14*$scale), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
$bold   = [Drawing.Font]::new('Microsoft YaHei UI', [single](16*$scale), [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
$large  = [Drawing.Font]::new('Microsoft YaHei UI', [single](25*$scale), [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)

function New-StudioControl($type, $caption, $font = $normal) {
    $control = New-Object -TypeName "System.Windows.Forms.$type"
    $control.Text = $caption
    $control.Font = $font
    $control.ForeColor = $ink
    if ($type -eq 'Label') {
        $control.TextAlign = 'MiddleLeft'
        $control.AutoEllipsis = $true
        $control.UseMnemonic = $false
    }
    $form.Controls.Add($control)
    return $control
}

$title = New-StudioControl Label '小偷 · 制作台' $large
$subtitle = New-StudioControl Label '检查范围适用于快速检查、打包试玩和只打包。'
$subtitle.ForeColor = $muted
$scopeLabel = New-StudioControl Label '检查范围'
$scope = New-StudioControl ComboBox ''
$scope.DropDownStyle = 'DropDownList'
$scope.Items.AddRange([object[]]$scopes.Values)
$scope.SelectedIndex = 0
$buttons = @{}
foreach ($key in @($actions.Keys) + @($tools.Keys)) {
    $button = New-StudioControl Button ($actions + $tools)[$key]
    $button.Tag = $key
    $button.Cursor = 'Hand'
    $button.FlatStyle = 'Flat'
    $button.FlatAppearance.BorderColor = [Drawing.ColorTranslator]::FromHtml('#CCD8DF')
    $button.BackColor = [Drawing.Color]::White
    if ($key -in 'Quick','Play','Release') { $button.Font = $bold }
    if ($key -eq 'Quick') {
        $button.ForeColor = [Drawing.Color]::White
        $button.BackColor = $teal
        $button.FlatAppearance.BorderSize = 0
    }
    $button.Add_Click({ param($sender, $e) Invoke-StudioCommand $sender.Tag })
    $buttons[$key] = $button
}
$hints = foreach ($text in '运行所选测试，不打包','检查通过后打包并启动游戏','完整测试、打包并核对包内文件') {
    $hint = New-StudioControl Label $text
    $hint.TextAlign = 'MiddleCenter'
    $hint.ForeColor = $muted
    $hint
}
$status = New-StudioControl Label '就绪' $bold
$status.ForeColor = $teal
$elapsed = New-StudioControl Label ''
$elapsed.ForeColor = $muted
$elapsed.TextAlign = 'MiddleRight'
$output = New-StudioControl TextBox ''
$output.Multiline = $true
$output.ReadOnly = $true
$output.ScrollBars = 'Vertical'
$output.BorderStyle = 'None'
$output.BackColor = [Drawing.Color]::White
$paper = New-StudioControl Panel ''
$paper.BackColor = [Drawing.Color]::White
$paper.Controls.Add($output)

function Set-StudioBounds($control, $x, $y, $width, $height) {
    $control.SetBounds([int]($x*$scale), [int]($y*$scale), [int]($width*$scale), [int]($height*$scale))
}
function Set-StudioLayout {
    $w = $form.ClientSize.Width/$scale - 48
    $h = $form.ClientSize.Height/$scale
    Set-StudioBounds $title 22 17 ($w-295) 36
    Set-StudioBounds $subtitle 22 55 ($w-246) 25
    Set-StudioBounds $scopeLabel ($w-229) 27 75 30
    Set-StudioBounds $scope ($w-153) 29 177 30
    $col = ($w-24)/3
    for ($i = 0; $i -lt 3; $i++) {
        $x = 24 + $i*($col+12)
        Set-StudioBounds $buttons[@('Quick','Play','Release')[$i]] $x 98 $col 54
        Set-StudioBounds $hints[$i] $x 157 $col 29
    }
    $x = 24
    $unit = ($w-50)/6.4
    foreach ($key in 'Build','Verify','Editor','Data','Docs','Maps') {
        $width = if ($key -eq 'Editor') { $unit*1.4 } else { $unit }
        Set-StudioBounds $buttons[$key] $x 205 $width 37
        $x += $width + 10
    }
    Set-StudioBounds $status 23 266 ($w-244) 34
    Set-StudioBounds $elapsed ($w-223) 266 140 34
    Set-StudioBounds $buttons.Logs ($w-68) 266 92 34
    Set-StudioBounds $paper 24 312 $w ($h-336)
    Set-StudioBounds $output 15 12 ($w-30) ($h-360)
}
$form.Add_Resize({ if ($form.WindowState -ne 'Minimized') { Set-StudioLayout } })
$form.ResumeLayout()
Set-StudioLayout

function Read-StudioReport {
    if (Test-Path -LiteralPath $reportPath -PathType Leaf) {
        try { return Get-Content -LiteralPath $reportPath -Encoding UTF8 -Raw | ConvertFrom-Json } catch { return $null }
    }
}
function Show-StudioReport($report) {
    $export = if ($report.exported) { '已导出配置' } else { '沿用现有配置' }
    $when = Get-Date -Format 'yyyy-MM-dd HH:mm:ss' -Date $report.finishedAt
    $output.AppendText("$when    $($actions[$report.action])    $($report.testCount) 组测试    $export`r`n")
    if ($report.error -and !$output.Text.Contains($report.error)) { $output.AppendText("$($report.error)`r`n") }
    if ($report.map -and $report.action -in 'Build','Play','Release') { $output.AppendText("地图  $($report.map)`r`n") }
    if ($report.log -and !$output.Text.Contains($report.log)) { $output.AppendText("日志  $($report.log)`r`n") }
}
function Set-StudioBusy([bool]$busy) {
    foreach ($key in $actions.Keys) { $buttons[$key].Enabled = !$busy }
    $scope.Enabled = !$busy
}
function Get-StudioArguments($action) {
    $argsText = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Action {1}' -f $runner, $action
    if ($action -in $scoped) { $argsText += ' -Scope ' + @($scopes.Keys)[$scope.SelectedIndex] }
    return $argsText
}
function Invoke-StudioCommand($key) {
    if ($SelfTest) { $script:clicked = $key; return }
    try {
        if ($links.Contains($key)) {
            $path = $links[$key]
            if ($key -in 'Logs','Docs') {
                $file = if ($key -eq 'Docs') { $path } else { (Read-StudioReport).log }
                if ($file -and (Test-Path -LiteralPath $file -PathType Leaf)) {
                    Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\notepad.exe') -ArgumentList ('"{0}"' -f $file)
                    return
                }
            }
            Invoke-Item -LiteralPath $path
            return
        }
        if ($script:task) { return }
        $info = [Diagnostics.ProcessStartInfo]::new($shell, (Get-StudioArguments $key))
        $info.WorkingDirectory = $workspace
        $info.UseShellExecute = $false
        $info.CreateNoWindow = $true
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        $info.StandardOutputEncoding = $info.StandardErrorEncoding = [Text.Encoding]::UTF8
        $previous = (Read-StudioReport).finishedAt
        $process = [Diagnostics.Process]::Start($info)
        $script:task = @{
            process=$process; key=$key; previous=$previous; watch=[Diagnostics.Stopwatch]::StartNew()
            line=$process.StandardOutput.ReadLineAsync(); errors=$process.StandardError.ReadToEndAsync()
        }
        Set-StudioBusy $true
        $output.Clear()
        [void]$output.Focus()
        $status.Text = "$($actions[$key])进行中"
        $status.ForeColor = $ink
        $timer.Start()
    } catch {
        $output.AppendText("$($_.Exception.Message)`r`n")
    }
}

# Two asynchronous readers keep child pipes draining without running PowerShell on worker threads.
$timer = [Windows.Forms.Timer]::new()
$timer.Interval = 150
$timer.Add_Tick({
    $run = $script:task
    $elapsed.Text = '{0:N1} 秒' -f $run.watch.Elapsed.TotalSeconds
    for ($i=0; $i -lt 64 -and $run.line -and $run.line.IsCompleted; $i++) {
        $line = $run.line.Result
        if ($null -eq $line) { $run.line = $null; break }
        $output.AppendText("$line`r`n")
        $run.line = $run.process.StandardOutput.ReadLineAsync()
    }
    if ($run.line -or !$run.errors.IsCompleted -or !$run.process.HasExited) { return }
    $timer.Stop()
    try {
        $ok = $run.process.ExitCode -eq 0
        if ($run.errors.Result) { $output.AppendText($run.errors.Result) }
        $report = Read-StudioReport
        if ($report -and $report.action -eq $run.key -and $report.finishedAt -ne $run.previous) {
            $ok = $ok -and $report.ok
            Show-StudioReport $report
        }
        $status.Text = $actions[$run.key] + $(if ($ok) { '完成' } else { '失败' })
        $status.ForeColor = if ($ok) { $teal } else { $red }
    } finally {
        $run.process.Dispose()
        $script:task = $null
        Set-StudioBusy $false
    }
})
$form.Add_FormClosing({
    param($sender, $e)
    if ($script:task -and $e.CloseReason -eq 'UserClosing') {
        $e.Cancel = $true
        $status.Text = '任务执行中，请完成后关闭'
    }
})

$last = Read-StudioReport
if ($last -and $last.action -and $last.finishedAt -and $actions.Contains($last.action)) {
    $status.Text = if ($last.ok) { '上次运行成功' } else { '上次运行失败' }
    if (!$last.ok) { $status.ForeColor = $red }
    $elapsed.Text = '{0:N1} 秒' -f ($last.durationMs / 1000)
    Show-StudioReport $last
} else {
    $output.Text = "工程  $project`r`n`r`n选择上方操作后，这里会显示进度和结果。"
}
try {
    if ($SelfTest) {
        if ($scope.Items.Count -ne 8 -or $scope.SelectedIndex -ne 0 -or $buttons.Count -ne 10) { throw 'Controls missing' }
        foreach ($path in @($runner,$shell) + @($links.Values)) {
            if (!(Test-Path -LiteralPath $path)) { throw "Missing: $path" }
        }
        $onClick = [Windows.Forms.Button].GetMethod('OnClick', [Reflection.BindingFlags]'Instance,NonPublic')
        foreach ($key in $buttons.Keys) {
            $script:clicked = $null
            $onClick.Invoke($buttons[$key], @([EventArgs]::Empty))
            if ($script:clicked -ne $key) { throw "Click binding: $key" }
        }
        foreach ($key in $actions.Keys) {
            for ($i=0; $i -lt $scope.Items.Count; $i++) {
                $scope.SelectedIndex = $i
                $expected = if ($key -in 'Play','Build','Quick') { ' -Scope ' + @($scopes.Keys)[$i] } else { '' }
                if (!(Get-StudioArguments $key).EndsWith("-Action $key$expected")) { throw "Arguments: $key $i" }
            }
        }
        Set-StudioBusy $true
        if ($scope.Enabled -or ($actions.Keys | Where-Object { $buttons[$_].Enabled })) { throw 'Busy controls' }
        Set-StudioBusy $false
        foreach ($size in @($form.Size, $form.MinimumSize)) {
            $form.Size = $size
            Set-StudioLayout
            if (!$paper.ClientRectangle.Contains($output.Bounds)) { throw 'Output out of bounds' }
            foreach ($item in $form.Controls) {
                if (!$form.ClientRectangle.Contains($item.Bounds) -or $item.Height -le 0) { throw "Out of bounds: $($item.Text)" }
            }
            foreach ($a in $buttons.Values) {
                foreach ($b in $buttons.Values) {
                    if ($a -ne $b -and $a.Bounds.IntersectsWith($b.Bounds)) { throw "Button overlap: $($a.Text)" }
                }
            }
        }
        Write-Output 'PASS: paths, 10 click bindings, 40 action/scope combinations, busy state and both layouts'
    } else {
        [void]$form.ShowDialog()
    }
} finally {
    $timer.Dispose()
    $form.Dispose()
    $normal.Dispose(); $bold.Dispose(); $large.Dispose()
}
