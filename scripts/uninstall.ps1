#Requires -Version 5.1
<#
.SYNOPSIS
    Откат изменений: удаляет RDP Wrapper, возвращает оригинальный termsrv.dll из бэкапа,
    выключает RDP и возвращает настройки NLA/брандмауэра.
#>
param([switch]$Force)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Откат изменений (удаление RDP Wrapper)'

if (-not $Force) {
    Write-Warn 'Будут удалены: RDP Wrapper, изменения rdpwrap.ini и патч termsrv.dll (если был).'
    Write-Info 'RDP будет выключен.'
    $answer = Read-Host '  Продолжить? (y/n)'
    if ($answer -notmatch '^[yYдД]') {
        Write-Info 'Отменено.'
        exit 0
    }
}

# 1. RDP Wrapper
if (Test-Path -LiteralPath $script:RdpWrapperDir) {
    $instExe = Join-Path $script:RdpWrapDir 'RDPWInst.exe'
    if (Test-Path -LiteralPath $instExe) {
        Write-Host '  Запуск RDPWInst.exe -u ...' -ForegroundColor Gray
        $uninstallError = $null
        try {
            & $instExe -u
            if ($LASTEXITCODE -ne 0) { $uninstallError = 'RDPWInst завершился с кодом ' + $LASTEXITCODE }
        } catch {
            $uninstallError = $_.Exception.Message
        }
        if (Test-Path -LiteralPath $script:SystemDllPath) {
            Write-Warn 'RDP Wrapper всё ещё на месте.'
            if ($uninstallError) { Write-Info ('Причина: ' + $uninstallError) }
        } else {
            Write-Ok 'RDP Wrapper удалён.'
        }
    } else {
        Write-Warn 'RDPWInst.exe не найден — не могу запустить удаление обёртки.'
    }
} else {
    Write-Info 'RDP Wrapper уже удалён — пропускаю.'
}

# 2. Патч termsrv.dll
if (Test-Path -LiteralPath $script:TermsrvBackupPath) {
    $termsrv = Join-Path $env:SystemRoot 'System32\termsrv.dll'
    try {
        # Останавливаем зависимые службы и саму TermService, ждём полной остановки.
        Stop-Service -Name UmRdpService, SessionEnv -Force -ErrorAction SilentlyContinue
        Stop-Service -Name TermService -Force -ErrorAction SilentlyContinue
        $deadline = (Get-Date).AddSeconds(20)
        while ((Get-Service -Name TermService).Status -ne 'Stopped' -and (Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 500
        }
        if ((Get-Service -Name TermService).Status -ne 'Stopped') {
            throw 'служба TermService не остановилась за 20 секунд'
        }

        # Забираем владение/права и копируем бэкап; если файл залочен процессом —
        # переименовываем старый termsrv.dll и кладём на его место оригинал.
        $res = Replace-SystemFile -Source $script:TermsrvBackupPath -Destination $termsrv -Retries 3 -RetryDelayMs 1000
        if (-not $res.Success) { throw $res.Error }

        Remove-Item -LiteralPath (Join-Path $env:SystemRoot 'System32\termsrv.dll.patched') -Force -ErrorAction SilentlyContinue
        Write-Ok 'Оригинальный termsrv.dll восстановлен из termsrv.dll.copy (бэкап оставлен на месте).'
        if ($res.Swapped) {
            Write-Info ('Старый пропатченный termsrv.dll был залочен и переименован в ' + (Split-Path -Leaf $res.OldPath) + ' — удалится при перезагрузке.')
        }
        if ($res.AclRestored -eq $false) {
            Write-Warn 'Не удалось вернуть исходный ACL на termsrv.dll.'
        }
    } catch {
        Write-Warn ('Не удалось восстановить termsrv.dll: ' + $_.Exception.Message)
        Write-Info 'Можно повторить позже (пункт [10]) или вручную: остановить TermService и скопировать termsrv.dll.copy поверх termsrv.dll.'
    }
} else {
    Write-Info 'Бэкап termsrv.dll.copy не найден — патч не восстанавливаю.'
}

# 3. Выключаем RDP, возвращаем NLA и запускаем службу обратно
try {
    $tsKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
    Set-ItemProperty -Path $tsKey -Name fDenyTSConnections -Value 1 -Type DWord
    Set-ItemProperty -Path (Join-Path $tsKey 'WinStations\RDP-Tcp') -Name UserAuthentication -Value 1 -Type DWord
    Write-Ok 'RDP выключен, NLA возвращён в исходное состояние (включён).'
} catch {
    Write-Warn ('Не удалось вернуть настройки реестра: ' + $_.Exception.Message)
}

try {
    $rule = Get-NetFirewallRule -DisplayName 'RDP for BSS (TCP 3389)' -ErrorAction SilentlyContinue
    if ($rule) {
        Remove-NetFirewallRule -DisplayName 'RDP for BSS (TCP 3389)' -ErrorAction Stop
        Write-Ok 'Правило брандмауэра «RDP for BSS (TCP 3389)» удалено.'
    }
} catch {
    Write-Warn ('Не удалось удалить правило брандмауэра: ' + $_.Exception.Message)
}

try {
    Start-Service -Name TermService -ErrorAction Stop
    Write-Ok 'Служба TermService запущена.'
} catch {
    Write-Warn ('Не удалось запустить TermService: ' + $_.Exception.Message)
}

Write-Host ''
Write-Info 'Желательно перезагрузить ПК: tools\reboot.bat'
