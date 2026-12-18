#Requires -Version 5.1
# Shows system and RDP status. Administrator rights are not required.
. (Join-Path $PSScriptRoot 'common.ps1')

$s = Get-RdpStatus

Write-Header 'RDP for BSS — system status'
Write-Host ('  Windows:        {0} {1}' -f $s.Info.ProductName, $s.Info.DisplayVersion)
Write-Host ('  Windows build:  {0}' -f $s.Info.OsBuild)
Write-Host ('  termsrv.dll:    {0}  (the rdpwrap.ini section is looked up by this version)' -f $s.Info.TermsrvVersion)
Write-Host ('  Architecture:   {0}  (OffsetFinder folder: {1})' -f $s.Info.Arch, $s.Info.OffsetFolder)
Write-Host ''

function Show-Check {
    param([bool]$Ok, [string]$Label, [string]$Value, [string]$Fix = '')
    if ($Ok) {
        Write-Host ('  [OK]  {0,-34} {1}' -f $Label, $Value) -ForegroundColor Green
    } else {
        Write-Host ('  [!]   {0,-34} {1}' -f $Label, $Value) -ForegroundColor Yellow
        if ($Fix) { Write-Host ('        -> ' + $Fix) -ForegroundColor DarkGray }
    }
}

Show-Check ($s.ServiceStatus -eq 'Running') 'RDP service (TermService)' $s.ServiceStatus 'Run tools\enable-service.bat or scripts\restart-service.ps1'
Show-Check $s.RdpEnabled 'Remote Desktop enabled' $(if ($s.RdpEnabled) { 'yes' } else { 'no' }) 'Run scripts\enable-rdp.ps1'
Show-Check (-not $s.NlaRequired) 'NLA disabled' $(if ($s.NlaRequired) { 'no (enabled)' } else { 'yes' }) 'Run scripts\enable-rdp.ps1'
Show-Check $s.PortListening 'Port 3389 listening' $(if ($s.PortListening) { 'yes' } else { 'no' })
Show-Check $s.WrapperInstalled 'RDP Wrapper installed' $(if ($s.WrapperInstalled) { 'yes' } else { 'no' }) 'Run scripts\install-wrapper.ps1'
Show-Check $s.SystemIniExists 'rdpwrap.ini in Program Files' $(if ($s.SystemIniExists) { 'yes' } else { 'no' }) 'Run scripts\install-wrapper.ps1 or scripts\fix-ini.ps1'
Show-Check $s.IniSupportsBuild 'termsrv.dll section in ini' $(if ($s.IniSupportsBuild) { 'yes' } else { 'no' }) 'Run scripts\fix-ini.ps1 — offsets will be found automatically'
$patchValue = 'not applied'
if ($s.TermsrvPatched) { $patchValue = 'applied' }
elseif (-not $s.TermsrvBackupExists) { $patchValue = 'not applied (no backup)' }
Show-Check $s.TermsrvPatched 'termsrv.dll patch' $patchValue 'Run scripts\patch-termsrv.ps1 (needed for multiple sessions)'

$missing = @(Get-MissingDeps)
Write-Host ''
if ($missing.Count -eq 0) {
    Write-Host '  [OK]  Dependencies in deps are present.' -ForegroundColor Green
} else {
    Write-Host ('  [!]   Missing dependencies: ' + ($missing -join ', ')) -ForegroundColor Yellow
    Write-Host '        -> Run: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1' -ForegroundColor DarkGray
}

Write-Host ''
if ($s.ServiceStatus -eq 'Running' -and $s.PortListening -and $s.WrapperInstalled -and $s.IniSupportsBuild) {
    Write-Host '  Result: RDP host is working.' -ForegroundColor Green
    Write-Host '  Connect: mstsc -> 127.0.0.2 -> .\USERNAME (the user must have a password).' -ForegroundColor Gray
} else {
    Write-Host '  Result: RDP host is not ready yet — see the hints above or run RDP-for-BSS.bat.' -ForegroundColor Yellow
}
Write-Host ''
