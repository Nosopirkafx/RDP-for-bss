#Requires -Version 5.1
# Общие функции и пути для скриптов RDP for BSS.

try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }

$script:RepoRoot          = Split-Path -Parent $PSScriptRoot
$script:ThirdPartyDir     = Join-Path $script:RepoRoot 'deps'
$script:RdpWrapDir        = Join-Path $script:ThirdPartyDir 'rdpwrap'
$script:OffsetFinderDir   = Join-Path $script:ThirdPartyDir 'offsetfinder'
$script:RepoIniPath       = Join-Path $script:ThirdPartyDir 'ini\rdpwrap.ini'
$script:PatcherPath       = Join-Path $script:ThirdPartyDir 'termsrv-patcher\TermsrvPatcher.ps1'

$script:RdpWrapperDir     = Join-Path $env:ProgramFiles 'RDP Wrapper'
$script:SystemIniPath     = Join-Path $script:RdpWrapperDir 'rdpwrap.ini'
$script:SystemDllPath     = Join-Path $script:RdpWrapperDir 'rdpwrap.dll'
$script:TermsrvBackupPath = Join-Path $env:SystemRoot 'System32\termsrv.dll.copy'

function Test-Admin {
    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-SelfElevate {
    param(
        [Parameter(Mandatory)][string]$ScriptPath,
        [string[]]$Arguments = @()
    )
    $parts = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f $ScriptPath))
    foreach ($a in $Arguments) {
        if ($a -match '\s') { $parts += ('"{0}"' -f $a) } else { $parts += $a }
    }
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList ($parts -join ' ')
}

function Assert-Admin {
    param(
        [Parameter(Mandatory)][string]$ScriptPath,
        [string[]]$Arguments = @()
    )
    if (Test-Admin) { return }
    Write-Host 'Требуются права администратора. Запрашиваю повышение прав...' -ForegroundColor Yellow
    Invoke-SelfElevate -ScriptPath $ScriptPath -Arguments $Arguments
    exit
}

function Write-Header {
    param([string]$Text)
    Write-Host ''
    Write-Host ('=' * 62) -ForegroundColor DarkGray
    Write-Host ('  ' + $Text) -ForegroundColor Cyan
    Write-Host ('=' * 62) -ForegroundColor DarkGray
    Write-Host ''
}

function Write-Ok   { param([string]$Text) Write-Host ('  [OK]  ' + $Text) -ForegroundColor Green }
function Write-Warn { param([string]$Text) Write-Host ('  [!]   ' + $Text) -ForegroundColor Yellow }
function Write-Err  { param([string]$Text) Write-Host ('  [X]   ' + $Text) -ForegroundColor Red }
function Write-Info { param([string]$Text) Write-Host ('        ' + $Text) -ForegroundColor DarkGray }

function Get-SystemInfo {
    $cv    = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $is64  = [Environment]::Is64BitOperatingSystem
    $osBuild = '10.0.{0}.{1}' -f $cv.CurrentBuild, $cv.UBR

    # Секции в rdpwrap.ini именуются по версии termsrv.dll, а она может отличаться от версии Windows.
    $termsrvVersion = $osBuild
    $termsrvPath = Join-Path $env:SystemRoot 'System32\termsrv.dll'
    if (Test-Path -LiteralPath $termsrvPath) {
        $vi = (Get-Item -LiteralPath $termsrvPath).VersionInfo
        if ($vi.FileMajorPart -gt 0) {
            $termsrvVersion = '{0}.{1}.{2}.{3}' -f $vi.FileMajorPart, $vi.FileMinorPart, $vi.FileBuildPart, $vi.FilePrivatePart
        }
    }

    [PSCustomObject]@{
        ProductName    = [string]$cv.ProductName
        DisplayVersion = [string]$cv.DisplayVersion
        CurrentBuild   = [string]$cv.CurrentBuild
        UBR            = [string]$cv.UBR
        OsBuild        = $osBuild
        TermsrvVersion = $termsrvVersion
        FullBuild      = $termsrvVersion
        Is64Bit        = $is64
        Arch           = $(if ($is64) { 'x64' } else { 'x86' })
        OffsetFolder   = $(if ($is64) { '64bit' } else { '32bit' })
    }
}

function Test-IniHasBuild {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$FullBuild
    )
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $text = [IO.File]::ReadAllText($Path)
    return [regex]::IsMatch($text, '(?m)^\s*\[' + [regex]::Escape($FullBuild) + '\]\s*$')
}

