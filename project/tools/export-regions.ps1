param([string]$ProjectPath = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression
$inputFile=Join-Path $ProjectPath 'excelData\区域数据.xlsx'
$outputFile=Join-Path $ProjectPath 'map\script\data\region_config.lua'
$rowsFile=Join-Path $ProjectPath 'map\script\data\region_rows.lua'
$stream=[IO.File]::Open($inputFile,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
$archive=New-Object IO.Compression.ZipArchive($stream,[IO.Compression.ZipArchiveMode]::Read)
function Read-ZipXml([string]$Name) {
    $entry=$archive.GetEntry($Name)
    if (-not $entry) { return $null }
    $reader=New-Object IO.StreamReader($entry.Open())
    try { return [xml]$reader.ReadToEnd() } finally { $reader.Dispose() }
}
try {
    $shared=Read-ZipXml 'xl/sharedStrings.xml'
    $strings=@()
    if ($shared) { $strings=@($shared.sst.si | ForEach-Object { ($_.SelectNodes('.//*[local-name()="t"]') | ForEach-Object {$_.InnerText}) -join '' }) }
    $sheet=Read-ZipXml 'xl/worksheets/sheet1.xml'
    if (-not $sheet) { throw 'Region workbook has no first worksheet.' }
    $regions=[ordered]@{}
    $regionRows=[ordered]@{}
    foreach ($row in $sheet.worksheet.sheetData.row) {
        $values=@{}
        foreach ($cell in $row.c) {
            $col=([string]$cell.r) -replace '\d',''
            $value=[string]$cell.v
            if ($cell.t -eq 's') { $value=$strings[[int]$value] }
            elseif ($cell.t -eq 'inlineStr') { $value=($cell.SelectNodes('.//*[local-name()="t"]') | ForEach-Object {$_.InnerText}) -join '' }
            $values[$col]=$value
        }
        $name=([string]$values['A']).Trim()
        if (-not $name -or $name -eq '名称' -or $name.StartsWith('#')) { continue }
        if ($regions.Contains($name)) { throw "Duplicate region: $name" }
        $coords=@(([string]$values['B']).Split(',') | ForEach-Object { [double]::Parse($_.Trim(),[Globalization.CultureInfo]::InvariantCulture) })
        if ($coords.Count -notin @(2,4)) { throw "Region $name needs 2 or 4 coordinates." }
        if ($coords.Count -eq 4 -and ($coords[0] -ge $coords[2] -or $coords[1] -ge $coords[3])) { throw "Invalid rectangle: $name" }
        $regions[$name]=$coords
        $regionRows[[string]$row.r]=$name
    }
    foreach ($required in @('科技商店1','树1','杂货店1')) { if (-not $regions.Contains($required)) { throw "Missing region: $required" } }
    $lines=@('-- Generated from excelData/区域数据.xlsx by tools/export-regions.ps1.','-- Edit the workbook and rebuild; rectangle values are minX,minY,maxX,maxY.','return {')
    foreach ($name in $regions.Keys) {
        $key=$name.Replace('\','\\').Replace('"','\"').Replace("`r",'\r').Replace("`n",'\n')
        $coords=($regions[$name] | ForEach-Object {$_.ToString('R',[Globalization.CultureInfo]::InvariantCulture)}) -join ', '
        $lines+='    ["'+$key+'"] = { '+$coords+' },'
    }
    $lines+='}'
    $rowLines=@('-- Generated row-to-region lookup from excelData/区域数据.xlsx.','return {')
    foreach ($rowNumber in $regionRows.Keys) {
        $key=$regionRows[$rowNumber].Replace('\','\\').Replace('"','\"').Replace("`r",'\r').Replace("`n",'\n')
        $rowLines+='    ['+$rowNumber+'] = "'+$key+'",'
    }
    $rowLines+='}'
    [IO.File]::WriteAllText($outputFile,($lines -join "`n")+"`n",(New-Object Text.UTF8Encoding($false)))
    [IO.File]::WriteAllText($rowsFile,($rowLines -join "`n")+"`n",(New-Object Text.UTF8Encoding($false)))
    Write-Output "Exported $($regions.Count) regions: $outputFile"
} finally { $archive.Dispose();$stream.Dispose() }


