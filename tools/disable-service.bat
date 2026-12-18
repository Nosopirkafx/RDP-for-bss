@echo off
setlocal
title RDP for BSS - Stop RDP service

fltmc >nul 2>&1
if errorlevel 1 (
    echo Administrator rights are required. Requesting elevation...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================
echo  Stopping Remote Desktop Services
echo ============================================
echo.

sc query TermService | findstr /i "STOPPED" >nul
if not errorlevel 1 (
    echo Remote Desktop Services is already stopped.
    echo.
    pause
    exit /b
)

powershell -NoProfile -Command "Stop-Service -Name TermService -Force -ErrorAction Stop"
if errorlevel 1 (
    echo.
    echo [ERROR] Could not stop the service.
    echo Check it manually: Win + R -^> services.msc -^> Remote Desktop Services.
) else (
    echo.
    echo [OK] Remote Desktop Services stopped.
)
echo.
pause
