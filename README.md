# RDP for BSS

A set of scripts and a step-by-step guide to quickly set up **RDP on regular Windows (Home / Pro)** — so that Bee Swarm Simulator with a macro stays in an active session while you use the PC or connect to it from another device.

> This project is not affiliated with Microsoft, Roblox Corporation, the Bee Swarm Simulator developers, or the authors of the third-party components. Use it only on your own PC and at your own risk.

📖 **Step-by-step guide:** [GUIDE.md](GUIDE.md)

---

## Features

- **Helper menu** `RDP-for-BSS.bat` — pick an action with a number, no need to remember commands.
- **Status check** — RDP service, port 3389, RDP Wrapper, `rdpwrap.ini`, `termsrv.dll` patch.
- **Automatic dependency download** — RDP Wrapper, TermsrvPatcher, RDPWrapOffsetFinder and `rdpwrap.ini` are downloaded from the authors' official repositories.
- **Automatic offset lookup** — if your `termsrv.dll` version is missing from `rdpwrap.ini`, `fix-ini.ps1` runs OffsetFinder and appends the sections to the config.
- **Enabling RDP** — registry, NLA, firewall rule, adding the user to Remote Desktop Users.
- **Rollback** — removes the wrapper and restores the original `termsrv.dll` from the backup.

## How it works

On client editions of Windows, RDP is either disabled or does not allow a second session. This project uses a combination of:

1. **RDP Wrapper** — replaces `termsrv.dll` with a wrapper and enables the RDP host on a client system.
2. **`rdpwrap.ini` + OffsetFinder** — a config with offsets for your `termsrv.dll` version. Sections are named after the `termsrv.dll` version, not the Windows build — they can differ.
3. **TermsrvPatcher** — patches `termsrv.dll` to allow multiple simultaneous RDP sessions.

After setup, RDP listens on port `3389`, the game session stays active, and you can connect via `mstsc` (including to the same PC via `127.0.0.2`).

## Requirements

- Windows 10 or Windows 11 (Home / Pro), administrator rights.
- 64-bit system (OffsetFinder also has a separate folder for 32-bit).
- PowerShell 5.1 (built into Windows).
- Internet access for `fetch-deps.ps1` (and for symbols during offset lookup).
- Fast Startup disabled in power settings — recommended.
- Antivirus / Windows Defender may flag the patcher and the wrapper (`PUA:Win32/RDPWrap`) and block `RDPWInst.exe` with `Access is denied` — add the project folder to exclusions; see the commands in [GUIDE.md](GUIDE.md#if-defender-blocks-rdp-wrapper-puawin32rdpwrap).

## Quick start

1. Download the repository (Code → Download ZIP or `git clone`).
2. Run **`RDP-for-BSS.bat`** in the root — the menu opens and requests administrator rights automatically.
3. Follow the menu items in order:

   | Menu item | What it does |
   |---|---|
   | `[1]` | Full system status |
   | `[2]` | Download/update third-party components into `deps\` |
   | `[3]` | Patch `termsrv.dll` (TermsrvPatcher) |
   | `[4]` | Install RDP Wrapper + apply `rdpwrap.ini` |
   | `[5]` | Check the `termsrv.dll` version in the ini / find offsets |
   | `[6]` | Enable RDP (registry, NLA, firewall, user) |
   | `[7]` | Restart the RDP service |
   | `[8]` | Disable RDP |
   | `[9]` | Reboot the PC |
   | `[10]` | Roll back changes |

4. If something goes wrong or you prefer to do it manually — see [GUIDE.md](GUIDE.md).
5. Finally, create a Windows user **with a password**, enable Remote Desktop, and connect via `mstsc`.

> ⚠️ Stopping the `TermService` service (`disable-service.bat`, `disable-rdp.ps1`, `restart-service.ps1`) drops active RDP connections.

## Scripts

| File | Purpose |
|---|---|
| `RDP-for-BSS.bat` | Launcher for the `scripts\menu.ps1` menu |
| `scripts\common.ps1` | Shared functions and paths |
| `scripts\menu.ps1` | Interactive menu |
| `scripts\status.ps1` | System and RDP status (does not require admin) |
| `scripts\fetch-deps.ps1` | Downloads third-party components into `deps\` |
| `scripts\patch-termsrv.ps1` | Runs TermsrvPatcher with confirmation |
| `scripts\install-wrapper.ps1` | Installs RDP Wrapper and applies the ini |
| `scripts\fix-ini.ps1` | Checks the ini section and finds offsets automatically |
| `scripts\enable-rdp.ps1` | Enables RDP, NLA, firewall, user |
| `scripts\disable-rdp.ps1` | Disables RDP |
| `scripts\restart-service.ps1` | Restarts `TermService` |
| `scripts\reboot.ps1` | Reboots the PC with confirmation |
| `scripts\uninstall.ps1` | Rolls back changes |
| `tools\sysinfo.bat` | Windows version, `termsrv.dll` version, architecture, status |
| `tools\reboot.bat` | Reboots the PC |
| `tools\enable-service.bat` | Starts the RDP service |
| `tools\disable-service.bat` | Stops the RDP service |

## Repository structure

```
RDP_for_bss/
├── README.md
├── GUIDE.md
├── CHANGELOG.md
├── LICENSE
├── CREDITS.md
├── RDP-for-BSS.bat
├── .gitignore
├── .gitattributes
├── tools/
│   ├── sysinfo.bat
│   ├── reboot.bat
│   ├── enable-service.bat
│   └── disable-service.bat
├── scripts/
│   ├── common.ps1
│   ├── menu.ps1
│   ├── status.ps1
│   ├── fetch-deps.ps1
│   ├── patch-termsrv.ps1
│   ├── install-wrapper.ps1
│   ├── fix-ini.ps1
│   ├── enable-rdp.ps1
│   ├── disable-rdp.ps1
│   ├── restart-service.ps1
│   ├── reboot.ps1
│   └── uninstall.ps1
└── deps/               # not committed (see .gitignore)
    ├── README.md
    ├── rdpwrap/               # RDP Wrapper (downloaded by fetch-deps.ps1)
    ├── offsetfinder/          # RDPWrapOffsetFinder
    ├── termsrv-patcher/       # TermsrvPatcher.ps1
    └── ini/                   # rdpwrap.ini
```

## Third-party components and license

- Original code and documentation are licensed under [MIT](LICENSE).
- Third-party binaries and `rdpwrap.ini` are **not included in the repository**: `.gitignore` excludes everything in `deps/` except `README.md`. `fetch-deps.ps1` downloads them from the authors' official sources.
- Authors and licenses: [CREDITS.md](CREDITS.md).

## Rollback

- Menu → `[10] Roll back changes` (or `scripts\uninstall.ps1`).
- Manually: `deps\rdpwrap\uninstall.bat`, then copy `C:\Windows\System32\termsrv.dll.copy` over `termsrv.dll`.

## Disclaimer

Patching system files and installing the wrapper may conflict with Windows updates, antivirus software, and security policies. After major Windows updates, offsets and the patch may need to be updated again. The repository authors are not responsible for account bans, system damage, or violations of third-party service rules.
