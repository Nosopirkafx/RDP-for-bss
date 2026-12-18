#Requires -Version 5.1
<#
.SYNOPSIS
    Checks whether rdpwrap.ini has a section for your termsrv.dll. If not, runs OffsetFinder,
    appends the found blocks to deps\ini\rdpwrap.ini and applies the ini.
#>
param([switch]$NoApply)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Checking build support (rdpwrap.ini)'

$info = Get-SystemInfo
$ini  = $script:RepoIniPath

if (-not (Test-Path -LiteralPath $ini)) {
    Write-Err ('rdpwrap.ini not found: ' + $ini)
    Write-Info 'Run: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1'
    exit 1
}

Write-Host ('  Windows build:       {0}' -f $info.OsBuild)
Write-Host ('  termsrv.dll version: {0} ({1})' -f $info.TermsrvVersion, $info.Arch)
Write-Info 'Sections in rdpwrap.ini are named after the termsrv.dll version.'

if (Test-IniHasBuild -Path $ini -FullBuild $info.TermsrvVersion) {
    Write-Ok 'A section for your build already exists in deps\ini\rdpwrap.ini.'
} else {
    Write-Warn 'No section for your build — running OffsetFinder...'

    $exe = Join-Path $script:OffsetFinderDir ($info.OffsetFolder + '\RDPWrapOffsetFinder.exe')
    if (-not (Test-Path -LiteralPath $exe)) {
        Write-Err ('OffsetFinder not found: ' + $exe)
        Write-Info 'Run: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1'
        exit 1
    }

    Write-Info 'This may take ~5–45 seconds. The first run creates a sym folder next to the tool.'
    $outFile = [IO.Path]::GetTempFileName()
    $errFile = [IO.Path]::GetTempFileName()
    $exeDir  = Split-Path -Parent $exe
    try {
        Start-Process -FilePath $exe -WorkingDirectory $exeDir -NoNewWindow -Wait -RedirectStandardOutput $outFile -RedirectStandardError $errFile
        $stdout = [IO.File]::ReadAllText($outFile)
        $stderr = [IO.File]::ReadAllText($errFile)
    } finally {
        Remove-Item -LiteralPath $outFile, $errFile -Force -ErrorAction SilentlyContinue
    }

    foreach ($line in ($stdout -split "\r?\n")) {
        if ($line -match '^\s*ERROR\b') { Write-Warn ('OffsetFinder: ' + $line.Trim()) }
    }

    $block = Select-OffsetBlock -Text $stdout
    if (-not $block -or $block -notmatch ('\[' + [regex]::Escape($info.TermsrvVersion) + '\]')) {
        Write-Err 'OffsetFinder returned no block for your termsrv.dll version.'
        if ($stdout.Trim()) { Write-Host '--- stdout ---'; Write-Host $stdout }
        if ($stderr.Trim()) { Write-Host '--- stderr ---'; Write-Host $stderr }
        Write-Info 'Check your internet connection (symbols from Microsoft servers are required) and try again.'
        exit 1
    }

    Copy-Item -LiteralPath $ini -Destination ($ini + '.bak') -Force
    $oldText = [IO.File]::ReadAllText($ini)
    $newText = $oldText.TrimEnd() + "`r`n`r`n" + $block.Trim() + "`r`n"
    [IO.File]::WriteAllText($ini, $newText, (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok ('Blocks added to ' + $ini)
    Write-Info 'Backup: rdpwrap.ini.bak'
}

if ($NoApply) {
    Write-Host ''
    Write-Info 'Skipping copy to Program Files (-NoApply).'
    exit 0
}

if (-not (Test-Path -LiteralPath $script:RdpWrapperDir)) {
    Write-Host ''
    Write-Warn 'Folder C:\Program Files\RDP Wrapper not found.'
    Write-Info 'Install RDP Wrapper first: scripts\install-wrapper.ps1 (or RDP Wrapper\install.bat).'
    exit 0
}

Copy-Item -LiteralPath $ini -Destination $script:SystemIniPath -Force
Write-Ok 'rdpwrap.ini copied to C:\Program Files\RDP Wrapper.'

try {
    Restart-Service -Name TermService -Force -ErrorAction Stop
    Write-Ok 'TermService restarted.'
} catch {
    Write-Warn ('Could not restart TermService: ' + $_.Exception.Message)
}

Write-Host ''
Write-Info 'Reboot the PC (tools\reboot.bat) and check the status: RDPConf.exe or scripts\status.ps1.'
