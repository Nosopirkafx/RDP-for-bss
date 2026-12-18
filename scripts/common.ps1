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
            $termsrvPatched = -not (Test-FilesEqual $termsrvPath $script:TermsrvBackupPath)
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

function Test-FilesEqual {
    param(
        [Parameter(Mandatory)][string]$PathA,
        [Parameter(Mandatory)][string]$PathB
    )
    if (-not (Test-Path -LiteralPath $PathA) -or -not (Test-Path -LiteralPath $PathB)) { return $false }
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            $ha = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($PathA)))
            $hb = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($PathB)))
            return ($ha -eq $hb)
        } finally {
            $sha.Dispose()
        }
    } catch {
        return $false
    }
}

function Register-DeleteOnReboot {
    # Планирует удаление файла при следующей перезагрузке (MoveFileEx + MOVEFILE_DELAY_UNTIL_REBOOT).
    param([Parameter(Mandatory)][string]$Path)
    if (-not ('RdpForBss.NativeMethods' -as [type])) {
        Add-Type -Namespace 'RdpForBss' -Name 'NativeMethods' -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll", SetLastError = true, CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern bool MoveFileEx(string lpExistingFileName, string lpNewFileName, int dwFlags);
'@
    }
    return [RdpForBss.NativeMethods]::MoveFileEx($Path, $null, 0x4)
}

function Replace-SystemFile {
    <#
    .SYNOPSIS
        Заменяет системный файл (например, termsrv.dll) с обходом блокировки замапленного DLL.
    .DESCRIPTION
        1. Забирает владение и выдаёт текущему пользователю полный доступ (takeown + icacls).
        2. Пытается обычной перезаписи.
        3. Если файл залочен (не перезаписывается) — переименовывает старый файл в <имя>.old
           и кладёт на его место новый.
        4. Возвращает исходный ACL. Старый .old пытается удалить, иначе планирует удаление при перезагрузке.
    #>
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Destination,
        [int]$Retries = 3,
        [int]$RetryDelayMs = 1000
    )
    $result = [PSCustomObject]@{
        Success     = $false
        Swapped     = $false
        OldPath     = $null
        AclRestored = $true
        Error       = $null
    }

    $acl         = $null
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $destDir     = Split-Path -Parent $Destination
    $destName    = Split-Path -Leaf $Destination
    $oldPath     = $null
    $movedOld    = $false

    try {
        if (-not (Test-Path -LiteralPath $Source)) { throw ('не найден исходный файл: ' + $Source) }
        if (-not (Test-Path -LiteralPath $Destination)) { throw ('не найден заменяемый файл: ' + $Destination) }

        $acl = Get-Acl -LiteralPath $Destination

        & takeown.exe /F $Destination | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'takeown не смог забрать владение файлом' }
        & icacls.exe $Destination /grant "$($currentUser):F" | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'icacls не смог выдать права на файл' }

        # 1) Обычная перезапись (если файл не залочен).
        $copied = $false
        for ($i = 1; $i -le $Retries; $i++) {
            try {
                Copy-Item -LiteralPath $Source -Destination $Destination -Force -ErrorAction Stop
                $copied = $true
                break
            } catch {
                if ($i -lt $Retries) { Start-Sleep -Milliseconds $RetryDelayMs }
            }
        }

        # 2) Файл замаплен в процесс (например, svchost, который держит termsrv.dll даже после
        #    остановки TermService). Замапленный образ нельзя перезаписать, но можно переименовать.
        if (-not $copied) {
            $oldPath = Join-Path $destDir ($destName + '.old')
            $n = 1
            while (Test-Path -LiteralPath $oldPath) {
                $n++
                $oldPath = Join-Path $destDir ($destName + '.old' + $n)
            }
            Move-Item -LiteralPath $Destination -Destination $oldPath -Force -ErrorAction Stop
            $movedOld = $true
            try {
                Copy-Item -LiteralPath $Source -Destination $Destination -Force -ErrorAction Stop
                $copied = $true
                $result.Swapped = $true
            } catch {
                $copyError = $_.Exception.Message
                # Возвращаем старый файл на место.
                try {
                    if (Test-Path -LiteralPath $Destination) {
                        Remove-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue
                    }
                    Move-Item -LiteralPath $oldPath -Destination $Destination -Force -ErrorAction Stop
                    $movedOld = $false
                } catch { }
                throw ('не удалось заменить файл (переименование не помогло): ' + $copyError)
            }
        }

        $result.Success = $true
        $result.OldPath = $(if ($movedOld) { $oldPath } else { $null })
    } catch {
        $result.Success = $false
        $result.Error   = $_.Exception.Message
    } finally {
        if ($acl -and (Test-Path -LiteralPath $Destination)) {
            try {
                Set-Acl -LiteralPath $Destination -AclObject $acl -ErrorAction Stop
            } catch {
                $result.AclRestored = $false
            }
        }
    }

    if ($result.Success -and $movedOld -and $oldPath) {
        # Старый замапленный DLL нельзя удалить, пока процесс жив, — удалим при перезагрузке.
        try {
            Remove-Item -LiteralPath $oldPath -Force -ErrorAction Stop
        } catch {
            try { [void](Register-DeleteOnReboot -Path $oldPath) } catch { }
        }
    }

    return $result
}
