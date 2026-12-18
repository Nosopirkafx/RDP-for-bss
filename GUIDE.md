# Guide: Setting up RDP on regular Windows

> **Tested on:** tiny11 Pro (Windows 11, Windows build `10.0.26300.10251`, `termsrv.dll` version `10.0.26100.10248`).
> Other Windows editions and versions are not guaranteed to work — there may be differences.

## Conventions

- `~` — the root project folder `RDP_for_bss`.
- **Helper batch files** — ready-made `.bat` files in the `tools` folder. Double-click to run; they request administrator rights automatically when needed.
- **Scripts** — PowerShell files in the `scripts` folder. The easiest way to run them is through the `RDP-for-BSS.bat` menu in the root.
- **RDP service** — the `Remote Desktop Services` service (system name `TermService`). You can stop or start it manually via `Win + R` → `services.msc`.
- **Third-party components** live in `deps\` (`rdpwrap`, `offsetfinder`, `termsrv-patcher`, `ini`). If the folders are empty, run `RDP-for-BSS.bat` → `[2]` or `powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1`.

> ⚠️ Stopping the RDP service drops active RDP connections. If you are connected to the PC over RDP, do not stop the service from that same session.

> 💡 **Important about versions:** sections in `rdpwrap.ini` are named after the `termsrv.dll` file version, not the Windows build. For example, Windows may be `10.0.26300.10251` while `termsrv.dll` is `10.0.26100.10248`, and the required section will be `[10.0.26100.10248]`. OffsetFinder outputs blocks specifically for the `termsrv.dll` version.

## Helpers

### Batch files (`tools`)

| Batch file | Purpose |
|---|---|
| `sysinfo.bat` | Shows the Windows version, `termsrv.dll` version, architecture, OffsetFinder folder, and RDP status |
| `reboot.bat` | Reboots the PC (with confirmation) |
| `enable-service.bat` | Starts the RDP service |
| `disable-service.bat` | Stops the RDP service |

### Scripts (`scripts`)

| Script | Menu item | Purpose |
|---|---|---|
| `status.ps1` | `[1]` | Full status: service, port 3389, Wrapper, ini, patch |
| `fetch-deps.ps1` | `[2]` | Download/update third-party components into `deps\` |
| `patch-termsrv.ps1` | `[3]` | Run TermsrvPatcher |
| `install-wrapper.ps1` | `[4]` | Install RDP Wrapper and apply `rdpwrap.ini` |
| `fix-ini.ps1` | `[5]` | Check the `termsrv.dll` version in the ini and find offsets |
| `enable-rdp.ps1` | `[6]` | Enable RDP, disable NLA, firewall, user |
| `restart-service.ps1` | `[7]` | Restart the RDP service |
| `disable-rdp.ps1` | `[8]` | Disable RDP |
| `reboot.ps1` | `[9]` | Reboot the PC |
| `uninstall.ps1` | `[10]` | Roll back changes |

---

# Chapter 1. Bypassing RDP limitations

## Step 1. Patch `termsrv.dll`

It is recommended to apply the patch right away so you do not have to come back to this step later. It allows multiple simultaneous RDP sessions.

> The patch was tested on tiny11 Pro (Windows 11). On other Windows versions you can skip it and go straight to step 3.

1. Open PowerShell **as administrator**.
2. Run the script from the patcher folder:

   ```powershell
   cd ~\RDP_for_bss\deps\termsrv-patcher
   .\TermsrvPatcher.ps1
   ```

   If PowerShell blocks scripts from running:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\TermsrvPatcher.ps1
   ```

   Or simply run `RDP-for-BSS.bat` → `[3]`.

The script creates a backup `termsrv.dll.copy`, stops the service, applies the patch, and starts the service again.

> If `TermsrvPatcher` prints `Waiting for DLL lock to release...` and then `Could not replace termsrv.dll after 30 attempts`, a process is holding the file. Run the menu → `[3]`: the script will apply the patch around the lock itself (it renames the old `termsrv.dll` and puts the patched one in its place).

## Step 2. Reboot

Reboot the PC using `tools\reboot.bat` (or menu → `[9]`).

