# ============================================================
#  CopyLow Camera
#  Ver y copiar archivos entre una memoria (SD/microSD/USB/CF...) y el PC.
#  Reconoce todo tipo de memorias extraibles y esquiva el error del
#  Explorador en tarjetas de videocamara (AVCHD) con indices danados.
#  Compatible con Windows 10 o superior (Windows PowerShell 5.1).
# ============================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# Evita el cuadro de error de .NET: captura excepciones de la interfaz.
[System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)
[System.Windows.Forms.Application]::add_ThreadException([System.Windows.Forms.ThreadExceptionEventHandler] {
    param($s, $e)
    [System.Windows.Forms.MessageBox]::Show("Ocurrio un problema:`r`n$($e.Exception.Message)", 'CopyLow Camera', 'OK', 'Warning') | Out-Null
})

# ---- estado ----
$script:sdPath = $null
$script:pcPath = [Environment]::GetFolderPath('Desktop')
$script:loadingCombo = $false

$imageExts = @('.jpg', '.jpeg', '.png', '.bmp', '.gif', '.tif', '.tiff', '.webp', '.heic')
$videoExts = @('.mts', '.m2ts', '.mp4', '.mov', '.avi', '.mkv', '.wmv', '.mpg', '.mpeg', '.3gp', '.m4v')

# ---- utilidades ----
function Format-Size($bytes) {
    if ($bytes -ge 1GB) { return ('{0:N2} GB' -f ($bytes / 1GB)) }
    if ($bytes -ge 1MB) { return ('{0:N1} MB' -f ($bytes / 1MB)) }
    if ($bytes -ge 1KB) { return ('{0:N0} KB' -f ($bytes / 1KB)) }
    return "$bytes B"
}
function Set-Status($msg) { $lblStatus.Text = "   $msg"; [System.Windows.Forms.Application]::DoEvents() }

function New-RoundedPath($rect, $radius) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $radius * 2
    $p.AddArc($rect.X, $rect.Y, $d, $d, 180, 90)
    $p.AddArc($rect.Right - $d, $rect.Y, $d, $d, 270, 90)
    $p.AddArc($rect.Right - $d, $rect.Bottom - $d, $d, $d, 0, 90)
    $p.AddArc($rect.X, $rect.Bottom - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}
function New-Canvas {
    $bmp = New-Object System.Drawing.Bitmap(96, 96)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    return @($bmp, $g)
}
function Get-FolderIcon {
    $c = New-Canvas; $bmp = $c[0]; $g = $c[1]
    $tab = New-Object System.Drawing.Rectangle(12, 24, 36, 16)
    $body = New-Object System.Drawing.Rectangle(10, 32, 76, 50)
    $g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(240, 180, 64))), (New-RoundedPath $tab 6))
    $g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 206, 92))), (New-RoundedPath $body 8))
    $g.Dispose(); return $bmp
}
function Get-VideoIcon {
    $c = New-Canvas; $bmp = $c[0]; $g = $c[1]
    $rect = New-Object System.Drawing.Rectangle(8, 16, 80, 64)
    $g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(45, 52, 64))), (New-RoundedPath $rect 10))
    $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(231, 76, 60))), 32, 32, 32, 32)
    $tri = @((New-Object System.Drawing.Point(43, 39)), (New-Object System.Drawing.Point(43, 57)), (New-Object System.Drawing.Point(60, 48)))
    $g.FillPolygon([System.Drawing.Brushes]::White, $tri)
    $g.Dispose(); return $bmp
}
function Get-ImageIcon {
    $c = New-Canvas; $bmp = $c[0]; $g = $c[1]
    $rect = New-Object System.Drawing.Rectangle(10, 18, 76, 60)
    $pr = New-RoundedPath $rect 8
    $g.FillPath([System.Drawing.Brushes]::White, $pr)
    $g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(200, 200, 205), 2)), $pr)
    $g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(120, 200, 230))), 14, 22, 68, 52)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 214, 102))), 58, 26, 16, 16)
    $mount = @((New-Object System.Drawing.Point(14, 74)), (New-Object System.Drawing.Point(38, 44)), (New-Object System.Drawing.Point(58, 74)))
    $g.FillPolygon((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(76, 175, 110))), $mount)
    $g.Dispose(); return $bmp
}
function Get-FileIcon {
    $c = New-Canvas; $bmp = $c[0]; $g = $c[1]
    $rect = New-Object System.Drawing.Rectangle(24, 12, 50, 72)
    $pr = New-RoundedPath $rect 6
    $g.FillPath([System.Drawing.Brushes]::White, $pr)
    $g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(190, 190, 196), 2)), $pr)
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(170, 180, 190), 2)
    for ($y = 28; $y -le 70; $y += 10) { $g.DrawLine($pen, 32, $y, 66, $y) }
    $g.Dispose(); return $bmp
}
function Get-UpIcon {
    $c = New-Canvas; $bmp = $c[0]; $g = $c[1]
    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(127, 140, 141))
    $tri = @((New-Object System.Drawing.Point(48, 26)), (New-Object System.Drawing.Point(24, 54)), (New-Object System.Drawing.Point(72, 54)))
    $g.FillPolygon($brush, $tri)
    $g.FillRectangle($brush, 40, 50, 16, 22)
    $g.Dispose(); return $bmp
}

