# ============================================================
#  Genera "camara.ico" (camara antigua) con varios tamanos.
#  Ejecutar una vez:  powershell -ExecutionPolicy Bypass -File build-icon.ps1
# ============================================================
Add-Type -AssemblyName System.Drawing

function New-RoundedPath($x, $y, $w, $h, $radius) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $radius * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

function Draw-Camera($size) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.ScaleTransform($size / 256.0, $size / 256.0)   # dibujamos en un lienzo de 256

    # cuerpo principal (metal oscuro) con plato superior plateado
    $bodyDark = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(58, 60, 66))
    $bodyMid  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(38, 40, 45))
    $silver   = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(150, 152, 158))
    $silverHi = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(185, 187, 193))

    # joroba del visor (pentaprisma)
    $hump = @(
        (New-Object System.Drawing.Point(104, 44)),
        (New-Object System.Drawing.Point(152, 44)),
        (New-Object System.Drawing.Point(166, 78)),
        (New-Object System.Drawing.Point(90, 78))
    )
    $g.FillPolygon($silver, $hump)

    # boton disparador
    $g.FillRectangle($silverHi, 196, 60, 22, 14)

    # cuerpo
    $g.FillPath($bodyDark, (New-RoundedPath 28 74 200 134 16))
    # plato superior plateado
    $g.FillPath($silver, (New-RoundedPath 28 74 200 30 16))
    # banda de "cuero" central
    $g.FillRectangle($bodyMid, 28, 120, 200, 64)

    # ventana del visor (arriba izquierda)
    $g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(120, 190, 210))), (New-RoundedPath 44 80 30 16 4))

    # lente: aros concentricos
    $cx = 128; $cy = 150
    $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(28, 28, 32))), ($cx - 60), ($cy - 60), 120, 120)
    $g.FillEllipse($silver, ($cx - 50), ($cy - 50), 100, 100)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(22, 22, 26))), ($cx - 40), ($cy - 40), 80, 80)
    # cristal con reflejo
    $glass = New-Object System.Drawing.Drawing2D.GraphicsPath
    $glass.AddEllipse(($cx - 30), ($cy - 30), 60, 60)
    $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush($glass)
    $pgb.CenterColor = [System.Drawing.Color]::FromArgb(90, 140, 190)
    $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(20, 40, 70))
    $g.FillPath($pgb, $glass)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(180, 255, 255, 255))), ($cx - 18), ($cy - 20), 18, 12)

    # luz roja de grabacion
    $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(220, 60, 50))), 196, 120, 14, 14)

    $g.Dispose()
    return $bmp
}

function Save-Ico($bitmaps, $path) {
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$bitmaps.Count)
    $pngs = @()
    foreach ($b in $bitmaps) {
        $pms = New-Object System.IO.MemoryStream
        $b.Save($pms, [System.Drawing.Imaging.ImageFormat]::Png)
        $pngs += , ($pms.ToArray())
        $pms.Dispose()
    }
    $offset = 6 + 16 * $bitmaps.Count
    for ($i = 0; $i -lt $bitmaps.Count; $i++) {
        $b = $bitmaps[$i]; $png = $pngs[$i]
        $bw.Write([byte]($(if ($b.Width -ge 256) { 0 } else { $b.Width })))
        $bw.Write([byte]($(if ($b.Height -ge 256) { 0 } else { $b.Height })))
        $bw.Write([byte]0); $bw.Write([byte]0)
        $bw.Write([UInt16]1); $bw.Write([UInt16]32)
        $bw.Write([UInt32]$png.Length); $bw.Write([UInt32]$offset)
        $offset += $png.Length
    }
    foreach ($png in $pngs) { $bw.Write($png) }
    $bw.Flush()
    [System.IO.File]::WriteAllBytes($path, $ms.ToArray())
    $bw.Dispose(); $ms.Dispose()
}

$sizes = @(16, 24, 32, 48, 64, 128, 256)
$bmps = $sizes | ForEach-Object { Draw-Camera $_ }
$out = Join-Path $PSScriptRoot 'camara.ico'
Save-Ico $bmps $out
$bmps | ForEach-Object { $_.Dispose() }
Write-Host "Icono creado: $out"
