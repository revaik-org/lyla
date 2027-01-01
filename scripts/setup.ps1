# Sets up the app on Windows: checks the tools, then builds and opens it. Safe to run again.
# It installs nothing itself. It says where to get each missing tool instead.
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$lyla = Join-Path (Get-Location) 'lyla.ps1'
Write-Host 'setup: checking the tools'
& powershell -NoProfile -ExecutionPolicy Bypass -File $lyla doctor
if ($LASTEXITCODE -ne 0) { Write-Host 'setup: install what is missing above, then run setup again' -ForegroundColor Red; exit 1 }
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    Write-Host 'setup: claude is missing. Install Claude Code from https://claude.com/claude-code, run claude once to sign in, then run setup again.' -ForegroundColor Red
    exit 1
}
Write-Host 'setup: building'
& powershell -NoProfile -ExecutionPolicy Bypass -File $lyla build
if ($LASTEXITCODE -ne 0) { exit 1 }
Write-Host 'setup: opening the app'
& powershell -NoProfile -ExecutionPolicy Bypass -File $lyla run
