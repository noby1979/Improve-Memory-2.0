<#
.SYNOPSIS
  Builds "Improve Memory 2.0 - Setup.msi" in the app root.

  Requires WiX Toolset 3.14 (candle.exe / light.exe). By default it looks
  for the toolkit in the per-user temp folder used when this package was
  authored; pass -WixDir if your WiX binaries live elsewhere.
  Run build\build-portable.ps1 first so the staging payload exists.

.EXAMPLE
  pwsh -ExecutionPolicy Bypass -File .\build\wix\build-msi.ps1
.EXAMPLE
  pwsh -ExecutionPolicy Bypass -File .\build\wix\build-msi.ps1 -WixDir "C:\WiX314\toolkit"
#>
[CmdletBinding()]
param(
    [string]$WixDir = "C:\Users\noby\AppData\Local\Temp\opencode\wix314\toolkit"
)
$ErrorActionPreference = 'Stop'

$WixRoot  = $PSScriptRoot                                   # build\wix
$BuildDir = Split-Path -Parent $WixRoot                     # build
$AppRoot  = Split-Path -Parent $BuildDir                    # app root
$ObjDir   = Join-Path $WixRoot 'obj'
$MsiPath  = Join-Path $AppRoot 'Improve Memory 2.0 - Setup.msi'

$candle = Join-Path $WixDir 'candle.exe'
$light  = Join-Path $WixDir 'light.exe'
foreach ($tool in @($candle, $light)) {
    if (-not (Test-Path $tool)) {
        throw "WiX tool not found: $tool`nDownload WiX 3.14 binaries (wix314-binaries.zip) and pass -WixDir to the extracted toolkit folder. See build\BUILD-README.txt."
    }
}
$stageRoot = Join-Path $BuildDir 'portable\Improve Memory 2.0'
if (-not (Test-Path (Join-Path $stageRoot 'MMaster.exe'))) {
    throw "Staging payload not found under $stageRoot - run build\build-portable.ps1 first."
}

# --- Regenerate the file harvest (stable GUIDs) --------------------------------
Write-Host '==> Generating Files.wxs from staging payload...'
python (Join-Path $WixRoot 'generate_files_wxs.py')
if ($LASTEXITCODE -ne 0) { throw "generate_files_wxs.py failed ($LASTEXITCODE)" }

# --- Compile + link -------------------------------------------------------------
New-Item -ItemType Directory -Force -Path $ObjDir | Out-Null
Push-Location $WixRoot
try {
    Write-Host '==> candle...'
    & $candle -nologo -arch x64 -ext WixUIExtension `
        -out (Join-Path $ObjDir 'Product.wixobj') (Join-Path $WixRoot 'Product.wxs')
    if ($LASTEXITCODE -ne 0) { throw "candle failed ($LASTEXITCODE)" }

    & $candle -nologo -arch x64 -ext WixUIExtension `
        -out (Join-Path $ObjDir 'Files.wixobj') (Join-Path $WixRoot 'Files.wxs')
    if ($LASTEXITCODE -ne 0) { throw "candle (Files.wxs) failed ($LASTEXITCODE)" }

    if (Test-Path $MsiPath) { Remove-Item $MsiPath -Force }
    Write-Host '==> light...'
    # Per-machine x64 package: candle -arch:x64 above + the
    # ProgramFiles64Folder parent in Product.wxs put the payload under
    # C:\Program Files and keep ICE80 happy (64-bit components in 64-bit
    # directories). light itself has no -arch switch in WiX 3.14.
    # ICE43/ICE57 are expected for the all-users
    # shortcut components: ICE43 advises an HKCU KeyPath for shortcuts
    # (written for per-user packages) and ICE57 flags the HKLM KeyPath +
    # all-users shortcut combination - both by design here, so suppress
    # just those two.
    # -dcl:high: maximum cabinet compression (verified installable on
    # Windows 11; saves ~0.5 MB versus the default mszip).
    & $light -nologo -ext WixUIExtension -sice:ICE43 -sice:ICE57 -dcl:high `
        -out $MsiPath `
        (Join-Path $ObjDir 'Product.wixobj') (Join-Path $ObjDir 'Files.wixobj')
    if ($LASTEXITCODE -ne 0) { throw "light failed ($LASTEXITCODE)" }
} finally {
    Pop-Location
}

$msi = Get-Item $MsiPath
$hash = (Get-FileHash $MsiPath -Algorithm SHA256).Hash
"$hash  $($msi.Name)" | Set-Content -LiteralPath ($MsiPath + '.sha256.txt') -Encoding ASCII
Write-Host "MSI created: $($msi.FullName)  ($($msi.Length) bytes)"
Write-Host "MSI SHA256 : $hash"
Write-Host 'Done. Test with: msiexec /i "Improve Memory 2.0 - Setup.msi"'
