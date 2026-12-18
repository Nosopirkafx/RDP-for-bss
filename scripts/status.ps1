#Requires -Version 5.1
# Показывает состояние системы и RDP. Права администратора не требуются.
. (Join-Path $PSScriptRoot 'common.ps1')

$s = Get-RdpStatus

Write-Header 'RDP for BSS — статус системы'
Write-Host ('  Windows:        {0} {1}' -f $s.Info.ProductName, $s.Info.DisplayVersion)
Write-Host ('  Сборка Windows: {0}' -f $s.Info.OsBuild)
Write-Host ('  termsrv.dll:    {0}  (по этой версии ищется секция в rdpwrap.ini)' -f $s.Info.TermsrvVersion)
Write-Host ('  Разрядность:    {0}  (папка OffsetFinder: {1})' -f $s.Info.Arch, $s.Info.OffsetFolder)
Write-Host ''

function Show-Check {
    param([bool]$Ok, [string]$Label, [string]$Value, [string]$Fix = '')
    if ($Ok) {
        Write-Host ('  [OK]  {0,-30} {1}' -f $Label, $Value) -ForegroundColor Green
    } else {
        Write-Host ('  [!]   {0,-30} {1}' -f $Label, $Value) -ForegroundColor Yellow
        if ($Fix) { Write-Host ('        -> ' + $Fix) -ForegroundColor DarkGray }
    }
}

Show-Check ($s.ServiceStatus -eq 'Running') 'Служба RDP (TermService)' $s.ServiceStatus 'Запусти tools\enable-service.bat или scripts\restart-service.ps1'
Show-Check $s.RdpEnabled 'Удалённый рабочий стол включён' $(if ($s.RdpEnabled) { 'да' } else { 'нет' }) 'Запусти scripts\enable-rdp.ps1'
Show-Check (-not $s.NlaRequired) 'NLA отключён' $(if ($s.NlaRequired) { 'нет (включён)' } else { 'да' }) 'Запусти scripts\enable-rdp.ps1'
Show-Check $s.PortListening 'Порт 3389 слушается' $(if ($s.PortListening) { 'да' } else { 'нет' })
Show-Check $s.WrapperInstalled 'RDP Wrapper установлен' $(if ($s.WrapperInstalled) { 'да' } else { 'нет' }) 'Запусти scripts\install-wrapper.ps1'
Show-Check $s.SystemIniExists 'rdpwrap.ini в Program Files' $(if ($s.SystemIniExists) { 'есть' } else { 'нет' }) 'Запусти scripts\install-wrapper.ps1 или scripts\fix-ini.ps1'
Show-Check $s.IniSupportsBuild 'Секция termsrv.dll есть в ini' $(if ($s.IniSupportsBuild) { 'да' } else { 'нет' }) 'Запусти scripts\fix-ini.ps1 — оффсеты найдутся автоматически'
$patchValue = 'не применён'
if ($s.TermsrvPatched) { $patchValue = 'применён' }
elseif (-not $s.TermsrvBackupExists) { $patchValue = 'не применён (бэкапа нет)' }
Show-Check $s.TermsrvPatched 'Патч termsrv.dll' $patchValue 'Запусти scripts\patch-termsrv.ps1 (нужно для нескольких сессий)'

$missing = @(Get-MissingDeps)
Write-Host ''
if ($missing.Count -eq 0) {
    Write-Host '  [OK]  Зависимости в deps на месте.' -ForegroundColor Green
} else {
    Write-Host ('  [!]   Не хватает зависимостей: ' + ($missing -join ', ')) -ForegroundColor Yellow
    Write-Host '        -> Запусти: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1' -ForegroundColor DarkGray
}

Write-Host ''
if ($s.ServiceStatus -eq 'Running' -and $s.PortListening -and $s.WrapperInstalled -and $s.IniSupportsBuild) {
    Write-Host '  Итог: RDP-хост работает.' -ForegroundColor Green
    Write-Host '  Подключение: mstsc -> 127.0.0.2 -> .\ИМЯ_ПОЛЬЗОВАТЕЛЯ (у пользователя должен быть пароль).' -ForegroundColor Gray
} else {
    Write-Host '  Итог: RDP-хост ещё не готов — смотри подсказки выше или запусти RDP-for-BSS.bat.' -ForegroundColor Yellow
}
Write-Host ''
