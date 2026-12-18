#Requires -Version 5.1
<#
.SYNOPSIS
    Enables RDP: registry, disables NLA, adds a firewall rule, adds the user to Remote Desktop Users.
.PARAMETER User
    Windows user name for RDP access. Defaults to the current user.
.PARAMETER KeepNla
    Do not disable Network Level Authentication.
#>
param(
    [string]$User = $env:USERNAME,
    [switch]$KeepNla
)

. (Join-Path $PSScriptRoot 'common.ps1')
Assert-Admin -ScriptPath $PSCommandPath -Arguments $args

Write-Header 'Enabling Remote Desktop'

$tsKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'

Set-ItemProperty -Path $tsKey -Name fDenyTSConnections -Value 0 -Type DWord
Write-Ok 'RDP enabled (fDenyTSConnections = 0).'

$nlaValue = 0
if ($KeepNla) { $nlaValue = 1 }
Set-ItemProperty -Path (Join-Path $tsKey 'WinStations\RDP-Tcp') -Name UserAuthentication -Value $nlaValue -Type DWord
if ($KeepNla) {
    Write-Info 'NLA left enabled.'
} else {
    Write-Ok 'NLA disabled (UserAuthentication = 0).'
}

# --- Firewall ---
$groupEnabled = $false
try {
    Enable-NetFirewallRule -Group '@FirewallAPI.dll,-28752' -ErrorAction Stop
    $rules = @(Get-NetFirewallRule -Group '@FirewallAPI.dll,-28752' -Enabled True -ErrorAction SilentlyContinue)
    if ($rules.Count -gt 0) { $groupEnabled = $true }
} catch { }

if ($groupEnabled) {
    Write-Ok 'Remote Desktop firewall rules enabled.'
} else {
    try {
        $ruleName = 'RDP for BSS (TCP 3389)'
        $existing = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
        if ($existing) {
            Enable-NetFirewallRule -DisplayName $ruleName -ErrorAction Stop
            Write-Ok ('Firewall rule already existed — enabled: ' + $ruleName)
        } else {
            New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP -LocalPort 3389 -Action Allow -Profile Any -ErrorAction Stop | Out-Null
            Write-Ok ('Created firewall rule: ' + $ruleName + ' (TCP 3389).')
        }
    } catch {
        Write-Warn ('Could not configure the firewall: ' + $_.Exception.Message)
        Write-Info 'Allow port 3389 manually or via the "Remote Desktop" rule.'
    }
}

# --- Add user to Remote Desktop Users ---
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
        Write-Ok ('User ' + $account + ' is already a member of Remote Desktop Users.')
    } else {
        Add-LocalGroupMember -Group $rdpGroup -Member $account -ErrorAction Stop
        Write-Ok ('User ' + $account + ' added to Remote Desktop Users.')
    }
} catch {
    Write-Warn ('Could not add the user to Remote Desktop Users: ' + $_.Exception.Message)
    Write-Info 'Add manually: Win+R -> lusrmgr.msc -> Groups -> Remote Desktop Users -> Add.'
}

# --- Service ---
try {
    $svc = Get-Service -Name TermService -ErrorAction Stop
    if ($svc.Status -ne 'Running') {
        Start-Service -Name TermService -ErrorAction Stop
        Write-Ok 'TermService started.'
    } else {
        Write-Ok 'TermService is already running.'
    }
} catch {
    Write-Warn ('Could not start TermService: ' + $_.Exception.Message)
}

Write-Host ''
Write-Warn 'The user must have a password — Windows will not allow RDP without one.'
Write-Info ('Connect: mstsc -> Computer: 127.0.0.2 -> User: .\' + $User)
