Improve Memory 2.0 -- Windows 11 fix
=====================================

WHAT WAS WRONG
--------------
Opening MMaster.exe showed a blocking Internet Explorer dialog:

    Script Error
    An error has occurred in the script on this page.
    Line: 1   Char: 50017552   Error: Syntax error   Code: 0
    URL: http://www.pmemory.com/files/MM/window.html
    Do you want to continue running scripts on this page?  [Yes] [No]

Root cause (verified on Windows 11, build 26100):
  * MMaster.exe is a 32-bit Delphi program from the Internet Explorer era.
    Its start pane is an embedded IE WebBrowser control
    (SHDocVw.TWebBrowser, "HTMLwindow") with script errors NOT silenced.
  * On startup it loaded http://www.pmemory.com/files/MM/window.html
    (Options.ini, [Other] URLwindow).
  * That server is gone: it now returns an empty reply / closes the
    connection, and the help host www.improvememorysoft.com no longer
    resolves at all. IE tried to run a script in the broken response
    and threw the "Syntax error" dialog above, before you could use
    the program.
  * On Windows 11 the embedded browser also defaults to legacy
    emulation because no FEATURE_BROWSER_EMULATION value was set.
  * Additionally, Windows 11 has no default app chosen for .chm files,
    so the in-app Help menu can pop the "Select an app to open this
    .chm file" picker (see "Help file" below).

WHAT WAS CHANGED (no program features were removed)
---------------------------------------------------
1. Options.ini
     URLwindow=http://www.pmemory.com/files/MM/window.html
       -> URLwindow=window.html
     URLhelp=http://www.improvememorysoft.com/improve_memory2/help.html
       -> URLhelp=Improve_Memory_2.chm
   The start pane now loads the local, script-free window.html shipped
   in this folder. Nothing is downloaded at startup, so the script
   error cannot occur. (The app keeps this value when it exits.)

2. window.html -- modernised
   HTML5 doctype, UTF-8, IE=11 mode meta tag, and NO JavaScript at all
   (the old page had no scripts either, but also had no way to be
   mistaken for a script page). The misleading "No Internet Connection
   found" text and the link to the dead website were replaced with an
   offline-edition welcome message. The original PM.jpg artwork is kept.

3. MMaster.exe -- embedded manifest updated in place (same file size)
   Added <supportedOS> entries for Windows 10/11 (and 8.1/8/7/Vista)
   to the manifest embedded in the .rsrc section, alongside the
   original Common-Controls v6 dependency. Windows 11 now reports the
   correct OS version to the program instead of legacy version lying.
   No code was changed. The original executable is preserved in
   _backup_original\MMaster.exe.orig (SHA-256 of the original:
   C02EA9442308579FA499E945694C486C835A955DE2E8F4D1AC71FD3EED375AEC).

   Deliberately NOT enabled: DPI awareness. This is a fixed-layout
   Delphi 7 program; declaring PerMonitorV2 without a recompile would
   clip its dialogs on scaled displays. Echoing the legacy behaviour
   (Windows bitmap-scaling) keeps every dialog exactly as designed.

4. Internet Explorer browser emulation (registry, per user)
   FEATURE_BROWSER_EMULATION = 11001 (IE11 Edge mode) for MMaster.exe
   and hh.exe (the CHM help viewer), in both views a 32-bit process
   may read:
     HKCU\Software\Microsoft\Internet Explorer\Main\FeatureControl\
       FEATURE_BROWSER_EMULATION
     HKCU\Software\WOW6432Node\Microsoft\Internet Explorer\Main\
       FeatureControl\FEATURE_BROWSER_EMULATION
   Deliverables: Fix-Windows11-ScriptError.reg (double-click to apply)
   and Install-Windows11-Fix.ps1 (does the same plus steps 5-6).

5. File unblocking
   The installer removes the Mark-of-the-Web (Zone.Identifier alternate
   data stream) from files in this folder, so Windows 11 does not
   block the help file or executable after a download/copy.

