# Build native Windows CasioSim (.exe / .msi) via Tauri v2
# Prerequisites on Windows 10/11:
#   1. Node.js 20+ (https://nodejs.org)
#   2. Rust (https://rustup.rs) + Visual Studio C++ Build Tools
# Run from PowerShell inside the `windows` folder:
#   .\build-windows.ps1

$ErrorActionPreference = "Stop"

Write-Host "==> Installing npm dependencies..." -ForegroundColor Cyan
npm install

Write-Host "==> Running Math Core verification tests..." -ForegroundColor Cyan
npm test

Write-Host "==> Building native Windows Tauri v2 installer (.exe & .msi)..." -ForegroundColor Cyan
npm run tauri:build

Write-Host ""
Write-Host "==> Done! Find your Windows installers at:" -ForegroundColor Green
Write-Host "    src-tauri\target\release\bundle\nsis\CasioSim_2.0.0_x64-setup.exe"
Write-Host "    src-tauri\target\release\bundle\msi\CasioSim_2.0.0_x64_en-US.msi"
Write-Host "    src-tauri\target\release\casiosim.exe (portable)"
