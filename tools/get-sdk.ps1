# Fetches the packaging tools. Run once; build-msix.ps1 does the rest.
#
# makeappx, makepri and signtool normally arrive with the Windows SDK, which
# is a multi-gigabyte install and wants administrator rights. The same
# executables are published in a NuGet package, which is a 21 MB download that
# needs neither. Delete tools\sdk to undo.

$ErrorActionPreference = 'Stop'

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$dest = Join-Path $here 'sdk'
$zip  = Join-Path $here 'sdk.zip'
$url  = 'https://www.nuget.org/api/v2/package/Microsoft.Windows.SDK.BuildTools'

if (Test-Path (Join-Path $dest 'bin')) {
    $v = Get-ChildItem (Join-Path $dest 'bin') -Directory | Select-Object -First 1
    Write-Host "  already present: $($v.Name)" -ForegroundColor DarkGray
    exit 0
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "  downloading the Windows SDK build tools..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing

Write-Host "  extracting..." -ForegroundColor Cyan
$tmp = Join-Path $here 'sdk-tmp'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
Remove-Item $zip -Force

# The package carries far more than the three tools that are wanted, so only
# bin\ is kept.
New-Item -ItemType Directory -Force $dest | Out-Null
Move-Item (Join-Path $tmp 'bin') (Join-Path $dest 'bin')
Remove-Item $tmp -Recurse -Force

$ver = (Get-ChildItem (Join-Path $dest 'bin') -Directory | Select-Object -First 1).Name
foreach ($t in 'makeappx.exe', 'makepri.exe', 'signtool.exe') {
    $p = Join-Path $dest "bin\$ver\x64\$t"
    if (-not (Test-Path $p)) { throw "extracted, but $t is missing" }
}

Write-Host "  ready: $ver. Now run build-msix.ps1" -ForegroundColor Green