# ---- lista de iconos UNICA (se crea una sola vez; nunca se liberan sus imagenes) ----
$script:imgList = New-Object System.Windows.Forms.ImageList
$script:imgList.ImageSize = New-Object System.Drawing.Size(96, 96)
$script:imgList.ColorDepth = [System.Windows.Forms.ColorDepth]::Depth32Bit
$script:imgList.Images.Add('up', (Get-UpIcon))
$script:imgList.Images.Add('folder', (Get-FolderIcon))
$script:imgList.Images.Add('video', (Get-VideoIcon))
$script:imgList.Images.Add('image', (Get-ImageIcon))
$script:imgList.Images.Add('file', (Get-FileIcon))

function Populate($lv, $path) {
    $lv.BeginUpdate()
    $lv.Items.Clear()
    if ($path -notmatch '^[A-Za-z]:\\?$') {
        $up = New-Object System.Windows.Forms.ListViewItem('.. (subir)')
        $up.ImageKey = 'up'
        $up.Tag = @{ Path = (Split-Path $path -Parent); IsDir = $true; Name = '..' }
        $lv.Items.Add($up) | Out-Null
    }
    try {
        foreach ($d in (Get-ChildItem -LiteralPath $path -Force -Directory -ErrorAction Stop | Sort-Object Name)) {
            $it = New-Object System.Windows.Forms.ListViewItem($d.Name)
            $it.ImageKey = 'folder'
            $it.Tag = @{ Path = $d.FullName; IsDir = $true; Name = $d.Name }
            $lv.Items.Add($it) | Out-Null
        }
    } catch { Set-Status "Aviso: una carpeta de '$path' no se pudo leer (puede estar danada)." }
    try {
        foreach ($f in (Get-ChildItem -LiteralPath $path -Force -File -ErrorAction Stop | Sort-Object Name)) {
            $ext = $f.Extension.ToLower()
            $key = 'file'
            if ($imageExts -contains $ext) { $key = 'image' }
            elseif ($videoExts -contains $ext) { $key = 'video' }
            $it = New-Object System.Windows.Forms.ListViewItem("$($f.Name)`r`n$(Format-Size $f.Length)")
            $it.ImageKey = $key
            $it.Tag = @{ Path = $f.FullName; IsDir = $false; Name = $f.Name }
            $lv.Items.Add($it) | Out-Null
        }
    } catch { Set-Status "Aviso: un archivo de '$path' no se pudo leer." }
    $lv.EndUpdate()
}

function Load-SD($path) { $script:sdPath = $path; $lblSD.Text = "  Memoria:   $path"; Populate $lvSD $path }
function Load-PC($path) { $script:pcPath = $path; $lblPC.Text = "  Mi PC:   $path"; Populate $lvPC $path }

