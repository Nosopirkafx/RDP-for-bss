@echo off
chcp 65001 >nul
setlocal
title RDP for BSS - Перезагрузка

echo ============================================
echo  Перезагрузка компьютера
echo ============================================
echo.
echo Несохранённые данные будут потеряны.
echo Закрой программы перед продолжением.
echo.
set /p "ans=Перезагрузить сейчас? (y/n): "
if /i not "%ans%"=="y" (
    echo Отменено.
    pause
    exit /b
)

shutdown /r /t 5 /c "Перезагрузка (RDP for BSS)"
echo.
echo Команда перезагрузки отправлена. ПК перезагрузится через 5 секунд.
timeout /t 3 /nobreak >nul
