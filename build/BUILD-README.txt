How the portable ZIP and the MSI were built
============================================

Deliverables (in the app root folder):
  Improve Memory 2.0 - Portable.zip      (+ .sha256.txt sidecar)
  Improve Memory 2.0 - Setup.msi         (+ .sha256.txt sidecar)

Build order (re-runnable, idempotent scripts):
  1. pwsh -ExecutionPolicy Bypass -File .\build\build-portable.ps1
       Stages the fixed payload into build\portable\Improve Memory 2.0\
       (app files + Modules\ + Pictures\, never _backup_original\),
       sanity-checks it (local URLwindow/URLhelp, exe hash), and writes
       the ZIP + SHA-256 sidecar.
  2. pwsh -ExecutionPolicy Bypass -File .\build\wix\build-msi.ps1
       Regenerates build\wix\Files.wxs from the same staging tree
       (152 files; PORTABLE-README.txt is ZIP-only), then candle + light
       produce the MSI + SHA-256 sidecar.

MSI toolchain: WiX Toolset 3.14.1 binaries
(wix314-binaries.zip from https://github.com/wixtoolset/wix3/releases -
candle.exe / light.exe / WixUIExtension). build-msi.ps1 defaults to
looking for them in
  C:\Users\noby\AppData\Local\Temp\opencode\wix314\toolkit
Pass -WixDir <folder> if your toolkit lives elsewhere.

MSI design decisions (Product.wxs):
  * InstallScope="perUser": installs under
    %LOCALAPPDATA%\Programs\Improve Memory 2.0 for the current user.
    No administrator rights needed, and the folder stays writable --
    the app saves Options.ini / Stats / StatsList next to MMaster.exe,
    which a Program Files install would break. Shortcuts (Desktop +
    Start Menu, WorkingDirectory = install folder) use the MMaster.exe
    icon. Uninstall removes files, shortcuts, ARP entry and the
    browser-emulation registry values; a non-empty install folder with
    user-added files is left in place rather than deleted wholesale.
  * Registry component sets FEATURE_BROWSER_EMULATION=11001 for
    MMaster.exe and hh.exe in both HKCU views (incl. WOW6432Node),
    removed on uninstall. The shortcuts component carries an HKCU
    KeyPath value (Software\Perfect Memory\Improve Memory 2.0).
  * UpgradeCode B14C95C2-93A7-4A90-9E3D-A0926911842A, ProductCode="*"
    (fresh GUID per build) and MajorUpgrade (AllowSameVersionUpgrades)
    so a future rebuild with a bumped Version in Product.wxs replaces
    the old install in place. File component GUIDs are stable
    (uuid5 of the relative path, see generate_files_wxs.py).
  * light suppressions -sice:ICE38 -sice:ICE91 -sice:ICE64 are
    intentional for this locked per-user package (see build-msi.ps1).
    ICE61 (same-version major upgrade) is an accepted warning.

To publish a new version: bump Version in build\wix\Product.wxs,
re-run both scripts above, re-test install + launch + uninstall.

Tested 2026-12-21 on Windows 11 (build 26100):
  portable ZIP extracted to a fresh folder -> launcher recreated the
  HKCU emulation values after they were deleted -> app ran with no
  Script Error; MSI silent install (exit 0, 152 files, shortcuts,
  ARP entry, both registry views) -> installed app ran with no
  Script Error -> silent uninstall (exit 0) removed everything.