# Detecta TODO tipo de memorias extraibles y asigna letra a las que no tengan.
function Get-MemoryDrives {
    $result = New-Object System.Collections.ArrayList
    $seen = @{}
    function Add-Drive([string]$raw) {
        $L = ($raw -replace '[:\\]', '').ToUpper()
        if ($L.Length -ne 1 -or $L -eq 'C') { return }
        if ($seen.ContainsKey($L)) { return }
        $root = "$($L):\"
        if (-not (Test-Path $root)) { return }
        $label = ''; $sizeStr = ''
        try {
            $di = New-Object System.IO.DriveInfo($L)
            if ($di.DriveType -eq [System.IO.DriveType]::CDRom) { return }
            if ($di.IsReady) {
                $label = $di.VolumeLabel
                if ($di.TotalSize -gt 0) { $sizeStr = '{0:N1} GB' -f ($di.TotalSize / 1GB) }
            }
        } catch { }
        if (-not $label) { $label = 'Memoria' }
        $seen[$L] = $true
        [void]$result.Add([pscustomobject]@{ Display = "$($L):    $label    $sizeStr".TrimEnd(); Root = $root; Letter = $L })
    }
    # 1) discos externos (lectores de tarjetas, USB, ranuras SD/MMC): asignar letra si falta
    try {
        $disks = Get-Disk -ErrorAction Stop | Where-Object {
            ($_.BusType -in @('USB', 'SD', 'MMC', 'SCSI', '1394')) -and -not $_.IsSystem -and -not $_.IsBoot
        }
        foreach ($d in $disks) {
            $parts = Get-Partition -DiskNumber $d.Number -ErrorAction SilentlyContinue | Where-Object { $_.Size -gt 10MB }
            foreach ($p in $parts) {
                $dl = "$($p.DriveLetter)".Trim()
                if (-not $dl) {
                    try {
                        $used = (Get-Volume -ErrorAction SilentlyContinue | Where-Object DriveLetter).DriveLetter
                        $free = ([char[]](71..90) | Where-Object { $used -notcontains $_ })[0]
                        Set-Partition -DiskNumber $d.Number -PartitionNumber $p.PartitionNumber -NewDriveLetter $free -ErrorAction Stop
                        $dl = "$free"
                    } catch { }
                }
                if ($dl) { Add-Drive $dl }
            }
        }
    } catch { }
    # 2) cualquier unidad extraible que ya tenga letra
    try {
        foreach ($di in [System.IO.DriveInfo]::GetDrives()) {
            if ($di.DriveType -eq [System.IO.DriveType]::Removable) { Add-Drive $di.Name }
        }
    } catch { }
    return $result
}

function Refresh-Drives {
    Set-Status 'Buscando memorias conectadas...'
    $drives = @(Get-MemoryDrives)
    $script:loadingCombo = $true
    $cmbDrives.Items.Clear()
    foreach ($d in $drives) { [void]$cmbDrives.Items.Add($d) }
    $script:loadingCombo = $false
    if ($cmbDrives.Items.Count -gt 0) {
        $idx = 0
        for ($i = 0; $i -lt $drives.Count; $i++) {
            if (Test-Path (Join-Path $drives[$i].Root 'PRIVATE\AVCHD')) { $idx = $i; break }
        }
        $cmbDrives.SelectedIndex = $idx
        Set-Status "Memorias detectadas: $($cmbDrives.Items.Count). Elige una en el menu de arriba."
    } else {
        $lvSD.Items.Clear()
        Set-Status 'No se detecto ninguna memoria. Conectala y pulsa "Actualizar". Si no tiene letra, abre como Administrador.'
    }
}

function Do-Copy($fromLv, $toPathRef, $refreshAction) {
    $toPath = & $toPathRef
    if (-not $toPath) { Set-Status 'No hay carpeta destino.'; return }
    $sel = @($fromLv.SelectedItems | Where-Object { $_.Tag.Name -ne '..' })
    if ($sel.Count -eq 0) { Set-Status 'Selecciona primero uno o varios elementos.'; return }
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    $ok = 0; $fail = 0
    foreach ($it in $sel) {
        $tag = $it.Tag; $src = $tag.Path
        Set-Status "Copiando: $($tag.Name) ..."
        try {
            if ($tag.IsDir) { $rc = @("$src", (Join-Path $toPath $tag.Name), '/E', '/R:3', '/W:2', '/NP', '/NJH', '/NJS', '/NFL', '/NDL') }
            else { $rc = @((Split-Path $src -Parent), "$toPath", (Split-Path $src -Leaf), '/R:3', '/W:2', '/NP', '/NJH', '/NJS', '/NFL', '/NDL') }
            & robocopy @rc | Out-Null
            if ($LASTEXITCODE -lt 8) { $ok++ } else { $fail++ }
        } catch { $fail++ }
    }
    $form.Cursor = [System.Windows.Forms.Cursors]::Default
    Set-Status "Listo.  Copiados: $ok    |    con error: $fail    ->    $toPath"
    & $refreshAction
}

function Style-Button($b, $bg) {
    $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0
    $b.BackColor = $bg; $b.ForeColor = [System.Drawing.Color]::White
    $b.Font = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
}

# ============================  UI  ============================
$form = New-Object System.Windows.Forms.Form
$form.Text = 'CopyLow Camera'
$form.Size = New-Object System.Drawing.Size(1010, 700)
$form.StartPosition = 'CenterScreen'
$form.MinimumSize = New-Object System.Drawing.Size(860, 540)
$form.BackColor = [System.Drawing.Color]::FromArgb(245, 246, 249)
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)
try {
    $icoPath = Join-Path $PSScriptRoot 'camara.ico'
    if (Test-Path $icoPath) { $form.Icon = New-Object System.Drawing.Icon($icoPath) }
} catch { }

