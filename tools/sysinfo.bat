@echo off
chcp 65001 >nul
setlocal
title RDP for BSS - Информация о системе

echo ============================================
echo  Информация о системе
echo ============================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command "$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $is64 = [Environment]::Is64BitOperatingSystem; $arch = if ($is64) { '64-bit (x64)' } else { '32-bit (x86)' }; $folder = if ($is64) { '64bit' } else { '32bit' }; $svc = (Get-Service TermService -ErrorAction SilentlyContinue).Status; $wrap = Test-Path 'C:\Program Files\RDP Wrapper\rdpwrap.dll'; $ini = Test-Path 'C:\Program Files\RDP Wrapper\rdpwrap.ini'; $vi = (Get-Item ($env:SystemRoot + '\System32\termsrv.dll')).VersionInfo; $tr = '{0}.{1}.{2}.{3}' -f $vi.FileMajorPart, $vi.FileMinorPart, $vi.FileBuildPart, $vi.FilePrivatePart; Write-Host ('Windows:            ' + $cv.ProductName + ' ' + $cv.DisplayVersion); Write-Host ('Сборка Windows:     ' + $cv.CurrentBuild + '.' + $cv.UBR); Write-Host ('termsrv.dll:        ' + $tr + '  (ключ секции в rdpwrap.ini)'); Write-Host ('Разрядность:        ' + $arch); Write-Host ('Папка OffsetFinder: ' + $folder); Write-Host ('Служба RDP:         ' + $svc); Write-Host ('RDP Wrapper:        ' + $(if ($wrap) { 'установлен' } else { 'не установлен' })); Write-Host ('rdpwrap.ini:        ' + $(if ($ini) { 'найден' } else { 'не найден' }))"

echo.
echo Папка для OffsetFinder: %~dp0..\deps\offsetfinder\
echo.
pause
