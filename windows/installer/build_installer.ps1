param(
  [string]$Version = "2026.12.13+4"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Set-Location $RepoRoot

$parts = $Version -split '\+'
$buildName = $parts[0]
$buildNum = if ($parts.Length -gt 1) { $parts[1] } else { "1" }
$fileVer = "$buildName.$buildNum"

Write-Host "Building Windows release ($Version)..." -ForegroundColor Cyan
flutter build windows --release `
  --build-name=$buildName `
  --build-number=$buildNum `
  --dart-define=APP_VERSION=$Version

$isccCandidates = @(
  "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
  "${env:ProgramFiles}\Inno Setup 6\ISCC.exe",
  (Get-Command ISCC.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)
) | Where-Object { $_ -and (Test-Path $_) }

if (-not $isccCandidates) {
  throw "Inno Setup 6 (ISCC.exe) not found. Install it from https://jrsoftware.org/isdl.php or via 'winget install JRSoftware.InnoSetup'."
}

$iscc = $isccCandidates[0]
New-Item -ItemType Directory -Force -Path "release-assets" | Out-Null
Write-Host "Compiling installer with $iscc..." -ForegroundColor Cyan
& $iscc "/DMyAppVersion=$Version" "/DOutputBaseFilename=iptv-$fileVer-windows-x64-setup" "windows\installer\iptv_setup.iss"

Write-Host "Installer ready: release-assets\iptv-$fileVer-windows-x64-setup.exe" -ForegroundColor Green
