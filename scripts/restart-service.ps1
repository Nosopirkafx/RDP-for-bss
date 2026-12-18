#Requires -Version 5.1
<#
.SYNOPSIS
    Restarts the Remote Desktop Services (TermService) service and its dependent services.
#>
. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Restarting the RDP service'

try {
    Restart-Service -Name TermService -Force -ErrorAction Stop
    $svc = Get-Service -Name TermService
    Write-Ok ('TermService restarted. Status: ' + $svc.Status)
} catch {
    Write-Err ('Could not restart TermService: ' + $_.Exception.Message)
    exit 1
}
