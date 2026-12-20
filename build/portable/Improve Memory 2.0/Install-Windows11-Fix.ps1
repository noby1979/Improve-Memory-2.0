<#
.SYNOPSIS
  One-time Windows 11 fix installer for Improve Memory 2.0 (MMaster.exe).

.DESCRIPTION
  The app embeds the old Internet Explorer (Trident) WebBrowser control.
  On Windows 11 a 32-bit app without a browser-emulation setting falls back
  to very old IE behaviour, which produced the blocking "Script Error"
  dialog when the app loaded its (now dead) pmemory.com start page.

  This script, idempotently and without needing administrator rights:
    1. Sets FEATURE_BROWSER_EMULATION = 11001 (IE11 Edge mode) for
       MMaster.exe and hh.exe (the CHM help viewer) in both registry views
       a 32-bit process may read (HKCU and HKCU\WOW6432Node). If run elevated
       it also tries the HKLM WOW6432Node view.
    2. Removes the Mark-of-the-Web (Zone.Identifier) from files in this
       folder, so Windows 11 does not block the .chm help or the .exe.
    3. Repairs the two dead URLs in Options.ini (only those two keys):
         URLwindow -> window.html          (local, script-free start page)
         URLhelp   -> Improve_Memory_2.chm (local help file)
       All other settings, line endings and encoding are preserved.
    4. Warns once if Windows 11 has no default app chosen for .chm
       help files yet (the first Help click then shows the standard
       "Select an app" picker; choose Microsoft HTML Help Executable
       + Always once and Windows remembers it).

  Original files are backed up in _backup_original\ next to this script.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Install-Windows11-Fix.ps1
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Install-Windows11-Fix.ps1 -CreateShortcut -Launch
#>
[CmdletBinding()]
param(
    [switch]$CreateShortcut,
    [switch]$Launch,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$AppDir = $PSScriptRoot
if (-not $AppDir) { $AppDir = (Get-Location).Path }

function Write-Step([string]$Msg) {
    if (-not $Quiet) { Write-Host "==> $Msg" }
}

# --- 1. Browser emulation (IE11 Edge mode = 11001) ---------------------------
Write-Step 'Setting IE11 browser emulation for MMaster.exe and hh.exe (11001)...'
$emuKeys = @(
    'HKCU:\Software\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION',
    'HKCU:\Software\WOW6432Node\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION'
)
foreach ($key in $emuKeys) {
    if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
    foreach ($exe in @('MMaster.exe', 'hh.exe')) {
        New-ItemProperty -Path $key -Name $exe -Value 11001 -PropertyType DWord -Force | Out-Null
    }
}
# Machine-wide view (only works elevated; harmless to try and ignore).
try {
    $lmKey = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION'
    if (-not (Test-Path $lmKey)) { New-Item -Path $lmKey -Force -ErrorAction Stop | Out-Null }
    foreach ($exe in @('MMaster.exe', 'hh.exe')) {
        New-ItemProperty -Path $lmKey -Name $exe -Value 11001 -PropertyType DWord -Force -ErrorAction Stop | Out-Null
    }
    Write-Step 'Also set HKLM WOW6432Node view (elevated).'
} catch {
    Write-Step 'HKLM view skipped (not elevated - the HKCU values above are sufficient).'
}

# --- 2. Unblock files (remove Mark-of-the-Web) -------------------------------
Write-Step 'Unblocking files in this folder (removing Zone.Identifier)...'
Get-ChildItem -Path $AppDir -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
    try { Unblock-File -Path $_.FullName -ErrorAction Stop } catch { }
}

# --- 3. Repair the two dead URLs in Options.ini ------------------------------
Write-Step 'Repairing Options.ini start-page and help URLs...'
$iniPath = Join-Path $AppDir 'Options.ini'
if (Test-Path $iniPath) {
    # Preserve encoding (ANSI/Windows-1252) and CRLF endings exactly.
    $bytes = [System.IO.File]::ReadAllBytes($iniPath)
    $text  = [System.Text.Encoding]::GetEncoding(1252).GetString($bytes)
    $new   = $text -replace 'URLwindow=http://www\.pmemory\.com/files/MM/window\.html', 'URLwindow=window.html'
    $new   = $new -replace 'URLhelp=http://www\.improvememorysoft\.com/improve_memory2/help\.html', 'URLhelp=Improve_Memory_2.chm'
    if ($new -ne $text) {
        [System.IO.File]::WriteAllBytes($iniPath, [System.Text.Encoding]::GetEncoding(1252).GetBytes($new))
        Write-Step '  URLwindow / URLhelp pointed at local files.'
    } else {
        Write-Step '  Options.ini URLs already point at local files (no change).'
    }
} else {
    Write-Warning "Options.ini not found in $AppDir - skipped."
}

# --- 4. .chm default-app check (one-time Windows 11 picker) ------------------
$chmUserChoice = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.chm\UserChoice'
if (-not (Test-Path $chmUserChoice)) {
    Write-Warning 'Windows 11 has no default app for .chm help files yet.'
    Write-Warning 'The first time you use Help in the app, Windows will show "Select an app to open this .chm file":'
    Write-Warning 'choose "Microsoft HTML Help Executable" and click "Always" once. Windows then remembers it.'
    Write-Warning '(Launching C:\Windows\hh.exe directly always works; this is only the file association.)'
} else {
    Write-Step 'Default app for .chm help files is already chosen.'
}

# --- 5. Optional desktop shortcut ---------------------------------------------
if ($CreateShortcut) {
    Write-Step 'Creating Desktop shortcut...'
    $exePath = Join-Path $AppDir 'MMaster.exe'
    $lnkPath = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Improve Memory 2.0.lnk'
    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut($lnkPath)
    $lnk.TargetPath = $exePath
    $lnk.WorkingDirectory = $AppDir
    $lnk.IconLocation = "$exePath,0"
    $lnk.Description = 'Improve Memory 2.0 (Windows 11 offline edition)'
    $lnk.Save()
    Write-Step "  Shortcut created: $lnkPath"
}

Write-Step 'Done. Launch the app with MMaster.exe or Launch-ImproveMemory-Windows11.bat'

if ($Launch) {
    $exePath = Join-Path $AppDir 'MMaster.exe'
    Start-Process -FilePath $exePath -WorkingDirectory $AppDir
}
