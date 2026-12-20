param(
    [string]$InputPath = "042c2b8a-9e07-411d-a48c-0f9d9a5f9db2.png",
    [string]$OutputDir = "output\ui-assets"
)

Add-Type -AssemblyName System.Drawing

function Clamp([int]$Value, [int]$Min, [int]$Max) {
    if ($Value -lt $Min) { return $Min }
    if ($Value -gt $Max) { return $Max }
    return $Value
}

function Is-BackgroundPixel([System.Drawing.Color]$C) {
    $max = [Math]::Max($C.R, [Math]::Max($C.G, $C.B))
    $min = [Math]::Min($C.R, [Math]::Min($C.G, $C.B))
    $span = $max - $min
    $luma = 0.2126 * $C.R + 0.7152 * $C.G + 0.0722 * $C.B

    if ($luma -lt 34) { return $true }
    if ($luma -lt 58 -and $C.B -ge $C.R -and $span -lt 42) { return $true }
    if ($luma -lt 72 -and $C.R -lt 96 -and $C.G -lt 96 -and $C.B -lt 130 -and $span -lt 55) { return $true }
    if ($C.R -lt 35 -and $C.G -lt 38 -and $C.B -lt 55) { return $true }
    return $false
}

function Make-Cutout([System.Drawing.Bitmap]$Bmp) {
    $w = $Bmp.Width
    $h = $Bmp.Height
    $count = $w * $h
    $visited = New-Object bool[] $count
    $queue = New-Object 'System.Collections.Generic.Queue[int]'

    function Enqueue([int]$X, [int]$Y) {
        if ($X -lt 0 -or $X -ge $w -or $Y -lt 0 -or $Y -ge $h) { return }
        $idx = $Y * $w + $X
        if ($visited[$idx]) { return }
        $c = $Bmp.GetPixel($X, $Y)
        if (-not (Is-BackgroundPixel $c)) { return }
        $visited[$idx] = $true
        $queue.Enqueue($idx)
    }

    for ($x = 0; $x -lt $w; $x++) {
        Enqueue $x 0
        Enqueue $x ($h - 1)
    }
    for ($y = 0; $y -lt $h; $y++) {
        Enqueue 0 $y
        Enqueue ($w - 1) $y
    }

    while ($queue.Count -gt 0) {
        $idx = $queue.Dequeue()
        $x = $idx % $w
        $y = [int][Math]::Floor($idx / $w)
        Enqueue ($x + 1) $y
        Enqueue ($x - 1) $y
        Enqueue $x ($y + 1)
        Enqueue $x ($y - 1)
    }

    $out = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $h; $y++) {
        for ($x = 0; $x -lt $w; $x++) {
            $idx = $y * $w + $x
            $c = $Bmp.GetPixel($x, $y)
            if ($visited[$idx]) {
                $out.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, $c.R, $c.G, $c.B))
            } else {
                $out.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $c.R, $c.G, $c.B))
            }
        }
    }
    return $out
}

function Save-Crop([System.Drawing.Bitmap]$Source, [string]$Name, [int]$X, [int]$Y, [int]$W, [int]$H) {
    $x0 = Clamp $X 0 ($Source.Width - 1)
    $y0 = Clamp $Y 0 ($Source.Height - 1)
    $x1 = Clamp ($X + $W) 1 $Source.Width
    $y1 = Clamp ($Y + $H) 1 $Source.Height
    $rect = New-Object System.Drawing.Rectangle $x0, $y0, ($x1 - $x0), ($y1 - $y0)
    $crop = $Source.Clone($rect, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $cutout = Make-Cutout $crop
    $path = Join-Path $OutputDir "$Name.png"
    $cutout.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $crop.Dispose()
    $cutout.Dispose()
    Write-Output $path
}

if (-not (Test-Path -LiteralPath $InputPath)) {
    throw "Input image not found: $InputPath"
}

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

$source = [System.Drawing.Bitmap]::FromFile((Resolve-Path -LiteralPath $InputPath))

$assets = @(
    @{ Name = "01-top-left-main-panel"; X = 0; Y = 0; W = 455; H = 365 },
    @{ Name = "02-right-vertical-toolbar"; X = 354; Y = 8; W = 84; H = 350 },
    @{ Name = "03-left-small-card"; X = 41; Y = 381; W = 139; H = 195 },
    @{ Name = "04-bottom-left-dial"; X = 139; Y = 558; W = 351; H = 327 },
    @{ Name = "05-top-currency-bar"; X = 878; Y = 6; W = 760; H = 80 },
    @{ Name = "06-top-coin-counter"; X = 878; Y = 6; W = 176; H = 64 },
    @{ Name = "07-top-ingot-counter"; X = 1094; Y = 8; W = 236; H = 62 },
    @{ Name = "08-top-meat-counter"; X = 1285; Y = 8; W = 240; H = 62 },
    @{ Name = "09-settings-button"; X = 1565; Y = 8; W = 70; H = 72 },
    @{ Name = "10-bottom-right-skill-cluster"; X = 872; Y = 486; W = 715; H = 392 },
    @{ Name = "11-skill-orb"; X = 1316; Y = 576; W = 268; H = 286 },
    @{ Name = "12-learn-skill-button"; X = 1512; Y = 736; W = 107; H = 136 },
    @{ Name = "13-blue-crystal-skill"; X = 1147; Y = 535; W = 111; H = 107 },
    @{ Name = "14-recharge-row"; X = 881; Y = 637; W = 407; H = 107 },
    @{ Name = "15-recharge-grid"; X = 880; Y = 532; W = 706; H = 334 },
    @{ Name = "16-top-left-frame-only"; X = 6; Y = 8; W = 433; H = 350 },
    @{ Name = "17-decorative-flowers"; X = 8; Y = 13; W = 432; H = 350 }
)

foreach ($asset in $assets) {
    Save-Crop $source $asset.Name $asset.X $asset.Y $asset.W $asset.H
}

$source.Dispose()
