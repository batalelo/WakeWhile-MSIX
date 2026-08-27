# Builds the Store screenshots.
#
# The Store wants desktop screenshots at least 1366 x 768. WakeWhile's window
# is 429 x 685 and the tray strip is 900 x 300, so neither is enlarged: each
# shot places the artwork at its own size on a 1366 x 768 canvas with a caption
# saying what it shows. Every pixel is one real pixel. Blowing a 429 px window
# up to fill a 1920 px canvas would only invent detail that was never captured,
# so the canvas stays the size the artwork genuinely fills.
#
# Two layouts, picked by what fits:
#
#   side by side   the tall app window on the left, caption on the right
#   full width     the wide tray strip centred, caption above it
#
# The tray strip needs its own layout because it is 900 px across while the
# left band is only 628. Constraining height alone put it at x = -136, which
# sliced the first tray state off the canvas entirely, so Add-Art now bounds
# both dimensions.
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

function New-Canvas {
    $c = New-Object Drawing.Bitmap -ArgumentList $W, $H
    $g = [Drawing.Graphics]::FromImage($c)
    $g.SmoothingMode     = 'AntiAlias'
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.PixelOffsetMode   = 'Half'
    $g.TextRenderingHint = 'ClearTypeGridFit'
    $g.Clear($bg)
    ,@($c, $g)
}

# A quiet drop shadow, drawn as a few fading rectangles rather than a blur.
function Add-Shadow($g, [int]$x, [int]$y, [int]$w, [int]$h) {
    for ($s = 8; $s -ge 1; $s--) {
        $a = 10 - $s
        if ($a -lt 1) { $a = 1 }
        $br = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb($a, 0, 0, 0))
        $g.FillRectangle($br, ($x - $s), ($y - $s), ($w + $s * 2), ($h + $s * 2))
        $br.Dispose()
    }
}

# Draws the artwork at 1:1 when it fits, and only ever shrinks it. Enlarging a
# screenshot cannot add detail; it can only soften the text.
function Add-Art($g, $img, [int]$x, [int]$y, [int]$boxW, [int]$boxH) {
    $iw = $img.Width
    $ih = $img.Height
    $scale = 1.0
    if ($iw -gt $boxW) { $scale = $boxW / $iw }
    if (($ih * $scale) -gt $boxH) { $scale = $boxH / $ih }

    if ($scale -lt 1.0) {
        $iw = [int]($iw * $scale)
        $ih = [int]($ih * $scale)
    }
    $ix = $x + [int](($boxW - $iw) / 2)
    $iy = $y + [int](($boxH - $ih) / 2)

    Add-Shadow $g $ix $iy $iw $ih

    # Always pass an explicit pixel rectangle. DrawImageUnscaled would draw at
    # the image's *physical* size, which honours whatever DPI happens to be
    # stamped in the file: the tray strip is tagged 72 dpi, so it came out at
    # 1200 x 400 instead of 900 x 300, upscaled and running off the canvas.
    # A rectangle in pixels ignores the tag. At 1:1 nearest-neighbour makes the
    # copy exact rather than merely close.
    $was = $g.InterpolationMode
    if ($scale -ge 1.0) { $g.InterpolationMode = 'NearestNeighbor' }
    $g.DrawImage($img, $ix, $iy, $iw, $ih)
    $g.InterpolationMode = $was

    @{ Scaled = ($scale -lt 1.0); W = $iw; H = $ih }
}

function Save-Shot($canvas, [string]$File, $info) {
    $canvas.Save("$PWD\$out\$File", [Drawing.Imaging.ImageFormat]::Png)
    if ($info.Scaled) { $note = "resampled to $($info.W) x $($info.H)" }
    else              { $note = "1:1 at $($info.W) x $($info.H)" }
    Write-Host ("  {0,-22} {1} x {2}   {3}" -f $File, $W, $H, $note) -ForegroundColor Green
}

# ------------------------------------------------ tall artwork, caption right