> 💡 **A reboot is not always required.** The scripts restart the `TermService` service automatically after patching `termsrv.dll`, installing the Wrapper, and applying `rdpwrap.ini`. On some systems (tested on Windows 10 Pro, `termsrv.dll 10.0.26100.9549`) everything works right away without rebooting. Reboot only if RDP does not work after a step, if `termsrv.dll` was locked (the rename-swap fallback was used and a `termsrv.dll.old` file remains), or if the service did not pick up the changes.

## Step 3. Install RDP Wrapper

> If you are **not on Windows 11**, start with this step.

1. Run `RDP-for-BSS.bat` → `[4]` — the script will install the Wrapper and immediately apply `rdpwrap.ini` from `deps\ini`. Alternatively, open `~\RDP_for_bss\deps\rdpwrap` and run `install.bat` **as administrator** (right-click → "Run as administrator"), then wait for it to finish. Without administrator rights, `RDPWInst` prints `Access is denied.` and the Wrapper is not installed.
2. Run `deps\rdpwrap\RDPConf.exe` and check the statuses:
   - `Wrapper state: Installed` — green;
   - `Service state: Running` — green.
3. If `Service state` is not green, run `tools\enable-service.bat` and check again. If the service still does not start, RDP is most likely unavailable on this system.
4. Look at the `Listener state` line:
   - `Listening` in green — everything is fine, proceed to chapter 2;
   - red — this is fixable, proceed to the fork below.

## Fork: fast path or guaranteed path

### Option A. Fast path (may work right away)

1. Stop the RDP service: `tools\disable-service.bat`.
2. Delete the file `C:\Program Files\RDP Wrapper\rdpwrap.ini`.
3. Copy `~\RDP_for_bss\deps\ini\rdpwrap.ini` to `C:\Program Files\RDP Wrapper`.
4. Start the service: `tools\enable-service.bat`.
5. Reboot the PC: `tools\reboot.bat`.
6. Run `deps\rdpwrap\RDPConf.exe` and check the result:
   - everything is green, including `Fully supported` on the right — proceed to **chapter 2**;
   - nothing changed — proceed to Option B.

### Option B. Guaranteed path (finding offsets)

Use this option if you do not want to try the fast path or if it did not help.

1. Run `tools\sysinfo.bat` and check the system architecture and `termsrv.dll` version. Open the folder `~\RDP_for_bss\deps\offsetfinder\64bit` (or `32bit` for a 32-bit system).
2. Open a terminal in that folder and run:

   ```powershell
   .\RDPWrapOffsetFinder.exe
   ```

   On the first run, the tool creates a `sym` folder next to itself and looks up offsets. Wait 5–45 seconds — blocks for your `termsrv.dll` version will appear in the console.

3. Copy the output blocks. For example, for `termsrv.dll` version `10.0.26100.10248` they look like this:

   ```ini
   [10.0.26100.10248]
   SingleUserPatch.x64=1
   SingleUserOffset.x64=AC92B
   SingleUserCode.x64=mov_eax_1_nop_2
   DefPolicyPatch.x64=1
   DefPolicyOffset.x64=A9ACD
   DefPolicyCode.x64=CDefPolicy_Query_r9d_rdi_jmp
   LocalOnlyPatch.x64=1
   LocalOnlyOffset.x64=9FDB1
   LocalOnlyCode.x64=jmpshort
   SLInitHook.x64=1
   SLInitOffset.x64=C0AE8
   SLInitFunc.x64=New_CSLQuery_Initialize

   [10.0.26100.10248-SLInit]
   bServerSku.x64=135354
   bRemoteConnAllowed.x64=13536C
   bFUSEnabled.x64=13537C
   bAppServerAllowed.x64=135360
   bMultimonAllowed.x64=135370
   lMaxUserSessions.x64=135358
   ulMaxDebugSessions.x64=135378
   bInitialized.x64=135350
   ```

   In some cases OffsetFinder may print lines like `ERROR: DefPolicyPatch pattern not found` — do not paste those into the ini, only sections and `key=value` lines.