# encabezado
$header = New-Object System.Windows.Forms.Panel
$header.Dock = 'Top'; $header.Height = 60; $header.BackColor = [System.Drawing.Color]::FromArgb(38, 50, 71)
$form.Controls.Add($header)
$title = New-Object System.Windows.Forms.Label
$title.Text = 'CopyLow Camera'; $title.ForeColor = [System.Drawing.Color]::White
$title.Font = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
$title.Location = New-Object System.Drawing.Point(16, 14); $title.AutoSize = $true
$header.Controls.Add($title)

$lblMem = New-Object System.Windows.Forms.Label
$lblMem.Text = 'Memoria:'; $lblMem.ForeColor = [System.Drawing.Color]::White; $lblMem.AutoSize = $true
$lblMem.Location = New-Object System.Drawing.Point(548, 20); $lblMem.Anchor = 'Top,Right'
$header.Controls.Add($lblMem)
$cmbDrives = New-Object System.Windows.Forms.ComboBox
$cmbDrives.DropDownStyle = 'DropDownList'; $cmbDrives.DisplayMember = 'Display'
$cmbDrives.Size = New-Object System.Drawing.Size(232, 28); $cmbDrives.Location = New-Object System.Drawing.Point(620, 16)
$cmbDrives.Anchor = 'Top,Right'; $cmbDrives.Font = New-Object System.Drawing.Font('Segoe UI', 9)
$cmbDrives.Add_SelectedIndexChanged({ if (-not $script:loadingCombo -and $cmbDrives.SelectedItem) { Load-SD $cmbDrives.SelectedItem.Root } })
$header.Controls.Add($cmbDrives)
$btnRefresh = New-Object System.Windows.Forms.Button
$btnRefresh.Text = 'Actualizar'; $btnRefresh.Size = New-Object System.Drawing.Size(110, 30); $btnRefresh.Location = New-Object System.Drawing.Point(864, 15)
$btnRefresh.Anchor = 'Top,Right'
Style-Button $btnRefresh ([System.Drawing.Color]::FromArgb(52, 152, 219))
$btnRefresh.Add_Click({ Refresh-Drives })
$header.Controls.Add($btnRefresh)

# etiquetas de ruta
$lblSD = New-Object System.Windows.Forms.Label
$lblSD.Location = New-Object System.Drawing.Point(14, 72); $lblSD.Size = New-Object System.Drawing.Size(380, 26)
$lblSD.BackColor = [System.Drawing.Color]::White; $lblSD.TextAlign = 'MiddleLeft'
$lblSD.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
$lblSD.Anchor = 'Top,Left,Right'
$form.Controls.Add($lblSD)
$btnUpSD = New-Object System.Windows.Forms.Button
$btnUpSD.Text = 'Subir'; $btnUpSD.Size = New-Object System.Drawing.Size(70, 26); $btnUpSD.Location = New-Object System.Drawing.Point(398, 72)
$btnUpSD.Anchor = 'Top,Right'
Style-Button $btnUpSD ([System.Drawing.Color]::FromArgb(127, 140, 141))
$btnUpSD.Add_Click({ if ($script:sdPath) { $p = Split-Path $script:sdPath -Parent; if ($p) { Load-SD $p } } })
$form.Controls.Add($btnUpSD)

$lblPC = New-Object System.Windows.Forms.Label
$lblPC.Location = New-Object System.Drawing.Point(560, 72); $lblPC.Size = New-Object System.Drawing.Size(360, 26)
$lblPC.BackColor = [System.Drawing.Color]::White; $lblPC.TextAlign = 'MiddleLeft'
$lblPC.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
$lblPC.Anchor = 'Top,Right'
$form.Controls.Add($lblPC)
$btnUpPC = New-Object System.Windows.Forms.Button
$btnUpPC.Text = 'Subir'; $btnUpPC.Size = New-Object System.Drawing.Size(70, 26); $btnUpPC.Location = New-Object System.Drawing.Point(922, 72)
$btnUpPC.Anchor = 'Top,Right'
Style-Button $btnUpPC ([System.Drawing.Color]::FromArgb(127, 140, 141))
$btnUpPC.Add_Click({ if ($script:pcPath) { $p = Split-Path $script:pcPath -Parent; if ($p) { Load-PC $p } } })
$form.Controls.Add($btnUpPC)

