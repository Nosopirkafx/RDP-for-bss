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
        & $instExe -u
        if ($LASTEXITCODE -ne 0) {
            Write-Warn ('RDPWInst -u завершился с кодом ' + $LASTEXITCODE + '.')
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
    $acl = $null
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

        # TermsrvPatcher после патча возвращает исходный ACL, поэтому у администратора
        # может не быть прав на запись в termsrv.dll. Забираем владение и даём себе полный доступ.
        $acl = Get-Acl -Path $termsrv
        $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        & takeown.exe /F $termsrv | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'takeown не смог забрать владение termsrv.dll' }
        & icacls.exe $termsrv /grant "$($currentUser):F" | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'icacls не смог выдать права на termsrv.dll' }

        $copied = $false
        for ($i = 1; $i -le 15; $i++) {
            try {
                Copy-Item -LiteralPath $script:TermsrvBackupPath -Destination $termsrv -Force -ErrorAction Stop
                $copied = $true
                break
            } catch {
                Start-Sleep -Milliseconds 1000
            }
        }
        if (-not $copied) { throw 'не удалось заменить termsrv.dll (файл занят или нет прав)' }

        Remove-Item -LiteralPath (Join-Path $env:SystemRoot 'System32\termsrv.dll.patched') -Force -ErrorAction SilentlyContinue
        Write-Ok 'Оригинальный termsrv.dll восстановлен из termsrv.dll.copy (бэкап оставлен на месте).'
    } catch {
        Write-Warn ('Не удалось восстановить termsrv.dll: ' + $_.Exception.Message)
        Write-Info 'Можно повторить позже или вручную: остановить TermService и скопировать termsrv.dll.copy поверх termsrv.dll.'
    } finally {
        if ($acl) {
            try { Set-Acl -Path $termsrv -AclObject $acl } catch { }
        }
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
