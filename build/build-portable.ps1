<#
.SYNOPSIS
  Builds the portable ZIP: stages the fixed app payload into
  build\portable\Improve Memory 2.0\ and zips it to the app root as
  "Improve Memory 2.0 - Portable.zip" (plus a .sha256.txt sidecar).

  The backup folder (_backup_original) and build artifacts are never
  included. Safe to re-run: the staging folder is recreated.
#>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

$AppRoot  = Split-Path -Parent $PSScriptRoot          # folder containing this build\ dir
$StageParent = Join-Path $PSScriptRoot 'portable'
$StageRoot   = Join-Path $StageParent 'Improve Memory 2.0'
$ZipPath     = Join-Path $AppRoot 'Improve Memory 2.0 - Portable.zip'

Write-Host "App root : $AppRoot"
Write-Host "Staging  : $StageRoot"
Write-Host "ZIP out  : $ZipPath"

# --- Recreate staging ---------------------------------------------------------
if (Test-Path $StageRoot) { Remove-Item $StageRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $StageRoot | Out-Null

# --- Copy payload -------------------------------------------------------------
# libmysql.dll is deliberately NOT shipped: it only serves the retired
# online-competition server (see Server.ini), and MMaster.exe starts and
# runs all local features without it.
$files = @(
    'MMaster.exe', 'window.html', 'PM.jpg',
    'Options.ini', 'Server.ini', 'Stats', 'StatsList',
    'Improve_Memory_2.chm',
    'Launch-ImproveMemory-Windows11.bat',
    'Fix-Windows11-ScriptError.reg',
    'Install-Windows11-Fix.ps1',
    'README-Windows11-Fix.txt'
)
foreach ($f in $files) {
    $src = Join-Path $AppRoot $f
    if (-not (Test-Path $src)) { throw "Missing payload file: $src" }
    Copy-Item -LiteralPath $src -Destination $StageRoot -Force
}
Copy-Item -LiteralPath (Join-Path $AppRoot 'Modules')  -Destination $StageRoot -Recurse -Force
Copy-Item -LiteralPath (Join-Path $AppRoot 'Pictures') -Destination $StageRoot -Recurse -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'PORTABLE-README.txt') -Destination $StageRoot -Force

# --- Sanity checks --------------------------------------------------------------
$ini = Get-Content (Join-Path $StageRoot 'Options.ini') -Raw
if ($ini -notmatch 'URLwindow=window\.html')    { throw 'Staged Options.ini: URLwindow is not the local window.html' }
if ($ini -notmatch 'URLhelp=Improve_Memory_2\.chm') { throw 'Staged Options.ini: URLhelp is not the local .chm' }
if (Test-Path (Join-Path $StageRoot '_backup_original')) { throw 'Backup folder leaked into staging!' }
$exeHashStage = (Get-FileHash (Join-Path $StageRoot 'MMaster.exe') -Algorithm SHA256).Hash
$exeHashRoot  = (Get-FileHash (Join-Path $AppRoot 'MMaster.exe') -Algorithm SHA256).Hash
if ($exeHashStage -ne $exeHashRoot) { throw 'Staged MMaster.exe hash differs from app root!' }
Write-Host "MMaster.exe SHA256 (patched Win11 build): $exeHashRoot"

$staged = Get-ChildItem $StageRoot -Recurse -File
Write-Host "Staged files: $($staged.Count)  bytes: $(($staged | Measure-Object Length -Sum).Sum)"

# --- Zip ------------------------------------------------------------------------
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }
Compress-Archive -Path $StageRoot -DestinationPath $ZipPath -CompressionLevel Optimal
$zip = Get-Item $ZipPath
$zipHash = (Get-FileHash $ZipPath -Algorithm SHA256).Hash
"$zipHash  $($zip.Name)" | Set-Content -LiteralPath ($ZipPath + '.sha256.txt') -Encoding ASCII
Write-Host "ZIP created: $($zip.FullName)  ($($zip.Length) bytes)"
Write-Host "ZIP SHA256 : $zipHash"
Write-Host 'Done.'
