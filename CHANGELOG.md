# Changelog

All notable changes to this project are documented in this file.

## [0.2.1] — 2026-12-18

### Changed

- `GUIDE.md`: added a note that a reboot is not always required — the scripts restart `TermService` automatically, and rebooting is only needed if RDP does not work after a step, if `termsrv.dll` was locked (rename-swap fallback), or if the service did not pick up the changes.

## [0.2.0] — 2026-12-18

### Changed

- Entire project translated to English: documentation (`README.md`, `GUIDE.md`, `CREDITS.md`, `CHANGELOG.md`, `deps\README.md`), menu, script comments and console output, helper batch files, `.gitignore` comments. No functional changes.

## [0.1.1] — 2026-12-18

### Fixed

- `patch-termsrv.ps1`: if `termsrv.dll` cannot be overwritten in place (the file is held by a process), the patch is applied by renaming the old `termsrv.dll` to `termsrv.dll.old`; the old file is deleted on reboot. Previously `TermsrvPatcher` gave up after 30 attempts while the script still printed `[OK]`.
- `patch-termsrv.ps1`: now verifies that the patch was actually applied and does not report success on failure.
- `install-wrapper.ps1`: verifies that `RDPWInst` actually succeeded and `rdpwrap.dll` appeared in `Program Files\RDP Wrapper`; no longer prints `[OK]` if `RDPWInst.exe` failed to run (for example, blocked by Defender).
- `uninstall.ps1`: restoring `termsrv.dll` uses the same lock workaround (moved into `Replace-SystemFile` in `common.ps1`); wrapper removal is also verified by checking the result.
- `GUIDE.md`: clarified that `install.bat` must be run as administrator (otherwise `Access is denied.`), what to do on `Waiting for DLL lock to release...`; added a section about Windows Defender blocking RDP Wrapper (`PUA:Win32/RDPWrap`) with exclusion commands.

## [0.1.0] — 2026-12-18

Initial release.

### Added

- Step-by-step guide `GUIDE.md`: `termsrv.dll` patch, RDP Wrapper installation, offset lookup via OffsetFinder, connection setup.
- Helper menu `RDP-for-BSS.bat` and PowerShell scripts in `scripts\`:
  - `status.ps1` — status of the service, port 3389, Wrapper, `rdpwrap.ini`, and the patch;
  - `fetch-deps.ps1` — downloads third-party components from official sources;
  - `patch-termsrv.ps1` — runs TermsrvPatcher;
  - `install-wrapper.ps1` — installs RDP Wrapper and applies `rdpwrap.ini`;
  - `fix-ini.ps1` — checks `termsrv.dll` version support and finds offsets automatically;
  - `enable-rdp.ps1` / `disable-rdp.ps1` — enable and disable RDP;
  - `restart-service.ps1`, `reboot.ps1`;
  - `uninstall.ps1` — rolls back changes and restores `termsrv.dll`.
- Quick batch files in `tools\`: `sysinfo.bat`, `reboot.bat`, `enable-service.bat`, `disable-service.bat`.
- Documentation: `README.md`, `CREDITS.md`, `deps\README.md`.
- MIT license for original code and documentation.

### Important

- Third-party components (RDP Wrapper, TermsrvPatcher, RDPWrapOffsetFinder, `rdpwrap.ini`) are not included in the repository and are downloaded by `fetch-deps.ps1` into the Git-ignored `deps\` folder.
