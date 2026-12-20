@echo off
rem Improve Memory 2.0 - Windows 11 launcher
rem Re-applies the IE11 browser-emulation setting (idempotent, no admin
rem needed), then starts MMaster.exe from this folder so that the local
rem window.html, Modules\, Pictures\ and Improve_Memory_2.chm are found.
setlocal
cd /d "%~dp0"

reg add "HKCU\Software\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION" /v "MMaster.exe" /t REG_DWORD /d 11001 /f >nul 2>&1
reg add "HKCU\Software\WOW6432Node\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION" /v "MMaster.exe" /t REG_DWORD /d 11001 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION" /v "hh.exe" /t REG_DWORD /d 11001 /f >nul 2>&1
reg add "HKCU\Software\WOW6432Node\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION" /v "hh.exe" /t REG_DWORD /d 11001 /f >nul 2>&1

start "Improve Memory 2.0" /D "%~dp0" "%~dp0MMaster.exe"
endlocal
