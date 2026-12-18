#Requires -Version 5.1
<#
.SYNOPSIS
    Запускает TermsrvPatcher (патч termsrv.dll для нескольких RDP-сессий).
    Если termsrv.dll залочен процессом и не перезаписывается — применяет патч
    через переименование старого файла (rename-swap).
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

$termsrv     = Join-Path $env:SystemRoot 'System32\termsrv.dll'
$patchedFile = Join-Path $env:SystemRoot 'System32\termsrv.dll.patched'
$backupFile  = $script:TermsrvBackupPath

# Уже пропатчен? (termsrv.dll отличается от бэкапа termsrv.dll.copy)
if ((Test-Path -LiteralPath $backupFile) -and (Test-Path -LiteralPath $termsrv) -and -not (Test-FilesEqual $termsrv $backupFile)) {
    Write-Ok 'termsrv.dll уже пропатчен — повторный патч не нужен.'
    Write-Info 'Если хочешь применить патч заново — сначала запусти [10] (откат), затем [3].'
    exit 0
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

# Убираем старый termsrv.dll.patched (если остался от прошлых запусков), чтобы
# после запуска патчера точно понять, создал ли он новый файл.
if (Test-Path -LiteralPath $patchedFile) {
    Remove-Item -LiteralPath $patchedFile -Force -ErrorAction SilentlyContinue
}

& $script:PatcherPath

$hasFreshPatch = Test-Path -LiteralPath $patchedFile
$isApplied = $false
if ($hasFreshPatch -and (Test-FilesEqual $termsrv $patchedFile)) {
    $isApplied = $true
} elseif ((Test-Path -LiteralPath $backupFile) -and -not (Test-FilesEqual $termsrv $backupFile)) {
    # Патч уже был применён (TermsrvPatcher мог написать «The file is already patched»).
    $isApplied = $true
}

if ($isApplied) {
    Remove-Item -LiteralPath $patchedFile -Force -ErrorAction SilentlyContinue
    Write-Host ''
    Write-Ok 'Патч termsrv.dll применён.'
    Write-Info 'Перезагрузи ПК: tools\reboot.bat (или [9] в меню).'
    exit 0
}

if ($hasFreshPatch) {
    # Патчер создал termsrv.dll.patched, но не смог переписать termsrv.dll на месте:
    # файл удерживает какой-то процесс. Применяем патч через переименование.
    Write-Host ''
    Write-Warn 'termsrv.dll не перезаписался на месте (файл удерживается процессом).'
    Write-Info 'Применяю патч через переименование старого termsrv.dll...'

    $applied = $false
    try {
        Stop-Service -Name UmRdpService, SessionEnv -Force -ErrorAction SilentlyContinue
        Stop-Service -Name TermService -Force -ErrorAction SilentlyContinue
        $deadline = (Get-Date).AddSeconds(20)
        while ((Get-Service -Name TermService).Status -ne 'Stopped' -and (Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 500
        }
        if ((Get-Service -Name TermService).Status -ne 'Stopped') {
            throw 'служба TermService не остановилась за 20 секунд'
        }

        $res = Replace-SystemFile -Source $patchedFile -Destination $termsrv -Retries 3 -RetryDelayMs 1000
        if (-not $res.Success) { throw $res.Error }

        Remove-Item -LiteralPath $patchedFile -Force -ErrorAction SilentlyContinue
        Write-Ok 'Патч termsrv.dll применён.'
        if ($res.Swapped) {
            Write-Info ('Старый termsrv.dll был залочен и переименован в ' + (Split-Path -Leaf $res.OldPath) + ' — удалится при перезагрузке.')
        }
        if ($res.AclRestored -eq $false) {
            Write-Warn 'Не удалось вернуть исходный ACL на termsrv.dll.'
        }
        $applied = $true
    } catch {
        Write-Err ('Не удалось применить патч: ' + $_.Exception.Message)
        Write-Info 'Попробуй перезагрузить ПК и запустить [3] ещё раз.'
    } finally {
        try { Start-Service -Name TermService -ErrorAction SilentlyContinue } catch { }
    }

    if (-not $applied) { exit 1 }
    Write-Host ''
    Write-Warn 'Обязательно перезагрузи ПК: tools\reboot.bat (или [9] в меню).'
    exit 0
}

Write-Err 'TermsrvPatcher не создал пропатченный termsrv.dll.'
Write-Info 'Возможные причины: паттерн не найден для этой версии termsrv.dll или версия Windows не поддерживается.'
Write-Info 'Подробности — в выводе TermsrvPatcher выше.'
exit 1
