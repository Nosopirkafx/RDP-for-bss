#Requires -Version 5.1
<#
.SYNOPSIS
    Runs TermsrvPatcher (patches termsrv.dll for multiple RDP sessions).
    If termsrv.dll is locked by a process and cannot be overwritten, applies the patch
    by renaming the old file (rename-swap).
#>
param([switch]$Force)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Patch termsrv.dll (TermsrvPatcher)'

if (-not (Test-Path -LiteralPath $script:PatcherPath)) {
    Write-Err ('TermsrvPatcher not found: ' + $script:PatcherPath)
    Write-Info 'Run: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1'
    exit 1
}

$termsrv     = Join-Path $env:SystemRoot 'System32\termsrv.dll'
$patchedFile = Join-Path $env:SystemRoot 'System32\termsrv.dll.patched'
$backupFile  = $script:TermsrvBackupPath

# Already patched? (termsrv.dll differs from the termsrv.dll.copy backup)
if ((Test-Path -LiteralPath $backupFile) -and (Test-Path -LiteralPath $termsrv) -and -not (Test-FilesEqual $termsrv $backupFile)) {
    Write-Ok 'termsrv.dll is already patched — no need to patch again.'
    Write-Info 'To re-apply the patch, first run [10] (rollback), then [3].'
    exit 0
}

if (-not $Force) {
    Write-Warn 'This script will modify the system file termsrv.dll.'
    Write-Info 'A backup will be created first: termsrv.dll.copy.'
    $answer = Read-Host '  Continue? (y/n)'
    if ($answer -notmatch '^[yY]') {
        Write-Info 'Cancelled.'
        exit 0
    }
}

# Remove the old termsrv.dll.patched (if left from previous runs) so that after running
# the patcher we can tell for sure whether it created a new file.
if (Test-Path -LiteralPath $patchedFile) {
    Remove-Item -LiteralPath $patchedFile -Force -ErrorAction SilentlyContinue
}

& $script:PatcherPath

$hasFreshPatch = Test-Path -LiteralPath $patchedFile
$isApplied = $false
if ($hasFreshPatch -and (Test-FilesEqual $termsrv $patchedFile)) {
    $isApplied = $true
} elseif ((Test-Path -LiteralPath $backupFile) -and -not (Test-FilesEqual $termsrv $backupFile)) {
    # The patch was already applied (TermsrvPatcher may have printed "The file is already patched").
    $isApplied = $true
}

if ($isApplied) {
    Remove-Item -LiteralPath $patchedFile -Force -ErrorAction SilentlyContinue
    Write-Host ''
    Write-Ok 'termsrv.dll patch applied.'
    Write-Info 'Reboot the PC: tools\reboot.bat (or [9] in the menu).'
    exit 0
}

if ($hasFreshPatch) {
    # The patcher created termsrv.dll.patched but could not overwrite termsrv.dll in place:
    # some process is holding the file. Apply the patch by renaming the old file.
    Write-Host ''
    Write-Warn 'termsrv.dll could not be overwritten in place (the file is held by a process).'
    Write-Info 'Applying the patch by renaming the old termsrv.dll...'

    $applied = $false
    try {
        Stop-Service -Name UmRdpService, SessionEnv -Force -ErrorAction SilentlyContinue
        Stop-Service -Name TermService -Force -ErrorAction SilentlyContinue
        $deadline = (Get-Date).AddSeconds(20)
        while ((Get-Service -Name TermService).Status -ne 'Stopped' -and (Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 500
        }
        if ((Get-Service -Name TermService).Status -ne 'Stopped') {
            throw 'TermService did not stop within 20 seconds'
        }

        $res = Replace-SystemFile -Source $patchedFile -Destination $termsrv -Retries 3 -RetryDelayMs 1000
        if (-not $res.Success) { throw $res.Error }

        Remove-Item -LiteralPath $patchedFile -Force -ErrorAction SilentlyContinue
        Write-Ok 'termsrv.dll patch applied.'
        if ($res.Swapped) {
            Write-Info ('The old termsrv.dll was locked and renamed to ' + (Split-Path -Leaf $res.OldPath) + ' — it will be deleted on reboot.')
        }
        if ($res.AclRestored -eq $false) {
            Write-Warn 'Could not restore the original ACL on termsrv.dll.'
        }
        $applied = $true
    } catch {
        Write-Err ('Could not apply the patch: ' + $_.Exception.Message)
        Write-Info 'Try rebooting the PC and running [3] again.'
    } finally {
        try { Start-Service -Name TermService -ErrorAction SilentlyContinue } catch { }
    }

    if (-not $applied) { exit 1 }
    Write-Host ''
    Write-Warn 'You must reboot the PC: tools\reboot.bat (or [9] in the menu).'
    exit 0
}

Write-Err 'TermsrvPatcher did not create a patched termsrv.dll.'
Write-Info 'Possible reasons: pattern not found for this termsrv.dll version, or the Windows version is not supported.'
Write-Info 'See the TermsrvPatcher output above for details.'
exit 1
