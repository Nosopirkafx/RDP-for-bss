#Requires -Version 5.1
<#
.SYNOPSIS
    Выключает удалённый рабочий стол и останавливает службу TermService.
#>
. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Выключение удалённого рабочего стола'

$tsKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty -Path $tsKey -Name fDenyTSConnections -Value 1 -Type DWord
Write-Ok 'RDP выключен (fDenyTSConnections = 1).'

try {
    Stop-Service -Name TermService -Force -ErrorAction Stop
    Write-Ok 'Служба TermService остановлена.'
} catch {
    Write-Warn ('Не удалось остановить TermService: ' + $_.Exception.Message)
}

Write-Host ''
Write-Info 'Чтобы вернуть всё как было — запусти scripts\enable-rdp.ps1.'
