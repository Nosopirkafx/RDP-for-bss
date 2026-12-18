# deps

Third-party components required by the scripts are stored here. The contents of this folder (except for this file) are **ignored by Git** — no binaries or third-party configs are stored in the repository.

## How to populate

Automatically (recommended):

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1
```

The script downloads the latest versions from the official repositories:

| Folder | Contents | Source |
|---|---|---|
| `rdpwrap\` | `RDPWInst.exe`, `RDPConf.exe`, `RDPCheck.exe`, `install.bat`, `update.bat`, `uninstall.bat` | https://github.com/stascorp/rdpwrap/releases/tag/v1.6.2 |
| `offsetfinder\` | `32bit\` and `64bit\` with `RDPWrapOffsetFinder.exe` and libraries | https://github.com/llccd/RDPWrapOffsetFinder/releases/tag/v1.0 |
| `termsrv-patcher\` | `TermsrvPatcher.ps1` | https://github.com/fabianosrc/TermsrvPatcher |
| `ini\` | `rdpwrap.ini` | https://github.com/affinityv/INI-RDPWRAP |

## Manually

If `fetch-deps.ps1` is unavailable, download the archives from the links above and extract them:

- `RDPWrap-v1.6.2.zip` → into `deps\rdpwrap\`
- `RDPWrapOffsetFinder-1.0.zip` → into `deps\offsetfinder\` (the `32bit` and `64bit` subfolders must be present)
- `TermsrvPatcher.ps1` → into `deps\termsrv-patcher\TermsrvPatcher.ps1`
- `rdpwrap.ini` → into `deps\ini\rdpwrap.ini`

## Custom offsets

If `scripts\fix-ini.ps1` added sections for your `termsrv.dll` version, they are saved in `deps\ini\rdpwrap.ini`. This file is also not committed — copy the needed sections manually or make a backup if required.

## Licenses

See [CREDITS.md](../CREDITS.md). All rights to the components belong to their authors.