4. Paste your blocks **at the end of the file** `~\RDP_for_bss\deps\ini\rdpwrap.ini`.

   > Paste carefully: there must be a blank line between sections, `[version]` and `[version-SLInit]` sections must be separate, with no extra spaces or typos. If in doubt, ask an AI to check the result.

   > 💡 You can automate this: menu → `[5]` (`scripts\fix-ini.ps1`) runs OffsetFinder, appends the blocks to `deps\ini\rdpwrap.ini`, makes a backup, and applies the ini.

5. Stop the RDP service: `tools\disable-service.bat`.
6. Copy the updated `rdpwrap.ini` from `~\RDP_for_bss\deps\ini` to `C:\Program Files\RDP Wrapper`, replacing the old one. There is no need to delete the old file beforehand.
7. Start the service: `tools\enable-service.bat`.
8. Reboot the PC: `tools\reboot.bat`.
9. Run `deps\rdpwrap\RDPConf.exe` (or `scripts\status.ps1`) and check the statuses:
   - everything is green — proceed to chapter 2;
   - something is red — check that the blocks were pasted into `rdpwrap.ini` correctly.

---

# Chapter 2. Configuring and connecting via RDP

After chapter 1, the RDP host is already working — all that remains is to allow the connection.

## Step 4. Create a Windows user

Open `Win + I` → **Accounts** → **Other users** → **Add**. Create a separate user for the RDP session.

> **Important:** the user you will use to connect over RDP must have a **password**. Windows will not allow remote desktop connections without one.

## Step 5. Enable Remote Desktop

Open `Win + I` → **System** → **Remote Desktop**:

- turn on the **Remote Desktop** toggle;
- uncheck **"Require computers to use Network Level Authentication to connect (recommended)"**.

> You can also do this with a script: menu → `[6]` (`scripts\enable-rdp.ps1`) — it also disables NLA, enables the firewall, and adds the current user to the Remote Desktop Users group.

## Step 6. Allow the user to connect

On the same settings page, click **"Select users that can remotely access this PC"** and add the account you created.

## Step 7. Connect

Launch "Remote Desktop Connection" (`mstsc`) and enter:

- **Computer:** `127.0.0.2`
- **User:** `.\USERNAME`

> `127.0.0.2` is a loopback address, meaning a connection to this same PC. To connect from another device, use the PC's actual local IP address and allow port `3389` in the firewall.

Adjust the remaining connection settings as you like. Once connected, RDP is ready to use.

---

# Troubleshooting

## Defender blocks RDP Wrapper (`PUA:Win32/RDPWrap`)

Windows Defender identifies RDP Wrapper as a potentially unwanted application (`PUA:Win32/RDPWrap`) and may block `RDPWInst.exe` from running — in PowerShell this looks like `Program "RDPWInst.exe" failed to run: Access is denied`, and the protection log shows event `1116` with the name `PUA:Win32/RDPWrap`.

Add the project folder to exclusions in an **administrator PowerShell** (use your own path):

```powershell
Add-MpPreference -ExclusionPath "C:\RDP_for_bss"
Add-MpPreference -ExclusionProcess "RDPWInst.exe"
Add-MpPreference -ExclusionProcess "RDPWrapOffsetFinder.exe"
Add-MpPreference -ExclusionPath "C:\Program Files\RDP Wrapper"
```

To verify the exclusions were applied:

```powershell
Get-MpPreference | Select-Object -ExpandProperty ExclusionPath
```

If a third-party antivirus (Kaspersky, Dr.Web, ESET, Avast, etc.) also flags it, add the same paths to its exclusions. If `RDPWInst.exe` has already been deleted or quarantined, remove the `deps\rdpwrap` folder and run `RDP-for-BSS.bat` → `[2]`, then `[4]`.

## `install.bat` says `Access is denied.`

Most likely the batch file was run without administrator rights (the window title does not start with `Administrator:`). Run the installation via `RDP-for-BSS.bat` → `[4]` — the menu requests UAC elevation itself. Alternatively, right-click `deps\rdpwrap\install.bat` → "Run as administrator". If the window is definitely elevated and the error is the same, it is Defender — see the section above.