function New-Shot {
    param([string]$File, [string]$Source, [string]$Title, [string]$Line1, [string]$Line2)

    $pair = New-Canvas
    $canvas = $pair[0]
    $g = $pair[1]

    $bandW = [int]($W * 0.46)
    $bandBrush = New-Object Drawing.SolidBrush ($panel)
    $g.FillRectangle($bandBrush, 0, 0, $bandW, $H)

    $img = [Drawing.Image]::FromFile((Resolve-Path $Source))
    $info = Add-Art $g $img 60 40 ($bandW - 120) ($H - 80)
    $img.Dispose()

    $tx = $bandW + 70
    $tw = $W - $tx - 70

    $fTitle = New-Object Drawing.Font -ArgumentList 'Segoe UI Semibold', 30, ([Drawing.FontStyle]::Regular), ([Drawing.GraphicsUnit]::Pixel)
    $fBody  = New-Object Drawing.Font -ArgumentList 'Segoe UI', 19, ([Drawing.FontStyle]::Regular), ([Drawing.GraphicsUnit]::Pixel)
    $bTitle = New-Object Drawing.SolidBrush ([Drawing.Color]::White)
    $bBody  = New-Object Drawing.SolidBrush ($dim)
    $bRule  = New-Object Drawing.SolidBrush ($accent)

    $fmt = New-Object Drawing.StringFormat
    $fmt.Trimming = 'Word'

    $y = 250
    $g.FillRectangle($bRule, $tx, ($y - 26), 46, 3)
    $g.DrawString($Title, $fTitle, $bTitle, (New-Object Drawing.RectangleF($tx, $y, $tw, 90)), $fmt)
    $y += 62
    if ($Line1) { $g.DrawString($Line1, $fBody, $bBody, (New-Object Drawing.RectangleF($tx, $y, $tw, 90)), $fmt); $y += 58 }
    if ($Line2) { $g.DrawString($Line2, $fBody, $bBody, (New-Object Drawing.RectangleF($tx, $y, $tw, 90)), $fmt) }

    Save-Shot $canvas $File $info
    foreach ($d in $g, $canvas, $fTitle, $fBody, $bTitle, $bBody, $bRule, $bandBrush, $fmt) { $d.Dispose() }
}

# ----------------------------------------------- wide artwork, caption above

function New-WideShot {
    param([string]$File, [string]$Source, [string]$Title, [string]$Line1, [string]$Line2)

    $pair = New-Canvas
    $canvas = $pair[0]
    $g = $pair[1]

    $fTitle = New-Object Drawing.Font -ArgumentList 'Segoe UI Semibold', 38, ([Drawing.FontStyle]::Regular), ([Drawing.GraphicsUnit]::Pixel)
    $fBody  = New-Object Drawing.Font -ArgumentList 'Segoe UI', 20, ([Drawing.FontStyle]::Regular), ([Drawing.GraphicsUnit]::Pixel)
    $bTitle = New-Object Drawing.SolidBrush ([Drawing.Color]::White)
    $bBody  = New-Object Drawing.SolidBrush ($dim)
    $bRule  = New-Object Drawing.SolidBrush ($accent)

    $fmt = New-Object Drawing.StringFormat
    $fmt.Alignment = 'Center'
    $fmt.Trimming  = 'Word'

    $tw = 1040
    $tx = [int](($W - $tw) / 2)
    $rx = [int](($W - 46) / 2)

    $g.FillRectangle($bRule, $rx, 122, 46, 3)
    $g.DrawString($Title, $fTitle, $bTitle, (New-Object Drawing.RectangleF($tx, 152, $tw, 60)), $fmt)
    $y = 224
    if ($Line1) { $g.DrawString($Line1, $fBody, $bBody, (New-Object Drawing.RectangleF($tx, $y, $tw, 40)), $fmt); $y += 32 }
    if ($Line2) { $g.DrawString($Line2, $fBody, $bBody, (New-Object Drawing.RectangleF($tx, $y, $tw, 40)), $fmt) }

    $img = [Drawing.Image]::FromFile((Resolve-Path $Source))
    # the whole canvas width is available here, which is the point of this layout
    $info = Add-Art $g $img 60 340 ($W - 120) 340
    $img.Dispose()

    Save-Shot $canvas $File $info
    foreach ($d in $g, $canvas, $fTitle, $fBody, $bTitle, $bBody, $bRule, $fmt) { $d.Dispose() }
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

New-WideShot -File '03-tray-states.png' -Source 'docs\images\wakewhile-tray-states.png' `
    -Title 'An eye in the tray, open while it holds' `
    -Line1 'Green while the app is working, amber while it waits out the quiet, grey once the lock is released.' `
    -Line2 'Readable at a glance, and readable without colour.'

Write-Host ""
