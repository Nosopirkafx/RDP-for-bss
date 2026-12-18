@echo off
chcp 65001 >nul
setlocal
title RDP for BSS - Запуск службы RDP

fltmc >nul 2>&1
if errorlevel 1 (
    echo Требуются права администратора. Запрашиваю повышение прав...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================
echo  Запуск службы Remote Desktop Services
echo ============================================
echo.

sc query TermService | findstr /i "RUNNING" >nul
if not errorlevel 1 (
    echo Служба Remote Desktop Services уже запущена.
    echo.
    pause
    exit /b
)

sc config TermService start= demand >nul 2>&1
net start TermService
if errorlevel 1 (
    echo.
    echo [ОШИБКА] Не удалось запустить службу.
    echo Проверь её вручную: Win + R -^> services.msc -^> Remote Desktop Services.
) else (
    echo.
    echo [OK] Служба Remote Desktop Services запущена.
)
echo.
pause
