# Builds the Store screenshots.
#
# The Store wants desktop screenshots at least 1366 x 768. WakeWhile's window
# is 427 x 677, and blowing that up would just look blurry, so each shot is
# the window placed at its own size on a 1366 x 768 canvas with a caption
# saying what it shows. Sharp pixels, right dimensions, and the caption does
# the work the screenshot alone cannot.
#
#   .\tools\make-store-shots.ps1
#
# Writes docs/store/*.png.

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
Add-Type -AssemblyName System.Drawing

$W = 1366
$H = 768
$out = 'docs\store'
New-Item -ItemType Directory -Force $out | Out-Null

# Matching the app's own dark palette, so the shots look like the product
# rather than like a template someone dropped it into.
$bg     = [Drawing.Color]::FromArgb(31, 31, 31)
$panel  = [Drawing.Color]::FromArgb(32, 32, 32)
$accent = [Drawing.Color]::FromArgb(59, 158, 245)
$dim    = [Drawing.Color]::FromArgb(150, 150, 150)

function New-Shot {
    param(
        [string]$File,
        [string]$Source,
        [string]$Title,
        [string]$Line1,
        [string]$Line2,
        [int]$MaxImageHeight = 620
    )

    $canvas = New-Object Drawing.Bitmap($W, $H)
    $g = [Drawing.Graphics]::FromImage($canvas)
    $g.SmoothingMode     = 'AntiAlias'
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.TextRenderingHint = 'ClearTypeGridFit'
    $g.Clear($bg)

    # A soft band behind the artwork so it does not float on flat black.
    $bandBrush = New-Object Drawing.SolidBrush($panel)
    $g.FillRectangle($bandBrush, 0, 0, [int]($W * 0.46), $H)

    $img = [Drawing.Image]::FromFile((Resolve-Path $Source))
    $iw = $img.Width
    $ih = $img.Height
    if ($ih -gt $MaxImageHeight) {
        $scale = $MaxImageHeight / $ih
        $iw = [int]($iw * $scale)
        $ih = $MaxImageHeight
    }
    $ix = [int](($W * 0.46 - $iw) / 2)
    $iy = [int](($H - $ih) / 2)

    # A quiet drop shadow, drawn as a few fading rectangles rather than a blur.
    for ($s = 8; $s -ge 1; $s--) {
        $a = [int](10 - $s)
        if ($a -lt 1) { $a = 1 }
        $sh = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb($a, 0, 0, 0))
        $g.FillRectangle($sh, ($ix - $s), ($iy - $s), ($iw + $s * 2), ($ih + $s * 2))
        $sh.Dispose()
    }
    $g.DrawImage($img, $ix, $iy, $iw, $ih)
    $img.Dispose()

    $tx = [int]($W * 0.46) + 70
    $tw = $W - $tx - 70

    $fTitle = New-Object Drawing.Font('Segoe UI Semibold', 30, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
    $fBody  = New-Object Drawing.Font('Segoe UI', 19, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
    $bTitle = New-Object Drawing.SolidBrush([Drawing.Color]::White)
    $bBody  = New-Object Drawing.SolidBrush($dim)
    $bRule  = New-Object Drawing.SolidBrush($accent)

    $fmt = New-Object Drawing.StringFormat
    $fmt.Trimming = 'Word'

    $y = 250
    $g.FillRectangle($bRule, $tx, ($y - 26), 46, 3)
    $g.DrawString($Title, $fTitle, $bTitle, (New-Object Drawing.RectangleF($tx, $y, $tw, 90)), $fmt)
    $y += 62
    if ($Line1) { $g.DrawString($Line1, $fBody, $bBody, (New-Object Drawing.RectangleF($tx, $y, $tw, 90)), $fmt); $y += 58 }
    if ($Line2) { $g.DrawString($Line2, $fBody, $bBody, (New-Object Drawing.RectangleF($tx, $y, $tw, 90)), $fmt) }

    $canvas.Save("$PWD\$out\$File", [Drawing.Imaging.ImageFormat]::Png)

    foreach ($d in $g, $canvas, $fTitle, $fBody, $bTitle, $bBody, $bRule, $bandBrush, $fmt) { $d.Dispose() }
    Write-Host ("  {0}  {1} x {2}" -f $File, $W, $H) -ForegroundColor Green
}

Write-Host ""
Write-Host "  building Store screenshots" -ForegroundColor Cyan

New-Shot -File '01-holding.png' -Source 'docs\images\shot-working.png' `
    -Title 'It holds while your app is working' `
    -Line1 'Pick the app you are waiting on and press one button. Windows stays awake for as long as that app is genuinely busy.' `
    -Line2 'CPU, disk, network and memory, sampled every second across the app and every process it spawns.'

New-Shot -File '02-letting-go.png' -Source 'docs\images\shot-counting.png' `
    -Title 'Then it lets go on its own' `
    -Line1 'When the work stops it waits to be sure, then releases the lock by itself. There is nothing to remember to switch off.' `
    -Line2 'Every limit is a slider with the live reading printed underneath, so no decision is hidden.'

New-Shot -File '03-tray-states.png' -Source 'docs\images\wakewhile-tray-states.png' `
    -Title 'An eye in the tray, open while it holds' `
    -Line1 'Green while the app is working, amber while it waits out the quiet, grey once the lock is released.' `
    -Line2 'Readable at a glance, and readable without colour.' `
    -MaxImageHeight 300

Write-Host ""
