@echo off
setlocal
title RDP for BSS - Start RDP service

fltmc >nul 2>&1
if errorlevel 1 (
    echo Administrator rights are required. Requesting elevation...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================
echo  Starting Remote Desktop Services
echo ============================================
echo.

sc query TermService | findstr /i "RUNNING" >nul
if not errorlevel 1 (
    echo Remote Desktop Services is already running.
    echo.
    pause
    exit /b
)

sc config TermService start= demand >nul 2>&1
net start TermService
if errorlevel 1 (
    echo.
    echo [ERROR] Could not start the service.
    echo Check it manually: Win + R -^> services.msc -^> Remote Desktop Services.
) else (
    echo.
    echo [OK] Remote Desktop Services started.
)
echo.
pause