# listas (vista de iconos grandes), comparten la misma lista de iconos
function New-LV($x) {
    $lv = New-Object System.Windows.Forms.ListView
    $lv.Location = New-Object System.Drawing.Point($x, 104)
    $lv.Size = New-Object System.Drawing.Size(430, 488)
    $lv.View = 'LargeIcon'; $lv.MultiSelect = $true; $lv.HideSelection = $false
    $lv.BackColor = [System.Drawing.Color]::White; $lv.BorderStyle = 'FixedSingle'
    $lv.Font = New-Object System.Drawing.Font('Segoe UI', 8.5)
    $lv.LargeImageList = $script:imgList
    return $lv
}
$lvSD = New-LV 14
$lvPC = New-LV 560
$lvSD.Anchor = 'Top,Bottom,Left'
$lvPC.Anchor = 'Top,Bottom,Right'
$form.Controls.Add($lvSD); $form.Controls.Add($lvPC)

$lvSD.Add_DoubleClick({
    if ($lvSD.SelectedItems.Count -eq 0) { return }
    $tag = $lvSD.SelectedItems[0].Tag
    if ($tag.IsDir) { Load-SD $tag.Path }
    else { try { Start-Process $tag.Path } catch { Set-Status 'No se pudo abrir (zona danada). Copialo al PC y abrelo desde ahi.' } }
})
$lvPC.Add_DoubleClick({
    if ($lvPC.SelectedItems.Count -eq 0) { return }
    $tag = $lvPC.SelectedItems[0].Tag
    if ($tag.IsDir) { Load-PC $tag.Path }
    else { try { Start-Process $tag.Path } catch { Set-Status 'No se pudo abrir el archivo.' } }
})

# botones centrales
$btnToPC = New-Object System.Windows.Forms.Button
$btnToPC.Text = 'Copiar  ->'; $btnToPC.Size = New-Object System.Drawing.Size(96, 44); $btnToPC.Location = New-Object System.Drawing.Point(452, 240)
$btnToPC.Anchor = 'Top'
Style-Button $btnToPC ([System.Drawing.Color]::FromArgb(39, 174, 96))
$btnToPC.Add_Click({ Do-Copy $lvSD { $script:pcPath } { Load-PC $script:pcPath } })
$form.Controls.Add($btnToPC)
$btnToSD = New-Object System.Windows.Forms.Button
$btnToSD.Text = '<-  Copiar'; $btnToSD.Size = New-Object System.Drawing.Size(96, 44); $btnToSD.Location = New-Object System.Drawing.Point(452, 300)
$btnToSD.Anchor = 'Top'
Style-Button $btnToSD ([System.Drawing.Color]::FromArgb(41, 128, 185))
$btnToSD.Add_Click({ Do-Copy $lvPC { $script:sdPath } { Load-SD $script:sdPath } })
$form.Controls.Add($btnToSD)

$lblMidTop = New-Object System.Windows.Forms.Label
$lblMidTop.Text = 'Memoria a PC'; $lblMidTop.TextAlign = 'MiddleCenter'; $lblMidTop.ForeColor = [System.Drawing.Color]::FromArgb(39, 174, 96)
$lblMidTop.Font = New-Object System.Drawing.Font('Segoe UI', 7.5, [System.Drawing.FontStyle]::Bold)
$lblMidTop.Size = New-Object System.Drawing.Size(96, 16); $lblMidTop.Location = New-Object System.Drawing.Point(452, 222); $lblMidTop.Anchor = 'Top'
$form.Controls.Add($lblMidTop)
$lblMidBot = New-Object System.Windows.Forms.Label
$lblMidBot.Text = 'PC a Memoria'; $lblMidBot.TextAlign = 'MiddleCenter'; $lblMidBot.ForeColor = [System.Drawing.Color]::FromArgb(41, 128, 185)
$lblMidBot.Font = New-Object System.Drawing.Font('Segoe UI', 7.5, [System.Drawing.FontStyle]::Bold)
$lblMidBot.Size = New-Object System.Drawing.Size(96, 16); $lblMidBot.Location = New-Object System.Drawing.Point(452, 348); $lblMidBot.Anchor = 'Top'
$form.Controls.Add($lblMidBot)

# barra de estado
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Dock = 'Bottom'; $lblStatus.Height = 28; $lblStatus.TextAlign = 'MiddleLeft'
$lblStatus.BackColor = [System.Drawing.Color]::FromArgb(38, 50, 71); $lblStatus.ForeColor = [System.Drawing.Color]::White
$lblStatus.Text = '   Listo.'
$form.Controls.Add($lblStatus)

# arranque
Load-PC $script:pcPath
Refresh-Drives

[void]$form.ShowDialog()
