# Third-party components

The **RDP for BSS** project does not distribute third-party binaries or configurations in its repository. All third-party components are downloaded by `scripts\fetch-deps.ps1` from the authors' official repositories into the `deps\` folder, which is excluded from Git via `.gitignore`.

All rights to third-party components belong to their authors. This project is not affiliated with them, nor with Microsoft, Roblox Corporation, or the Bee Swarm Simulator developers.

| Component | Author / organization | Source | License | How it is used |
|---|---|---|---|---|
| **RDP Wrapper Library** (v1.6.2) | stascorp | https://github.com/stascorp/rdpwrap | Apache License 2.0 | Wrapper that enables the RDP host on client Windows |
| **TermsrvPatcher** | fabianosrc | https://github.com/fabianosrc/TermsrvPatcher | MIT | Patches `termsrv.dll` to allow multiple simultaneous RDP sessions |
| **RDPWrapOffsetFinder** (v1.0) | llccd | https://github.com/llccd/RDPWrapOffsetFinder | MIT | Automatically finds offsets for a specific `termsrv.dll` build |
| **INI-RDPWRAP** (`rdpwrap.ini`) | affinityv (fork of infowayrs) | https://github.com/affinityv/INI-RDPWRAP | License not specified | Configuration with offsets for RDP Wrapper |

## Notes

- **RDP Wrapper** is distributed under Apache-2.0; the source code and license text are available in the original repository.
- **TermsrvPatcher** and **RDPWrapOffsetFinder** are distributed under MIT; the license texts are in their repositories.
- **rdpwrap.ini** from the `affinityv/INI-RDPWRAP` repository has no explicitly stated license, so it is **not included in the repository** and is downloaded by the user directly from the author's source. Keep this in mind if you plan to distribute a modified `rdpwrap.ini`.
- Local copies of these components are stored in `deps\` on your PC — they are only needed for the scripts to work locally and will not be committed to Git.

## Links

- RDP Wrapper: https://github.com/stascorp/rdpwrap
- TermsrvPatcher: https://github.com/fabianosrc/TermsrvPatcher
- RDPWrapOffsetFinder: https://github.com/llccd/RDPWrapOffsetFinder
- INI-RDPWRAP: https://github.com/affinityv/INI-RDPWRAP
