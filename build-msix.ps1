# Builds WakeWhile.msix.
#
# Runs build.cmd first, renders the package logos from the same icon code the
# program draws with, lays the package out, and packs it.
#
#   .\build-msix.ps1              build a local test package
#   .\build-msix.ps1 -Sign        also sign it with a self-signed certificate
#
# The identity written into the package comes from packaging\identity.txt.
# Edit that, not the manifest.

[CmdletBinding()]
param(
    [switch]$Sign
)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
Add-Type -AssemblyName System.Drawing

function Step($n, $of, $what) {
    Write-Host ""
    Write-Host "  [$n/$of] $what" -ForegroundColor Cyan
}

# The SDK tools are fetched by tools\get-sdk.ps1, not committed.
$sdkBin = Get-ChildItem 'tools\sdk\bin' -Directory -ErrorAction SilentlyContinue |
          Sort-Object Name -Descending | Select-Object -First 1
if (-not $sdkBin) {
    Write-Host "  the packaging tools are missing. Run this first:" -ForegroundColor Yellow
    Write-Host "    powershell -ExecutionPolicy Bypass -File tools\get-sdk.ps1"
    exit 1
}
$makeappx = Join-Path $sdkBin.FullName 'x64\makeappx.exe'
$makepri  = Join-Path $sdkBin.FullName 'x64\makepri.exe'
$signtool = Join-Path $sdkBin.FullName 'x64\signtool.exe'

# ---------------------------------------------------------------- 1. the exe

Step 1 5 'WakeWhile.exe'
cmd /c '.\build.cmd'
if ($LASTEXITCODE -ne 0) { throw 'build.cmd failed' }

# ------------------------------------------------------------- 2. the logos

Step 2 5 'package logos'
$bmp = 'build\assets-bmp'
$pkg = 'build\pkg'
foreach ($d in $bmp, $pkg, "$pkg\Assets") {
    if (Test-Path $d) { Remove-Item $d -Recurse -Force }
    New-Item -ItemType Directory -Force $d | Out-Null
}

& .\tools\tcc\tcc.exe -Wall tools\makeassets.c -o build\makeassets.exe -lkernel32 -luser32 -lgdi32
if ($LASTEXITCODE -ne 0) { throw 'makeassets failed to compile' }
& .\build\makeassets.exe $bmp | Out-Null

# The package format takes PNG only, and TinyCC has no PNG encoder, so the
# renderer emits BMP and the conversion happens here.
foreach ($f in Get-ChildItem $bmp -Filter *.bmp) {
    $img = [Drawing.Bitmap]::FromFile($f.FullName)
    $img.Save("$PWD\$pkg\Assets\$($f.BaseName).png", [Drawing.Imaging.ImageFormat]::Png)
    $img.Dispose()
}

# The manifest names logos without a scale qualifier. A resources.pri maps
# those to the scaled variants, but an unqualified copy means the package is
# still correct if the index is ever missing.
foreach ($base in 'Square44x44Logo','Square71x71Logo','Square150x150Logo',
                  'Square310x310Logo','Wide310x150Logo','StoreLogo','SplashScreen') {
    $src = "$pkg\Assets\$base.scale-100.png"
    if (Test-Path $src) { Copy-Item $src "$pkg\Assets\$base.png" }
}
Write-Host "        $((Get-ChildItem "$pkg\Assets").Count) images"

# ---------------------------------------------------------- 3. the manifest

Step 3 5 'manifest'
$id = @{}
foreach ($line in Get-Content 'packaging\identity.txt') {
    if ($line -match '^\s*#') { continue }
    if ($line -match '^\s*(\w+)\s*=\s*(.+?)\s*$') { $id[$matches[1]] = $matches[2] }
}
foreach ($k in 'Name','Publisher','PublisherDisplayName','Version') {
    if (-not $id[$k]) { throw "packaging\identity.txt is missing $k" }
}

$manifest = Get-Content 'packaging\AppxManifest.xml' -Raw
$manifest = $manifest -replace '(<Identity\s[^>]*?\bName=")[^"]*(")',            "`${1}$($id.Name)`${2}"
$manifest = $manifest -replace '(<Identity[\s\S]*?\bPublisher=")[^"]*(")',       "`${1}$($id.Publisher)`${2}"
$manifest = $manifest -replace '(<Identity[\s\S]*?\bVersion=")[^"]*(")',         "`${1}$($id.Version)`${2}"
$manifest = $manifest -replace '(<PublisherDisplayName>)[^<]*(</PublisherDisplayName>)', "`${1}$($id.PublisherDisplayName)`${2}"
Set-Content "$pkg\AppxManifest.xml" $manifest -Encoding UTF8

Copy-Item 'WakeWhile.exe' "$pkg\WakeWhile.exe"
Write-Host "        identity : $($id.Name)"
Write-Host "        publisher: $($id.Publisher)"
Write-Host "        version  : $($id.Version)"

if ($id.Publisher -like '*Local Test*') {
    Write-Host "        NOTE: local test identity. Not submittable." -ForegroundColor Yellow
}

# ------------------------------------------------------- 4. resource index

Step 4 5 'resource index'
$priCfg = 'build\priconfig.xml'
if (Test-Path $priCfg) { Remove-Item $priCfg }
& $makepri createconfig /cf $priCfg /dq en-US /o | Out-Null
Push-Location $pkg
& $makepri new /pr . /cf ..\priconfig.xml /of resources.pri /o | Out-Null
$priOk = ($LASTEXITCODE -eq 0)
Pop-Location
if ($priOk) { Write-Host "        resources.pri written" }
else        { Write-Host "        makepri failed; the unqualified logos carry it" -ForegroundColor Yellow }

# --------------------------------------------------------------- 5. the msix

Step 5 5 'packing'
$out = 'build\WakeWhile.msix'
if (Test-Path $out) { Remove-Item $out }
& $makeappx pack /d $pkg /p $out /o
if ($LASTEXITCODE -ne 0) { throw 'makeappx failed' }

if ($Sign) {
    $subject = $id.Publisher
    $cert = Get-ChildItem Cert:\CurrentUser\My |
            Where-Object { $_.Subject -eq $subject } | Select-Object -First 1
    if (-not $cert) {
        Write-Host "        creating a self-signed certificate for $subject"
        $cert = New-SelfSignedCertificate -Type Custom -Subject $subject `
                  -KeyUsage DigitalSignature -FriendlyName 'WakeWhile test signing' `
                  -CertStoreLocation 'Cert:\CurrentUser\My' `
                  -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
    }
    $pfx = 'build\wakewhile-test.pfx'
    $pw = ConvertTo-SecureString -String 'wakewhile' -Force -AsPlainText
    Export-PfxCertificate -Cert "Cert:\CurrentUser\My\$($cert.Thumbprint)" -FilePath $pfx -Password $pw | Out-Null
    & $signtool sign /fd SHA256 /a /f $pfx /p 'wakewhile' $out
    if ($LASTEXITCODE -ne 0) { throw 'signing failed' }
    Write-Host "        signed with $($cert.Thumbprint)"
}

Write-Host ""
$size = (Get-Item $out).Length
Write-Host ("  {0}  {1:N0} bytes" -f $out, $size) -ForegroundColor Green
Write-Host ""
