@echo off
setlocal
title RDP for BSS - Reboot

echo ============================================
echo  Reboot the computer
echo ============================================
echo.
echo Unsaved data will be lost.
echo Close your programs before continuing.
echo.
set /p "ans=Reboot now? (y/n): "
if /i not "%ans%"=="y" (
    echo Cancelled.
    pause
    exit /b
)

shutdown /r /t 5 /c "Reboot (RDP for BSS)"
echo.
echo Reboot command sent. The PC will restart in 5 seconds.
timeout /t 3 /nobreak >nul