function Test-RdpPortListening {
    try {
        $connections = Get-NetTCPConnection -LocalPort 3389 -State Listen -ErrorAction Stop
        return [bool]$connections
    } catch {
        $netstat = netstat -an -p tcp 2>$null
        return [bool]($netstat | Select-String -Pattern ':3389\s' -Quiet)
    }
}

function Get-RdpStatus {
    $info = Get-SystemInfo
    $tsKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
    $deny = 1
    $nla = 0
    try { $deny = [int](Get-ItemProperty -Path $tsKey -Name fDenyTSConnections -ErrorAction Stop).fDenyTSConnections } catch { $deny = 1 }
    try { $nla  = [int](Get-ItemProperty -Path (Join-Path $tsKey 'WinStations\RDP-Tcp') -Name UserAuthentication -ErrorAction Stop).UserAuthentication } catch { $nla = 0 }

    $service = Get-Service -Name TermService -ErrorAction SilentlyContinue
    $serviceStatus = 'Not found'
    if ($service) { $serviceStatus = [string]$service.Status }

    $iniExists = Test-Path -LiteralPath $script:SystemIniPath
    $iniForCheck = $script:SystemIniPath
    if (-not $iniExists -and (Test-Path -LiteralPath $script:RepoIniPath)) { $iniForCheck = $script:RepoIniPath }

    # Патч termsrv.dll определяем по отличию текущего файла от бэкапа.
    $termsrvPatched = $false
    $termsrvBackupExists = Test-Path -LiteralPath $script:TermsrvBackupPath
    if ($termsrvBackupExists) {
        $termsrvPath = Join-Path $env:SystemRoot 'System32\termsrv.dll'
        if (Test-Path -LiteralPath $termsrvPath) {
            try {
                $sha = [Security.Cryptography.SHA256]::Create()
                $h1 = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($termsrvPath)))
                $h2 = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($script:TermsrvBackupPath)))
                $termsrvPatched = ($h1 -ne $h2)
            } catch { $termsrvPatched = $false }
        }
    }

    [PSCustomObject]@{
        Info                = $info
        ServiceStatus       = $serviceStatus
        RdpEnabled          = ($deny -eq 0)
        NlaRequired         = ($nla -ne 0)
        PortListening       = (Test-RdpPortListening)
        WrapperInstalled    = (Test-Path -LiteralPath $script:SystemDllPath)
        SystemIniExists     = $iniExists
        IniSupportsBuild    = (Test-IniHasBuild -Path $iniForCheck -FullBuild $info.FullBuild)
        TermsrvBackupExists = $termsrvBackupExists
        TermsrvPatched      = $termsrvPatched
    }
}

function Get-MissingDeps {
    $missing = @()
    if (-not (Test-Path -LiteralPath (Join-Path $script:RdpWrapDir 'RDPWInst.exe'))) {
        $missing += 'RDP Wrapper (deps\rdpwrap)'
    }
    if (-not (Test-Path -LiteralPath $script:RepoIniPath)) {
        $missing += 'rdpwrap.ini (deps\ini)'
    }
    if (-not (Test-Path -LiteralPath $script:PatcherPath)) {
        $missing += 'TermsrvPatcher (deps\termsrv-patcher)'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $script:OffsetFinderDir '64bit\RDPWrapOffsetFinder.exe'))) {
        $missing += 'RDPWrapOffsetFinder (deps\offsetfinder)'
    }
    return $missing
}

function Select-OffsetBlock {
    # Вытаскивает INI-блоки (секции [..] и строки key=value) из вывода OffsetFinder,
    # отбрасывая посторонние строки вроде "ERROR: ...".
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $null }
    $lines = $Text -split "\r?\n"
    $start = -1
    $end   = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ($line -match '^\s*\[[^\]\r\n]+\]\s*$') {
            if ($start -lt 0) { $start = $i }
            $end = $i
        } elseif ($start -ge 0 -and $line -match '^\s*[^;\[\s][^=]*=\s*\S') {
            $end = $i
        }
    }
    if ($start -lt 0 -or $end -lt $start) { return $null }

    $kept = New-Object System.Collections.Generic.List[string]
    foreach ($line in $lines[$start..$end]) {
        if ($line -match '^\s*\[[^\]\r\n]+\]\s*$') {
            if ($kept.Count -gt 0) { $kept.Add('') }
            $kept.Add($line.Trim())
        } elseif ($line -match '^\s*[^;\[\s][^=]*=\s*\S') {
            $kept.Add($line.TrimEnd())
        }
    }
    if ($kept.Count -eq 0) { return $null }
    return ($kept -join "`r`n")
}
