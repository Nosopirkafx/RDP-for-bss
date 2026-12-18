#Requires -Version 5.1
<#
.SYNOPSIS
    Installs RDP Wrapper and copies rdpwrap.ini from deps\ini to Program Files\RDP Wrapper.
#>
param([switch]$SkipIni)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Installing RDP Wrapper'

$instExe = Join-Path $script:RdpWrapDir 'RDPWInst.exe'
if (-not (Test-Path -LiteralPath $instExe)) {
    Write-Err ('RDPWInst.exe not found: ' + $instExe)
    Write-Info 'Run: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1'
    exit 1
}

Write-Host '  Running RDPWInst.exe -i -o ...' -ForegroundColor Gray
$launchError = $null
try {
    & $instExe -i -o
    if ($LASTEXITCODE -ne 0) {
        $launchError = 'RDPWInst exited with code ' + $LASTEXITCODE
    }
} catch {
    # For example, "Program RDPWInst.exe failed to run: Access is denied" — the exe is blocked by antivirus.
    $launchError = $_.Exception.Message
}

# Checking for rdpwrap.dll is more reliable than relying on the exit code alone.
$wrapperInstalled = Test-Path -LiteralPath $script:SystemDllPath
if ($wrapperInstalled) {
    Write-Ok 'RDP Wrapper installed.'
} else {
    Write-Err 'RDP Wrapper is not installed.'
    if ($launchError) { Write-Info ('Reason: ' + $launchError) }
    Write-Info 'If you see Access is denied — antivirus/Defender is blocking RDPWInst.exe (PUA:Win32/RDPWrap).'
    Write-Info 'Add the project folder to exclusions — see "If Defender blocks RDP Wrapper" in GUIDE.md.'
}

if (-not $SkipIni) {
    if (Test-Path -LiteralPath $script:RepoIniPath) {
        if (Test-Path -LiteralPath $script:RdpWrapperDir) {
            Copy-Item -LiteralPath $script:RepoIniPath -Destination $script:SystemIniPath -Force
            Write-Ok 'rdpwrap.ini from deps\ini copied to Program Files\RDP Wrapper.'
        } else {
            Write-Warn 'Folder C:\Program Files\RDP Wrapper not found — ini not copied.'
        }
    } else {
        Write-Warn 'rdpwrap.ini not found in deps\ini — skipping.'
    }
}

try {
    Restart-Service -Name TermService -Force -ErrorAction Stop
    Write-Ok 'TermService restarted.'
} catch {
    Write-Warn ('Could not restart TermService: ' + $_.Exception.Message)
}

if (-not $wrapperInstalled) { exit 1 }

Write-Host ''
Write-Info 'Next: run RDPConf.exe from deps\rdpwrap or scripts\status.ps1.'
Write-Info 'If Listener state is red — run scripts\fix-ini.ps1.'
