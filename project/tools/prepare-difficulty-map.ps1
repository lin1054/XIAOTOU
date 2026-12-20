$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$project=Split-Path -Parent $PSScriptRoot
$source=Join-Path $PSScriptRoot 'assets\difficulty-village-source.png'
$destination=Join-Path $project 'resource\UI\thief\difficulty-village.tga'
# A power-of-two native texture; the UI restores the painting's 3:2 aspect ratio.
$image=[Drawing.Image]::FromFile($source)
$bitmap=New-Object Drawing.Bitmap 1024,1024,([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$graphics=[Drawing.Graphics]::FromImage($bitmap)
$graphics.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$graphics.DrawImage($image,0,0,1024,1024)
$bits=$bitmap.LockBits((New-Object Drawing.Rectangle 0,0,1024,1024),[Drawing.Imaging.ImageLockMode]::ReadOnly,$bitmap.PixelFormat)
$pixels=New-Object byte[] (1024*1024*4)
[Runtime.InteropServices.Marshal]::Copy($bits.Scan0,$pixels,0,$pixels.Length)
$bitmap.UnlockBits($bits)
$header=New-Object byte[] 18
$header[2]=2;$header[13]=4;$header[15]=4;$header[16]=32;$header[17]=0x28
$stream=[IO.File]::Create($destination)
try{$stream.Write($header,0,18);$stream.Write($pixels,0,$pixels.Length)}finally{$stream.Dispose()}
$graphics.Dispose();$bitmap.Dispose();$image.Dispose()
Write-Output $destination
