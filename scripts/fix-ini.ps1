#Requires -Version 5.1
<#
.SYNOPSIS
    Проверяет, есть ли твоя сборка Windows в rdpwrap.ini. Если нет — запускает OffsetFinder,
    добавляет найденные блоки в deps\ini\rdpwrap.ini и применяет ini.
#>
param([switch]$NoApply)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Проверка поддержки сборки (rdpwrap.ini)'

$info = Get-SystemInfo
$ini  = $script:RepoIniPath

if (-not (Test-Path -LiteralPath $ini)) {
    Write-Err ('Не найден rdpwrap.ini: ' + $ini)
    Write-Info 'Запусти: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1'
    exit 1
}

Write-Host ('  Сборка Windows:      {0}' -f $info.OsBuild)
Write-Host ('  Версия termsrv.dll:  {0} ({1})' -f $info.TermsrvVersion, $info.Arch)
Write-Info 'Секции в rdpwrap.ini именуются по версии termsrv.dll.'

if (Test-IniHasBuild -Path $ini -FullBuild $info.TermsrvVersion) {
    Write-Ok 'Секция для твоей сборки уже есть в deps\ini\rdpwrap.ini.'
} else {
    Write-Warn 'Секции для твоей сборки нет — запускаю OffsetFinder...'

    $exe = Join-Path $script:OffsetFinderDir ($info.OffsetFolder + '\RDPWrapOffsetFinder.exe')
    if (-not (Test-Path -LiteralPath $exe)) {
        Write-Err ('Не найден OffsetFinder: ' + $exe)
        Write-Info 'Запусти: powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1'
        exit 1
    }

    Write-Info 'Это может занять ~5–45 секунд. Первый запуск создаёт рядом папку sym.'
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
        Write-Err 'OffsetFinder не вернул блок для версии твоего termsrv.dll.'
        if ($stdout.Trim()) { Write-Host '--- stdout ---'; Write-Host $stdout }
        if ($stderr.Trim()) { Write-Host '--- stderr ---'; Write-Host $stderr }
        Write-Info 'Проверь интернет-соединение (нужны символы с сервера Microsoft) и повтори.'
        exit 1
    }

    Copy-Item -LiteralPath $ini -Destination ($ini + '.bak') -Force
    $oldText = [IO.File]::ReadAllText($ini)
    $newText = $oldText.TrimEnd() + "`r`n`r`n" + $block.Trim() + "`r`n"
    [IO.File]::WriteAllText($ini, $newText, (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok ('Блоки добавлены в ' + $ini)
    Write-Info 'Бэкап: rdpwrap.ini.bak'
}

if ($NoApply) {
    Write-Host ''
    Write-Info 'Копирование в Program Files пропущено (-NoApply).'
    exit 0
}

if (-not (Test-Path -LiteralPath $script:RdpWrapperDir)) {
    Write-Host ''
    Write-Warn 'Папка C:\Program Files\RDP Wrapper не найдена.'
    Write-Info 'Сначала установи RDP Wrapper: scripts\install-wrapper.ps1 (или RDP Wrapper\install.bat).'
    exit 0
}

Copy-Item -LiteralPath $ini -Destination $script:SystemIniPath -Force
Write-Ok 'rdpwrap.ini скопирован в C:\Program Files\RDP Wrapper.'

try {
    Restart-Service -Name TermService -Force -ErrorAction Stop
    Write-Ok 'Служба TermService перезапущена.'
} catch {
    Write-Warn ('Не удалось перезапустить TermService: ' + $_.Exception.Message)
}

Write-Host ''
Write-Info 'Перезагрузи ПК (tools\reboot.bat) и проверь статус: RDPConf.exe или scripts\status.ps1.'
