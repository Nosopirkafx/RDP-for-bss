#Requires -Version 5.1
<#
.SYNOPSIS
    Включает RDP: реестр, отключение NLA, правило брандмауэра, добавление пользователя в Remote Desktop Users.
.PARAMETER User
    Имя пользователя Windows для доступа по RDP. По умолчанию — текущий пользователь.
.PARAMETER KeepNla
    Не отключать Network Level Authentication.
#>
param(
    [string]$User = $env:USERNAME,
    [switch]$KeepNla
)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Включение удалённого рабочего стола'

$tsKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'

Set-ItemProperty -Path $tsKey -Name fDenyTSConnections -Value 0 -Type DWord
Write-Ok 'RDP включён (fDenyTSConnections = 0).'

$nlaValue = 0
if ($KeepNla) { $nlaValue = 1 }
Set-ItemProperty -Path (Join-Path $tsKey 'WinStations\RDP-Tcp') -Name UserAuthentication -Value $nlaValue -Type DWord
if ($KeepNla) {
    Write-Info 'NLA оставлен включённым.'
} else {
    Write-Ok 'NLA отключён (UserAuthentication = 0).'
}

# --- Брандмауэр ---
$groupEnabled = $false
try {
    Enable-NetFirewallRule -Group '@FirewallAPI.dll,-28752' -ErrorAction Stop
    $rules = @(Get-NetFirewallRule -Group '@FirewallAPI.dll,-28752' -Enabled True -ErrorAction SilentlyContinue)
    if ($rules.Count -gt 0) { $groupEnabled = $true }
} catch { }

if ($groupEnabled) {
    Write-Ok 'Правила брандмауэра «Удалённый рабочий стол» включены.'
} else {
    try {
        $ruleName = 'RDP for BSS (TCP 3389)'
        $existing = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
        if ($existing) {
            Enable-NetFirewallRule -DisplayName $ruleName -ErrorAction Stop
            Write-Ok ('Правило брандмауэра уже было — включено: ' + $ruleName)
        } else {
            New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP -LocalPort 3389 -Action Allow -Profile Any -ErrorAction Stop | Out-Null
            Write-Ok ('Создано правило брандмауэра: ' + $ruleName + ' (TCP 3389).')
        }
    } catch {
        Write-Warn ('Не удалось настроить брандмауэр: ' + $_.Exception.Message)
        Write-Info 'Разреши порт 3389 вручную или через правило «Удалённый рабочий стол».'
    }
}

# --- Пользователь в группе Remote Desktop Users ---
$account = $User
if ($account -notmatch '[\\@]') { $account = '{0}\{1}' -f $env:COMPUTERNAME, $User }

try {
    $rdpGroup = Get-LocalGroup -SID ([Security.Principal.SecurityIdentifier]'S-1-5-32-555') -ErrorAction Stop
    $alreadyMember = $false
    $members = @(Get-LocalGroupMember -Group $rdpGroup -ErrorAction SilentlyContinue)
    foreach ($m in $members) {
        $name = [string]$m.Name
        if ($name -ieq $account) { $alreadyMember = $true }
        elseif ($name -match ('\\' + [regex]::Escape($User) + '$') -and $name -match ('^' + [regex]::Escape($env:COMPUTERNAME) + '\\')) { $alreadyMember = $true }
    }
    if ($alreadyMember) {
        Write-Ok ('Пользователь ' + $account + ' уже в группе Remote Desktop Users.')
    } else {
        Add-LocalGroupMember -Group $rdpGroup -Member $account -ErrorAction Stop
        Write-Ok ('Пользователь ' + $account + ' добавлен в группу Remote Desktop Users.')
    }
} catch {
    Write-Warn ('Не удалось добавить пользователя в Remote Desktop Users: ' + $_.Exception.Message)
    Write-Info 'Добавь вручную: Win+R -> lusrmgr.msc -> Группы -> Remote Desktop Users -> Добавить.'
}

# --- Служба ---
try {
    $svc = Get-Service -Name TermService -ErrorAction Stop
    if ($svc.Status -ne 'Running') {
        Start-Service -Name TermService -ErrorAction Stop
        Write-Ok 'Служба TermService запущена.'
    } else {
        Write-Ok 'Служба TermService уже запущена.'
    }
} catch {
    Write-Warn ('Не удалось запустить TermService: ' + $_.Exception.Message)
}

Write-Host ''
Write-Warn 'У пользователя обязательно должен быть пароль — без пароля Windows не пустит по RDP.'
Write-Info ('Подключение: mstsc -> Компьютер: 127.0.0.2 -> Пользователь: .\' + $User)
