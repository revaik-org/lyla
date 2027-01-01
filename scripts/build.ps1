# scripts/build.ps1   builds build\lyla\ for this Windows computer: the window, TinyASR, the pictures
# and lyla.cmd, which starts it. `.\lyla.ps1 build` runs this after the checks.
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$out = 'build\lyla'
New-Item -ItemType Directory -Force -Path "$out\pictures" | Out-Null
blood build lyla.main -o "$out\lyla-window.exe"
if ($LASTEXITCODE -ne 0) { throw 'blood build failed' }
cargo build --release --quiet --manifest-path ears-tiny\Cargo.toml
if ($LASTEXITCODE -ne 0) { throw 'cargo build failed' }
Copy-Item ears-tiny\target\release\ears-tiny.exe "$out\ears-tiny.exe" -Force
Copy-Item assets\pictures\*.rgba "$out\pictures\" -Force
Copy-Item assets\icon.svg "$out\lyla.svg" -Force
# Lyla finds ears-tiny, claude and t3 on PATH. Agents run through sh, which Git for Windows brings.
@'
@echo off
set "here=%~dp0"
set "PATH=%here%;%USERPROFILE%\.t3\bin;%USERPROFILE%\.local\bin;%ProgramFiles%\Git\bin;%ProgramFiles%\Git\usr\bin;%PATH%"
set "LYLA_APP=%here:~0,-1%"
set "LYLA_MAC=%COMPUTERNAME%"
set "LYLA_SOURCE=__SOURCE__"
set "LYLA_COMMIT=__COMMIT__"
start "" "%here%lyla-window.exe" %*
'@.Replace('__SOURCE__', (Get-Location).Path).Replace('__COMMIT__', "$(git rev-parse --short=7 HEAD 2>$null)") | Set-Content -Encoding ascii "$out\lyla.cmd"
Write-Host "Built $(Resolve-Path $out)"
