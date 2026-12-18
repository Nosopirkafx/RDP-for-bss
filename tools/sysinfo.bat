@echo off
setlocal
title RDP for BSS - System Information

echo ============================================
echo  System Information
echo ============================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command "$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $is64 = [Environment]::Is64BitOperatingSystem; $arch = if ($is64) { '64-bit (x64)' } else { '32-bit (x86)' }; $folder = if ($is64) { '64bit' } else { '32bit' }; $svc = (Get-Service TermService -ErrorAction SilentlyContinue).Status; $wrap = Test-Path 'C:\Program Files\RDP Wrapper\rdpwrap.dll'; $ini = Test-Path 'C:\Program Files\RDP Wrapper\rdpwrap.ini'; $vi = (Get-Item ($env:SystemRoot + '\System32\termsrv.dll')).VersionInfo; $tr = '{0}.{1}.{2}.{3}' -f $vi.FileMajorPart, $vi.FileMinorPart, $vi.FileBuildPart, $vi.FilePrivatePart; Write-Host ('Windows:             ' + $cv.ProductName + ' ' + $cv.DisplayVersion); Write-Host ('Windows build:       ' + $cv.CurrentBuild + '.' + $cv.UBR); Write-Host ('termsrv.dll:         ' + $tr + '  (section key in rdpwrap.ini)'); Write-Host ('Architecture:        ' + $arch); Write-Host ('OffsetFinder folder: ' + $folder); Write-Host ('RDP service:         ' + $svc); Write-Host ('RDP Wrapper:         ' + $(if ($wrap) { 'installed' } else { 'not installed' })); Write-Host ('rdpwrap.ini:         ' + $(if ($ini) { 'found' } else { 'not found' }))"

echo.
echo OffsetFinder folder: %~dp0..\deps\offsetfinder\
echo.
pause
