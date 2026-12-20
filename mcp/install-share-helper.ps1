$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$bin = Join-Path $PSScriptRoot 'bin'
New-Item -ItemType Directory -Path $bin -Force | Out-Null
$pending = Join-Path $bin 'cloudflared.exe.download'
$expected = '2493dbc168923bb3e59e5e7716f71deced92992eea9acd6e9d74f84ac7751343'
Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/cloudflare/cloudflared/releases/download/2026.10.7/cloudflared-windows-amd64.exe' -OutFile $pending -TimeoutSec 120
if ((Get-FileHash -LiteralPath $pending -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) {
    throw 'Official cloudflared checksum verification failed; nothing was executed.'
}
Move-Item -LiteralPath $pending -Destination (Join-Path $bin 'cloudflared.exe') -Force
Write-Output 'Verified Cloudflare sharing component is ready.'
