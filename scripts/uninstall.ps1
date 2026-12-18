#Requires -Version 5.1
<#
.SYNOPSIS
    Rolls back changes: removes RDP Wrapper, restores the original termsrv.dll from the backup,
    disables RDP and restores NLA/firewall settings.
#>
param([switch]$Force)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Rolling back changes (removing RDP Wrapper)'

if (-not $Force) {
    Write-Warn 'The following will be removed: RDP Wrapper, rdpwrap.ini changes and the termsrv.dll patch (if present).'
    Write-Info 'RDP will be disabled.'
    $answer = Read-Host '  Continue? (y/n)'
    if ($answer -notmatch '^[yY]') {
        Write-Info 'Cancelled.'
        exit 0
    }
}

# 1. RDP Wrapper
if (Test-Path -LiteralPath $script:RdpWrapperDir) {
    $instExe = Join-Path $script:RdpWrapDir 'RDPWInst.exe'
    if (Test-Path -LiteralPath $instExe) {
        Write-Host '  Running RDPWInst.exe -u ...' -ForegroundColor Gray
        $uninstallError = $null
        try {
            & $instExe -u
            if ($LASTEXITCODE -ne 0) { $uninstallError = 'RDPWInst exited with code ' + $LASTEXITCODE }
        } catch {
            $uninstallError = $_.Exception.Message
        }
        if (Test-Path -LiteralPath $script:SystemDllPath) {
            Write-Warn 'RDP Wrapper is still in place.'
            if ($uninstallError) { Write-Info ('Reason: ' + $uninstallError) }
        } else {
            Write-Ok 'RDP Wrapper removed.'
        }
    } else {
        Write-Warn 'RDPWInst.exe not found — cannot run wrapper uninstall.'
    }
} else {
    Write-Info 'RDP Wrapper is already removed — skipping.'
}

# 2. termsrv.dll patch
if (Test-Path -LiteralPath $script:TermsrvBackupPath) {
    $termsrv = Join-Path $env:SystemRoot 'System32\termsrv.dll'
    try {
        # Stop dependent services and TermService itself, wait until fully stopped.
        Stop-Service -Name UmRdpService, SessionEnv -Force -ErrorAction SilentlyContinue
        Stop-Service -Name TermService -Force -ErrorAction SilentlyContinue
        $deadline = (Get-Date).AddSeconds(20)
        while ((Get-Service -Name TermService).Status -ne 'Stopped' -and (Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 500
        }
        if ((Get-Service -Name TermService).Status -ne 'Stopped') {
            throw 'TermService did not stop within 20 seconds'
        }

        # Take ownership/grant access and copy the backup; if the file is locked by a process,
        # rename the old termsrv.dll and put the original in its place.
        $res = Replace-SystemFile -Source $script:TermsrvBackupPath -Destination $termsrv -Retries 3 -RetryDelayMs 1000
        if (-not $res.Success) { throw $res.Error }

        Remove-Item -LiteralPath (Join-Path $env:SystemRoot 'System32\termsrv.dll.patched') -Force -ErrorAction SilentlyContinue
        Write-Ok 'Original termsrv.dll restored from termsrv.dll.copy (the backup is kept in place).'
        if ($res.Swapped) {
            Write-Info ('The old patched termsrv.dll was locked and renamed to ' + (Split-Path -Leaf $res.OldPath) + ' — it will be deleted on reboot.')
        }
        if ($res.AclRestored -eq $false) {
            Write-Warn 'Could not restore the original ACL on termsrv.dll.'
        }
    } catch {
        Write-Warn ('Could not restore termsrv.dll: ' + $_.Exception.Message)
        Write-Info 'You can retry later (option [10]) or restore manually: stop TermService and copy termsrv.dll.copy over termsrv.dll.'
    }
} else {
    Write-Info 'Backup termsrv.dll.copy not found — not restoring the patch.'
}

# 3. Disable RDP, restore NLA and start the service again
try {
    $tsKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
    Set-ItemProperty -Path $tsKey -Name fDenyTSConnections -Value 1 -Type DWord
    Set-ItemProperty -Path (Join-Path $tsKey 'WinStations\RDP-Tcp') -Name UserAuthentication -Value 1 -Type DWord
    Write-Ok 'RDP disabled, NLA restored to its original state (enabled).'
} catch {
    Write-Warn ('Could not restore registry settings: ' + $_.Exception.Message)
}

try {
    $rule = Get-NetFirewallRule -DisplayName 'RDP for BSS (TCP 3389)' -ErrorAction SilentlyContinue
    if ($rule) {
        Remove-NetFirewallRule -DisplayName 'RDP for BSS (TCP 3389)' -ErrorAction Stop
        Write-Ok 'Firewall rule "RDP for BSS (TCP 3389)" removed.'
    }
} catch {
    Write-Warn ('Could not remove the firewall rule: ' + $_.Exception.Message)
}

try {
    Start-Service -Name TermService -ErrorAction Stop
    Write-Ok 'TermService started.'
} catch {
    Write-Warn ('Could not start TermService: ' + $_.Exception.Message)
}

Write-Host ''
Write-Info 'Recommended: reboot the PC: tools\reboot.bat'
