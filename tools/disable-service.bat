@echo off
chcp 65001 >nul
setlocal
title RDP for BSS - Остановка службы RDP

fltmc >nul 2>&1
if errorlevel 1 (
    echo Требуются права администратора. Запрашиваю повышение прав...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================
echo  Остановка службы Remote Desktop Services
echo ============================================
echo.

sc query TermService | findstr /i "STOPPED" >nul
if not errorlevel 1 (
    echo Служба Remote Desktop Services уже остановлена.
    echo.
    pause
    exit /b
)

powershell -NoProfile -Command "Stop-Service -Name TermService -Force -ErrorAction Stop"
if errorlevel 1 (
    echo.
    echo [ОШИБКА] Не удалось остановить службу.
    echo Проверь её вручную: Win + R -^> services.msc -^> Remote Desktop Services.
) else (
    echo.
    echo [OK] Служба Remote Desktop Services остановлена.
)
echo.
pause
