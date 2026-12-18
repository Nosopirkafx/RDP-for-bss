#Requires -Version 5.1
<#
.SYNOPSIS
    Перезагружает компьютер (с подтверждением, если не указан -Force).
#>
param([switch]$Force)

. (Join-Path $PSScriptRoot 'common.ps1')

Write-Header 'Перезагрузка компьютера'

if (-not $Force) {
    Write-Warn 'Несохранённые данные будут потеряны. Закрой программы перед продолжением.'
    $answer = Read-Host '  Перезагрузить сейчас? (y/n)'
    if ($answer -notmatch '^[yYдД]') {
        Write-Info 'Отменено.'
        exit 0
    }
}

& shutdown.exe /r /t 5 /c 'Перезагрузка (RDP for BSS)'
if ($LASTEXITCODE -ne 0) {
    Write-Err ('shutdown завершился с кодом ' + $LASTEXITCODE)
    exit 1
}
Write-Ok 'Команда перезагрузки отправлена. ПК перезагрузится через 5 секунд.'
