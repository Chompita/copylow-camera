# Crea un acceso directo de CopyLow Camera en el Escritorio, con el icono de camara.
$dir = $PSScriptRoot
$desktop = [Environment]::GetFolderPath('Desktop')
$ws = New-Object -ComObject WScript.Shell
$lnk = $ws.CreateShortcut((Join-Path $desktop 'CopyLow Camera.lnk'))
$lnk.TargetPath = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"
$lnk.Arguments = "-STA -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dir\CopyLowCamera.ps1`""
$lnk.WorkingDirectory = $dir
$lnk.IconLocation = "$dir\camara.ico"
$lnk.Description = 'CopyLow Camera - ver y copiar archivos de memorias SD/USB'
$lnk.Save()
Write-Host ''
Write-Host '  Listo: se creo el acceso directo "CopyLow Camera" en tu Escritorio.' -ForegroundColor Green
Write-Host '  Abrelo con doble clic cuando quieras usar la aplicacion.'
Write-Host ''
