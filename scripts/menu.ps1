#Requires -Version 5.1
<#
.SYNOPSIS
    Interactive helper menu for setting up RDP (RDP for BSS).
#>
. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

function Invoke-MenuScript {
    param([string]$Name, [object[]]$Arguments = @())
    $path = Join-Path $PSScriptRoot $Name
    & $path @Arguments
    Write-Host ''
    Write-Host '  Press Enter to return to the menu...' -ForegroundColor DarkGray
    [void](Read-Host)
}

function Show-MenuBanner {
    $s = Get-RdpStatus
    Clear-Host
    Write-Host '==============================================================' -ForegroundColor DarkGray
    Write-Host '   RDP for BSS — RDP setup helper for regular Windows' -ForegroundColor Cyan
    Write-Host '==============================================================' -ForegroundColor DarkGray
    Write-Host ('  System: {0} {1}, build {2} ({3})' -f $s.Info.ProductName, $s.Info.DisplayVersion, $s.Info.OsBuild, $s.Info.Arch) -ForegroundColor Gray
    Write-Host ('  termsrv.dll: {0}' -f $s.Info.TermsrvVersion) -ForegroundColor Gray
    $svcColor = 'Yellow'
    if ($s.ServiceStatus -eq 'Running') { $svcColor = 'Green' }
    Write-Host ('  RDP service: {0}   |   Wrapper: {1}   |   Section in ini: {2}' -f $s.ServiceStatus, $(if ($s.WrapperInstalled) { 'yes' } else { 'no' }), $(if ($s.IniSupportsBuild) { 'yes' } else { 'no' })) -ForegroundColor $svcColor
    Write-Host ''
    Write-Host '  [1]  Full system status'
    Write-Host '  [2]  Download/update third-party components (deps)'
    Write-Host '  [3]  Patch termsrv.dll (TermsrvPatcher)'
    Write-Host '  [4]  Install RDP Wrapper + apply rdpwrap.ini'
    Write-Host '  [5]  Check build in ini / find offsets (OffsetFinder)'
    Write-Host '  [6]  Enable RDP (registry, NLA, firewall, user)'
    Write-Host '  [7]  Restart RDP service'
    Write-Host '  [8]  Disable RDP'
    Write-Host '  [9]  Reboot PC'
    Write-Host '  [10] Roll back changes (remove RDP Wrapper, restore termsrv.dll)'
    Write-Host '  [0]  Exit'
    Write-Host ''
}

while ($true) {
    Show-MenuBanner
    $choice = Read-Host '  Choose an option'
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
            Write-Host '  Unknown option. Press Enter...' -ForegroundColor Yellow
            [void](Read-Host)
        }
    }
    if ($choice.Trim() -eq '0') { break }
}
