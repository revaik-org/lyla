# lyla.ps1: the control command on Windows. The Mac and Linux one is ./lyla.
# See docs/open-source-plan.md, "Setup and control scripts".
param([string]$Command = 'help', [string]$Channel = '')
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$app = 'build\lyla'
$good = 'build\last-good\lyla'

function Fail($why) { Write-Host "lyla: $why" -ForegroundColor Red; exit 1 }
function Run($what, [scriptblock]$step) {
    Write-Host "lyla: $what"
    & $step
    if ($LASTEXITCODE -ne 0) { Fail "$what failed" }
}

function Build {
    Run 'blood check' { blood check }
    Run 'blood lint' { blood lint }
    Run 'blood test' { blood test }
    Write-Host 'lyla: scripts\build.ps1'
    & powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build.ps1
    if ($LASTEXITCODE -ne 0) { Fail 'scripts\build.ps1 failed' }
    if (Test-Path $good) { Remove-Item -Recurse -Force $good }
    New-Item -ItemType Directory -Force -Path build\last-good | Out-Null
    Copy-Item -Recurse $app $good
    Write-Host "lyla: built $app and kept a copy in $good"
}

function Rollback {
    if (-not (Test-Path $good)) { Fail "there is no last good build in $good" }
    if (Test-Path $app) { Remove-Item -Recurse -Force $app }
    Copy-Item -Recurse $good $app
    Write-Host "lyla: $app is the last good build again"
}

# One line per check. Returns false when the command is missing.
function Check($name, $cmd, $fix) {
    if (Get-Command $cmd -ErrorAction SilentlyContinue) { Write-Host "ok       $name"; return $true }
    Write-Host "missing  ${name}: $fix"; return $false
}

function Doctor {
    $broken = $false
    $want = (Select-String -Path package.blood -Pattern 'toolchain: "(.*)"').Matches[0].Groups[1].Value
    if (Get-Command blood -ErrorAction SilentlyContinue) {
        $have = ((blood --version) -split '\s+')[1]
        if ($have -eq $want) { Write-Host "ok       blood $have" }
        else { Write-Host "wrong    blood ${have}: this code needs $want, from https://github.com/anomalyco/blood"; $broken = $true }
    } else { Write-Host "missing  blood: install $want from https://github.com/anomalyco/blood"; $broken = $true }
    if (-not (Check clang clang 'install LLVM 16 or newer (winget install LLVM.LLVM), which Blood uses for C')) { $broken = $true }
    if (-not (Check cargo cargo 'install Rust from https://rustup.rs, for TinyASR')) { $broken = $true }
    if (-not (Test-Path "$env:ProgramFiles\Git\bin\sh.exe") -and -not (Get-Command sh -ErrorAction SilentlyContinue)) {
        Write-Host 'missing  sh: install Git for Windows (winget install Git.Git). Lyla runs its agents through sh'; $broken = $true
    } else { Write-Host 'ok       sh' }
    [void](Check curl curl 'Windows 10 and 11 include curl. Lyla needs it for updates and models')
    [void](Check claude claude 'install Claude Code from https://claude.com/claude-code and sign in')
    [void](Check codex codex 'optional, install from https://github.com/openai/codex')
    [void](Check gemini gemini 'optional, install the Gemini CLI')
    [void](Check opencode opencode 'optional, install from https://opencode.ai')
    if (Test-Path "$env:USERPROFILE\.t3\bin\t3.exe") { Write-Host 'ok       t3' }
    else { [void](Check t3 t3 'optional, install T3 Code from https://t3.codes for coding agents') }
    if ($broken) { exit 1 }
}

function Usage {
    @'
usage: .\lyla.ps1 <command>

  build      check, lint, test and build; keeps a copy of a build that worked
  run        open the app, or the last good build if it is missing
  rollback   put the last good build back
  doctor     check the toolchain and the agent commands
  test       run blood test
  update     pull the newest code, build, and roll back if the build fails
             add stable (production) or nightly (main) to switch channel
  help       show this
'@
}

switch ($Command) {
    'build' { Build }
    'run' {
        if (Test-Path "$app\lyla.cmd") { Start-Process "$app\lyla.cmd" -WindowStyle Hidden }
        elseif (Test-Path "$good\lyla.cmd") { Write-Host "lyla: $app is missing, opening $good"; Start-Process "$good\lyla.cmd" -WindowStyle Hidden }
        else { Fail 'there is no build yet, run .\lyla.ps1 build' }
    }
    'rollback' { Rollback }
    'doctor' { Doctor }
    'test' { blood test; exit $LASTEXITCODE }
    'update' {
        $branch = switch ($Channel) { 'stable' { 'production' } 'nightly' { 'main' } '' { '' } default { Fail "the channel is stable or nightly, not $Channel" } }
        if ($branch -and (git rev-parse --abbrev-ref HEAD) -ne $branch) {
            git fetch -q origin
            git checkout -q $branch
            if ($LASTEXITCODE -ne 0) { Fail "could not switch to $branch. Commit or put away your changes first" }
        }
        git rev-parse --abbrev-ref '@{u}' 2>$null | Out-Null
        if ($LASTEXITCODE -ne 0) { Fail 'this is not a git checkout with an upstream branch' }
        git pull --ff-only
        if ($LASTEXITCODE -ne 0) { Fail 'git pull --ff-only failed' }
        # Build exits on failure, so run it in its own process to roll back after.
        & powershell -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath build
        if ($LASTEXITCODE -ne 0) { Write-Host 'lyla: the build failed, rolling back'; Rollback; exit 1 }
    }
    { $_ -in 'help', '-h', '--help' } { Usage }
    default { Usage; exit 2 }
}
