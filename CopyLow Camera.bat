@echo off
rem Lanzador de CopyLow Camera.
rem Funciona desde cualquier carpeta y en cualquier PC con Windows 10 o superior.
start "" powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0CopyLowCamera.ps1"
