#Requires -Version 5.1
<#
.SYNOPSIS
    Запускает TermsrvPatcher (патч termsrv.dll для нескольких RDP-сессий).
#>
param([switch]$Force)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Патч termsrv.dll (TermsrvPatcher)'

if (-not (Test-Path -LiteralPath $script:PatcherPath)) {
    Write-Err ('Не найден TermsrvPatcher: ' + $script:PatcherPath)
    Write-Info 'Запусти: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1'
    exit 1
}

if (-not $Force) {
    Write-Warn 'Скрипт изменит системный файл termsrv.dll.'
    Write-Info 'Перед изменением будет создан бэкап termsrv.dll.copy.'
    $answer = Read-Host '  Продолжить? (y/n)'
    if ($answer -notmatch '^[yYдД]') {
        Write-Info 'Отменено.'
        exit 0
    }
}

& $script:PatcherPath
Write-Host ''
Write-Ok 'TermsrvPatcher завершил работу (подробности — в выводе выше).'
Write-Info 'Если патч применился впервые — перезагрузи ПК: tools\reboot.bat.'
