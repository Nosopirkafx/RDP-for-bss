#Requires -Version 5.1
<#
.SYNOPSIS
    Скачивает сторонние компоненты из официальных источников в deps\.
.DESCRIPTION
    Репозиторий не распространяет чужие бинарники и rdpwrap.ini.
    Скрипт скачивает их с оригинальных GitHub-репозиториев авторов.
    Уже существующие файлы не перезаписываются без -Force.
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
    Write-Host ('  Скачивание: ' + $Uri) -ForegroundColor Gray
    Invoke-WebRequest -Uri $Uri -OutFile $OutFile -UseBasicParsing
}

Write-Header 'Загрузка сторонних компонентов (deps)'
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
            Write-Ok 'RDP Wrapper v1.6.2 установлен в deps\rdpwrap.'
        } catch {
            Write-Err ('Не удалось скачать RDP Wrapper: ' + $_.Exception.Message)
            $failed = $true
        }
    } else {
        Write-Ok 'RDP Wrapper уже есть в deps\rdpwrap (пропуск, -Force для перезагрузки).'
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
            Write-Ok 'RDPWrapOffsetFinder v1.0 установлен в deps\offsetfinder.'
        } catch {
            Write-Err ('Не удалось скачать RDPWrapOffsetFinder: ' + $_.Exception.Message)
            $failed = $true
        }
    } else {
        Write-Ok 'RDPWrapOffsetFinder уже есть в deps\offsetfinder (пропуск, -Force для перезагрузки).'
    }

    # --- TermsrvPatcher ---
    if ($Force -or -not (Test-Path -LiteralPath $script:PatcherPath)) {
        try {
            $dir = Split-Path -Parent $script:PatcherPath
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            Get-File -Uri $urls.Patcher -OutFile $script:PatcherPath
            Write-Ok 'TermsrvPatcher.ps1 скачан в deps\termsrv-patcher.'
        } catch {
            Write-Err ('Не удалось скачать TermsrvPatcher: ' + $_.Exception.Message)
            $failed = $true
        }
    } else {
        Write-Ok 'TermsrvPatcher уже есть в deps\termsrv-patcher (пропуск, -Force для перезагрузки).'
    }

    # --- rdpwrap.ini ---
    if ($Force -or -not (Test-Path -LiteralPath $script:RepoIniPath)) {
        if ($Force -and (Test-Path -LiteralPath $script:RepoIniPath)) {
            Write-Warn 'rdpwrap.ini будет перезаписан — твои добавленные секции пропадут (бэкап: rdpwrap.ini.bak).'
            Copy-Item -LiteralPath $script:RepoIniPath -Destination ($script:RepoIniPath + '.bak') -Force
        }
        try {
            $dir = Split-Path -Parent $script:RepoIniPath
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            Get-File -Uri $urls.Ini -OutFile $script:RepoIniPath
            Write-Ok 'rdpwrap.ini скачан в deps\ini.'
        } catch {
            Write-Err ('Не удалось скачать rdpwrap.ini: ' + $_.Exception.Message)
            $failed = $true
        }
    } else {
        Write-Ok 'rdpwrap.ini уже есть в deps\ini (пропуск, -Force для перезагрузки).'
    }
} finally {
    Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
if ($failed) {
    Write-Err 'Часть компонентов не скачалась. Проверь интернет-соединение и повтори запуск.'
    exit 1
}
Write-Ok 'Все зависимости на месте.'
