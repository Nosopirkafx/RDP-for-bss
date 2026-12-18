#Requires -Version 5.1
<#
.SYNOPSIS
    Disables Remote Desktop and stops the TermService service.
#>
. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Disabling Remote Desktop'

$tsKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty -Path $tsKey -Name fDenyTSConnections -Value 1 -Type DWord
Write-Ok 'RDP disabled (fDenyTSConnections = 1).'

try {
    Stop-Service -Name TermService -Force -ErrorAction Stop
    Write-Ok 'TermService stopped.'
} catch {
    Write-Warn ('Could not stop TermService: ' + $_.Exception.Message)
}

Write-Host ''
Write-Info 'To restore everything — run scripts\enable-rdp.ps1.'
