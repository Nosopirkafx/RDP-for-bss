#Requires -Version 5.1
<#
.SYNOPSIS
    Интерактивное меню-помощник для настройки RDP (RDP for BSS).
#>
. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

function Invoke-MenuScript {
    param([string]$Name, [object[]]$Arguments = @())
    $path = Join-Path $PSScriptRoot $Name
    & $path @Arguments
    Write-Host ''
    Write-Host '  Нажми Enter, чтобы вернуться в меню...' -ForegroundColor DarkGray
    [void](Read-Host)
}

function Show-MenuBanner {
    $s = Get-RdpStatus
    Clear-Host
    Write-Host '==============================================================' -ForegroundColor DarkGray
    Write-Host '   RDP for BSS — помощник настройки RDP на обычной Windows' -ForegroundColor Cyan
    Write-Host '==============================================================' -ForegroundColor DarkGray
    Write-Host ('  Система: {0} {1}, сборка {2} ({3})' -f $s.Info.ProductName, $s.Info.DisplayVersion, $s.Info.OsBuild, $s.Info.Arch) -ForegroundColor Gray
    Write-Host ('  termsrv.dll: {0}' -f $s.Info.TermsrvVersion) -ForegroundColor Gray
    $svcColor = 'Yellow'
    if ($s.ServiceStatus -eq 'Running') { $svcColor = 'Green' }
    Write-Host ('  Служба RDP: {0}   |   Wrapper: {1}   |   Секция в ini: {2}' -f $s.ServiceStatus, $(if ($s.WrapperInstalled) { 'да' } else { 'нет' }), $(if ($s.IniSupportsBuild) { 'да' } else { 'нет' })) -ForegroundColor $svcColor
    Write-Host ''
    Write-Host '  [1]  Полный статус системы'
    Write-Host '  [2]  Скачать/обновить сторонние компоненты (deps)'
    Write-Host '  [3]  Пропатчить termsrv.dll (TermsrvPatcher)'
    Write-Host '  [4]  Установить RDP Wrapper + применить rdpwrap.ini'
    Write-Host '  [5]  Проверить сборку в ini / найти оффсеты (OffsetFinder)'
    Write-Host '  [6]  Включить RDP (реестр, NLA, брандмауэр, пользователь)'
    Write-Host '  [7]  Перезапустить службу RDP'
    Write-Host '  [8]  Выключить RDP'
    Write-Host '  [9]  Перезагрузить ПК'
    Write-Host '  [10] Откатить изменения (удалить RDP Wrapper, вернуть termsrv.dll)'
    Write-Host '  [0]  Выход'
    Write-Host ''
}

while ($true) {
    Show-MenuBanner
    $choice = Read-Host '  Выбери пункт'
    switch ($choice.Trim()) {
        '1'  { Invoke-MenuScript 'status.ps1' }
        '2'  { Invoke-MenuScript 'fetch-deps.ps1' }
        '3'  { Invoke-MenuScript 'patch-termsrv.ps1' }
        '4'  { Invoke-MenuScript 'install-wrapper.ps1' }
        '5'  { Invoke-MenuScript 'fix-ini.ps1' }
        '6'  { Invoke-MenuScript 'enable-rdp.ps1' }
        '7'  { Invoke-MenuScript 'restart-service.ps1' }
        '8'  { Invoke-MenuScript 'disable-rdp.ps1' }
        '9'  { Invoke-MenuScript 'reboot.ps1' }
        '10' { Invoke-MenuScript 'uninstall.ps1' }
        '0'  { break }
        default {
            Write-Host '  Неизвестный пункт. Нажми Enter...' -ForegroundColor Yellow
            [void](Read-Host)
        }
    }
    if ($choice.Trim() -eq '0') { break }
}
