#Requires -Version 5.1
<#
.SYNOPSIS
    Reboots the computer (with confirmation unless -Force is specified).
#>
param([switch]$Force)

. (Join-Path $PSScriptRoot 'common.ps1')

Write-Header 'Rebooting the computer'

if (-not $Force) {
    Write-Warn 'Unsaved data will be lost. Close your programs before continuing.'
    $answer = Read-Host '  Reboot now? (y/n)'
    if ($answer -notmatch '^[yY]') {
        Write-Info 'Cancelled.'
        exit 0
    }
}

& shutdown.exe /r /t 5 /c 'Reboot (RDP for BSS)'
if ($LASTEXITCODE -ne 0) {
    Write-Err ('shutdown exited with code ' + $LASTEXITCODE)
    exit 1
}
Write-Ok 'Reboot command sent. The PC will restart in 5 seconds.'
