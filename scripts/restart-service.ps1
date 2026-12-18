#Requires -Version 5.1
<#
.SYNOPSIS
    Перезапускает службу Remote Desktop Services (TermService) и зависимые от неё службы.
#>
. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Перезапуск службы RDP'

try {
    Restart-Service -Name TermService -Force -ErrorAction Stop
    $svc = Get-Service -Name TermService
    Write-Ok ('Служба TermService перезапущена. Статус: ' + $svc.Status)
} catch {
    Write-Err ('Не удалось перезапустить TermService: ' + $_.Exception.Message)
    exit 1
}