6. Help file (.chm) association -- one-time choice, no fix needed here.
   Windows 11 ships with no default app chosen for .chm files, so the
   first Help click shows the standard "Select an app to open this
   .chm file" picker. Choose "Microsoft HTML Help Executable" and
   click "Always" once; Windows then remembers it for every future
   Help click. (Verified: C:\Windows\hh.exe opens
   Improve_Memory_2.chm correctly; a plain per-user HKCU\Software\
   Classes registration does NOT suppress the picker on Windows 11 --
   the one-time picker choice above is the supported way. The
   installer warns if no default has been chosen yet.)

HOW TO RUN
----------
Just double-click MMaster.exe, or use:
  * Launch-ImproveMemory-Windows11.bat  (re-applies the registry
    setting, then starts the app from this folder), or
  * the Desktop shortcut "Improve Memory 2.0" created by the installer.
Keep the whole folder together (MMaster.exe, window.html, PM.jpg,
Options.ini, Modules\, Pictures\) and make sure the folder stays
writable: the app saves Options.ini / Stats / StatsList next to the
executable. Running it straight from Downloads works; running it
from Program Files can make Windows virtualise those writes.

One-time setup on a new Windows 11 PC:
  powershell -ExecutionPolicy Bypass -File .\Install-Windows11-Fix.ps1 -CreateShortcut
or simply double-click Fix-Windows11-ScriptError.reg.

WHAT DID *NOT* CHANGE / KNOWN LIMITATIONS
------------------------------------------
* Internet competition: permanently retired. It depended on the
  vendor's MySQL server (Server.ini) and web site, both defunct
  (empty replies / DNS gone). No client-side fix can resurrect a
  server that no longer exists; the button stays disabled in the UI
  exactly as the program itself leaves it when the server is
  unreachable. Everything else -- Introduction, Training, Exam,
  Cards test, Statistics, Options and local Help -- is fully offline
  and was verified working on Windows 11 after this fix.
* Server.ini still contains the vendor's old (dead) server settings
  and credentials. They unlock nothing any more; do not reuse that
  password anywhere else.
* The program is still a 32-bit Windows application. On 64-bit
  Windows 11 it runs under WOW64 -- that is normal and supported.

HOW TO UNDO EVERYTHING
----------------------
1. Close the app. Copy the files from _backup_original\ back over
   Options.ini, window.html and MMaster.exe (MMaster.exe.orig ->
   MMaster.exe).
2. Remove the emulation values, e.g.:
     reg delete "HKCU\Software\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION" /v MMaster.exe /f
     reg delete "HKCU\Software\WOW6432Node\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION" /v MMaster.exe /f
     (same for hh.exe if you added it)
3. Delete the added fix files if you wish (Install-Windows11-Fix.ps1,
   Launch-ImproveMemory-Windows11.bat, Fix-Windows11-ScriptError.reg,
   this README) and the Desktop shortcut.

FILES ADDED BY THIS FIX
-----------------------
  Install-Windows11-Fix.ps1            one-time installer (see above)
  Launch-ImproveMemory-Windows11.bat   double-click launcher
  Fix-Windows11-ScriptError.reg        registry-only version of the fix
  README-Windows11-Fix.txt             this file
  _backup_original\                    your original files, untouched

PORTABLE AND MSI BUILDS
-----------------------
Also built from this fixed app (same patched MMaster.exe):

  Improve Memory 2.0 - Portable.zip
    Extract anywhere writable and run Launch-ImproveMemory-Windows11.bat
    (or MMaster.exe). No installation; delete the folder to remove.
    The launcher sets the same per-user browser-emulation values.
    See PORTABLE-README.txt inside the ZIP.

  Improve Memory 2.0 - Setup.msi
    Per-user MSI installer (no admin rights needed): installs to
    %LOCALAPPDATA%\Programs\Improve Memory 2.0, sets the HKCU
    browser-emulation values, and creates Desktop + Start Menu
    shortcuts (working directory = install folder). Uninstall via
    Settings > Apps removes files/shortcuts/registry values; a
    non-empty install folder with your own added files is left.
    The per-user location is deliberate: the app saves Options.ini /
    Stats next to the exe, which Program Files would block.

How both were built and re-tested is documented in build\BUILD-README.txt
(build scripts in build\ and build\wix\).
