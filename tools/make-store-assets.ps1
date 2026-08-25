# Builds every image the Store listing asks for.
#
# The package carries its own logos; these are the separate set Partner Center
# uses on the listing page itself. All of them come from the same src/icon.c
# the program draws its window icon with, so nothing can drift.
#
#   .\tools\make-store-assets.ps1
#
# Writes docs/store/.

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
Add-Type -AssemblyName System.Drawing

$out = 'docs\store'
$bmp = 'build\assets-bmp'
New-Item -ItemType Directory -Force $out | Out-Null

$BG     = [Drawing.Color]::FromArgb(31, 31, 31)   # exactly the near-black makeassets paints, so the mark leaves no seam
$ACCENT = [Drawing.Color]::FromArgb(59, 158, 245)
$DIM    = [Drawing.Color]::FromArgb(155, 155, 155)

Write-Host ""
Write-Host "  rendering the mark" -ForegroundColor Cyan
if (Test-Path $bmp) { Remove-Item $bmp -Recurse -Force }
New-Item -ItemType Directory -Force $bmp | Out-Null
& .\tools\tcc\tcc.exe -Wall tools\makeassets.c -o build\makeassets.exe -lkernel32 -luser32 -lgdi32
if ($LASTEXITCODE -ne 0) { throw 'makeassets failed to compile' }
& .\build\makeassets.exe $bmp | Out-Null

function Convert-Bmp([string]$name, [string]$dest) {
    $img = [Drawing.Bitmap]::FromFile("$PWD\$bmp\$name.bmp")
    $img.Save("$PWD\$out\$dest", [Drawing.Imaging.ImageFormat]::Png)
    $img.Dispose()
    Write-Host ("  {0}" -f $dest) -ForegroundColor Green
}

# ------------------------------------------------- the three tile icons

Write-Host ""
Write-Host "  Store display images" -ForegroundColor Cyan
Convert-Bmp 'StoreTile-300' 'tile-300x300.png'
Convert-Bmp 'StoreTile-150' 'tile-150x150.png'
Convert-Bmp 'StoreTile-71'  'tile-71x71.png'

# ------------------------------------------------------- composed art

$mark = [Drawing.Bitmap]::FromFile("$PWD\$bmp\Mark-1000.bmp")

# The mark is rendered on the same near-black as everything else, so it can be
# drawn straight on without any transparency work.
function New-Art {
    param(
        [string]$File, [int]$W, [int]$H,
        [int]$MarkSize, [int]$MarkY,
        [string]$Title, [string]$Tag,
        [int]$TitlePx = 0, [int]$TagPx = 0
    )

    $c = New-Object Drawing.Bitmap($W, $H)
    $g = [Drawing.Graphics]::FromImage($c)
    $g.SmoothingMode     = 'AntiAlias'
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.TextRenderingHint = 'ClearTypeGridFit'
    $g.Clear($BG)

    $g.DrawImage($mark, [int](($W - $MarkSize) / 2), $MarkY, $MarkSize, $MarkSize)

    $fmt = New-Object Drawing.StringFormat
    $fmt.Alignment = 'Center'

    if ($Title) {
        if ($TitlePx -eq 0) { $TitlePx = [int]($W * 0.11) }
        $f = New-Object Drawing.Font('Segoe UI Semibold', $TitlePx, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
        $b = New-Object Drawing.SolidBrush([Drawing.Color]::White)
        $y = $MarkY + $MarkSize + [int]($H * 0.045)
        $box = New-Object Drawing.RectangleF([float]0, [float]$y, [float]$W, [float]($TitlePx * 2))
        $g.DrawString($Title, $f, $b, $box, $fmt)
        $f.Dispose(); $b.Dispose()
    }

    if ($Tag) {
        if ($TagPx -eq 0) { $TagPx = [int]($W * 0.042) }
        $f = New-Object Drawing.Font('Segoe UI', $TagPx, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
        $b = New-Object Drawing.SolidBrush($DIM)
        $y = $MarkY + $MarkSize + [int]($H * 0.045) + [int]($TitlePx * 1.5)
        if (-not $Title) { $y = $MarkY + $MarkSize + [int]($H * 0.05) }
        $box = New-Object Drawing.RectangleF([float]($W * 0.1), [float]$y, [float]($W * 0.8), [float]($TagPx * 4))
        $g.DrawString($Tag, $f, $b, $box, $fmt)
        $f.Dispose(); $b.Dispose()
    }

    $c.Save("$PWD\$out\$File", [Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $c.Dispose(); $fmt.Dispose()
    Write-Host ("  {0}  {1} x {2}" -f $File, $W, $H) -ForegroundColor Green
}

Write-Host ""
Write-Host "  Store logos" -ForegroundColor Cyan

# 9:16 poster art. This is the main logo customers see on Windows 10 and 11,
# so it carries the name.
New-Art -File 'poster-720x1080.png'  -W 720  -H 1080 -MarkSize 400 -MarkY 250 `
        -Title 'WakeWhile' -Tag 'Stay awake while it''s working' -TitlePx 76 -TagPx 30
New-Art -File 'poster-1440x2160.png' -W 1440 -H 2160 -MarkSize 800 -MarkY 500 `
        -Title 'WakeWhile' -Tag 'Stay awake while it''s working' -TitlePx 152 -TagPx 60

# 1:1 box art, used where the poster does not fit.
New-Art -File 'box-1080x1080.png' -W 1080 -H 1080 -MarkSize 470 -MarkY 210 `
        -Title 'WakeWhile' -Tag 'Stay awake while it''s working' -TitlePx 96 -TagPx 38
New-Art -File 'box-2160x2160.png' -W 2160 -H 2160 -MarkSize 940 -MarkY 420 `
        -Title 'WakeWhile' -Tag 'Stay awake while it''s working' -TitlePx 192 -TagPx 76

Write-Host ""
Write-Host "  hero art" -ForegroundColor Cyan

# 16:9 super hero art. Partner Center is explicit that this one must not carry
# the product's title, so it gets the mark and the tagline only.
New-Art -File 'hero-1920x1080.png' -W 1920 -H 1080 -MarkSize 420 -MarkY 250 `
        -Title '' -Tag 'Keeps Windows awake only while your app is actually working' -TagPx 44
New-Art -File 'hero-3840x2160.png' -W 3840 -H 2160 -MarkSize 840 -MarkY 500 `
        -Title '' -Tag 'Keeps Windows awake only while your app is actually working' -TagPx 88

$mark.Dispose()

Write-Host ""
Write-Host "  all assets are in $out" -ForegroundColor Cyan
Write-Host ""
