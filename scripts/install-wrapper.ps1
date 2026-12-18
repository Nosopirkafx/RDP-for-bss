#Requires -Version 5.1
<#
.SYNOPSIS
    Устанавливает RDP Wrapper и копирует rdpwrap.ini из deps\ini в Program Files\RDP Wrapper.
#>
param([switch]$SkipIni)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Установка RDP Wrapper'

$instExe = Join-Path $script:RdpWrapDir 'RDPWInst.exe'
if (-not (Test-Path -LiteralPath $instExe)) {
    Write-Err ('Не найден RDPWInst.exe: ' + $instExe)
    Write-Info 'Запусти: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1'
    exit 1
}

Write-Host '  Запуск RDPWInst.exe -i -o ...' -ForegroundColor Gray
$launchError = $null
try {
    & $instExe -i -o
    if ($LASTEXITCODE -ne 0) {
        $launchError = 'RDPWInst завершился с кодом ' + $LASTEXITCODE
    }
} catch {
    # Например, "Program RDPWInst.exe failed to run: Access is denied" — exe заблокирован антивирусом.
    $launchError = $_.Exception.Message
}

# Надёжнее проверять результат по файлу rdpwrap.dll, а не только по коду возврата.
$wrapperInstalled = Test-Path -LiteralPath $script:SystemDllPath
if ($wrapperInstalled) {
    Write-Ok 'RDP Wrapper установлен.'
} else {
    Write-Err 'RDP Wrapper не установлен.'
    if ($launchError) { Write-Info ('Причина: ' + $launchError) }
    Write-Info 'Если видишь Access is denied — RDPWInst.exe блокирует антивирус/Defender (PUA:Win32/RDPWrap).'
    Write-Info 'Добавь папку проекта в исключения — см. раздел «Если Defender блокирует RDP Wrapper» в GUIDE.md.'
}

if (-not $SkipIni) {
    if (Test-Path -LiteralPath $script:RepoIniPath) {
        if (Test-Path -LiteralPath $script:RdpWrapperDir) {
            Copy-Item -LiteralPath $script:RepoIniPath -Destination $script:SystemIniPath -Force
            Write-Ok 'rdpwrap.ini из deps\ini скопирован в Program Files\RDP Wrapper.'
        } else {
            Write-Warn 'Папка C:\Program Files\RDP Wrapper не найдена — ini не скопирован.'
        }
    } else {
        Write-Warn 'rdpwrap.ini не найден в deps\ini — пропускаю.'
    }
}

try {
    Restart-Service -Name TermService -Force -ErrorAction Stop
    Write-Ok 'Служба TermService перезапущена.'
} catch {
    Write-Warn ('Не удалось перезапустить TermService: ' + $_.Exception.Message)
}

if (-not $wrapperInstalled) { exit 1 }

Write-Host ''
Write-Info 'Дальше: запусти RDPConf.exe из deps\rdpwrap или scripts\status.ps1.'
Write-Info 'Если Listener state красный — запусти scripts\fix-ini.ps1.'
