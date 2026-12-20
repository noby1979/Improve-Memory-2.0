Improve Memory 2.0 - Portable version (Windows 11)
====================================================

RUN IT
------
1. Extract this ZIP anywhere you like (a folder you can write to,
   e.g. USB stick, Desktop, or Documents).
2. Double-click  Launch-ImproveMemory-Windows11.bat
   (or just double-click MMaster.exe).
   The launcher only re-applies a small per-user registry setting
   (IE11 browser emulation for the app's embedded browser pane) and
   then starts the app from this folder. No installation, no admin
   rights, no files are written outside this folder by the app.

Keep the whole folder together: MMaster.exe needs libmysql.dll,
window.html / PM.jpg, Options.ini, Modules\ and Pictures\ next to it.
The app saves Options.ini, Stats and StatsList in this folder, so the
folder must stay writable.

TO REMOVE
---------
Just delete the folder. Nothing else was installed.
Optional cleanup of the two tiny per-user registry values the launcher
sets (changes nothing else on the PC):
  reg delete "HKCU\Software\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION" /v MMaster.exe /f
  reg delete "HKCU\Software\WOW6432Node\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION" /v MMaster.exe /f
  (same for hh.exe if you added it)

WHAT IS INCLUDED / FIXED
------------------------
This is the Windows 11 fixed build: the start pane loads the local,
script-free window.html instead of the defunct pmemory.com page
(its empty reply caused the "Script Error: Syntax error" dialog),
MMaster.exe declares Windows 10/11 in its manifest, and Help opens
the local Improve_Memory_2.chm (on first use Windows may ask you to
choose "Microsoft HTML Help Executable" -> Always, once).

Training, Exam, Cards test, Statistics, Options and Help work fully
offline. Internet competition depended on the vendor's server, which
no longer exists, so that mode stays disabled exactly as the program
itself leaves it when the server is unreachable.

For an installed version (Start-menu/Desktop shortcuts, Add/Remove
Programs entry) use "Improve Memory 2.0 - Setup.msi" instead.
See README-Windows11-Fix.txt for full details of the fix.
