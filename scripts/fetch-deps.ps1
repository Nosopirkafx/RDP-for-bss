#Requires -Version 5.1
<#
.SYNOPSIS
    Downloads third-party components from official sources into deps\.
.DESCRIPTION
    This repository does not distribute third-party binaries or rdpwrap.ini.
    The script downloads them from the authors' original GitHub repositories.
    Existing files are not overwritten unless -Force is specified.
#>
param([switch]$Force)

. (Join-Path $PSScriptRoot 'common.ps1')

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$urls = [ordered]@{
    RdpWrapZip = 'https://github.com/stascorp/rdpwrap/releases/download/v1.6.2/RDPWrap-v1.6.2.zip'
    OffsetZip  = 'https://github.com/llccd/RDPWrapOffsetFinder/releases/download/v1.0/RDPWrapOffsetFinder-1.0.zip'
    Patcher    = 'https://raw.githubusercontent.com/fabianosrc/TermsrvPatcher/main/TermsrvPatcher.ps1'
    Ini        = 'https://raw.githubusercontent.com/affinityv/INI-RDPWRAP/master/rdpwrap.ini'
}

function Get-File {
    param([string]$Uri, [string]$OutFile)
    Write-Host ('  Downloading: ' + $Uri) -ForegroundColor Gray
    Invoke-WebRequest -Uri $Uri -OutFile $OutFile -UseBasicParsing
}

Write-Header 'Downloading third-party components (deps)'
$failed = $false
$tmpDir = Join-Path $env:TEMP ('rdp-for-bss-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

try {
    # --- RDP Wrapper ---
    $instExe = Join-Path $script:RdpWrapDir 'RDPWInst.exe'
    if ($Force -or -not (Test-Path -LiteralPath $instExe)) {
        try {
            $zip = Join-Path $tmpDir 'rdpwrap.zip'
            Get-File -Uri $urls.RdpWrapZip -OutFile $zip
            if (Test-Path -LiteralPath $script:RdpWrapDir) { Remove-Item -LiteralPath $script:RdpWrapDir -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $script:RdpWrapDir | Out-Null
            Expand-Archive -LiteralPath $zip -DestinationPath $script:RdpWrapDir -Force
            Write-Ok 'RDP Wrapper v1.6.2 installed to deps\rdpwrap.'
        } catch {
            Write-Err ('Failed to download RDP Wrapper: ' + $_.Exception.Message)
            $failed = $true
        }
    } else {
        Write-Ok 'RDP Wrapper already exists in deps\rdpwrap (skipped, use -Force to re-download).'
    }

    # --- RDPWrapOffsetFinder ---
    $offsetExe = Join-Path $script:OffsetFinderDir '64bit\RDPWrapOffsetFinder.exe'
    if ($Force -or -not (Test-Path -LiteralPath $offsetExe)) {
        try {
            $zip = Join-Path $tmpDir 'offsetfinder.zip'
            Get-File -Uri $urls.OffsetZip -OutFile $zip
            if (Test-Path -LiteralPath $script:OffsetFinderDir) { Remove-Item -LiteralPath $script:OffsetFinderDir -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $script:OffsetFinderDir | Out-Null
            Expand-Archive -LiteralPath $zip -DestinationPath $script:OffsetFinderDir -Force
            Write-Ok 'RDPWrapOffsetFinder v1.0 installed to deps\offsetfinder.'
        } catch {
            Write-Err ('Failed to download RDPWrapOffsetFinder: ' + $_.Exception.Message)
            $failed = $true
        }
    } else {
        Write-Ok 'RDPWrapOffsetFinder already exists in deps\offsetfinder (skipped, use -Force to re-download).'
    }

    # --- TermsrvPatcher ---
    if ($Force -or -not (Test-Path -LiteralPath $script:PatcherPath)) {
        try {
            $dir = Split-Path -Parent $script:PatcherPath
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            Get-File -Uri $urls.Patcher -OutFile $script:PatcherPath
            Write-Ok 'TermsrvPatcher.ps1 downloaded to deps\termsrv-patcher.'
        } catch {
            Write-Err ('Failed to download TermsrvPatcher: ' + $_.Exception.Message)
            $failed = $true
        }
    } else {
        Write-Ok 'TermsrvPatcher already exists in deps\termsrv-patcher (skipped, use -Force to re-download).'
    }

    # --- rdpwrap.ini ---
    if ($Force -or -not (Test-Path -LiteralPath $script:RepoIniPath)) {
        if ($Force -and (Test-Path -LiteralPath $script:RepoIniPath)) {
            Write-Warn 'rdpwrap.ini will be overwritten — your added sections will be lost (backup: rdpwrap.ini.bak).'
            Copy-Item -LiteralPath $script:RepoIniPath -Destination ($script:RepoIniPath + '.bak') -Force
        }
        try {
            $dir = Split-Path -Parent $script:RepoIniPath
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            Get-File -Uri $urls.Ini -OutFile $script:RepoIniPath
            Write-Ok 'rdpwrap.ini downloaded to deps\ini.'
        } catch {
            Write-Err ('Failed to download rdpwrap.ini: ' + $_.Exception.Message)
            $failed = $true
        }
    } else {
        Write-Ok 'rdpwrap.ini already exists in deps\ini (skipped, use -Force to re-download).'
    }
} finally {
    Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
if ($failed) {
    Write-Err 'Some components failed to download. Check your internet connection and try again.'
    exit 1
}
Write-Ok 'All dependencies are in place.'
