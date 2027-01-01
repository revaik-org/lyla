# Setting up Lyla

This file is for a coding agent (T3 Code, Claude Code, Codex) that was pointed at this repository and asked to set it up. The steps below are for macOS. On Linux, install what "On Linux" in `README.md` lists, then follow steps 1, 3, 4, 5 and 6 (`./lyla doctor` checks the Linux tools). On Windows, run `scripts\setup.ps1` in PowerShell, or `.\lyla.ps1 doctor`, `.\lyla.ps1 build` and `.\lyla.ps1 run`.

The app builds to `build/Lyla.app`, the assistant inside it is called Lyla, and her data lives in `~/Lyla`. Do not create, edit or delete anything in `~/Lyla` yourself. The app makes it on first start.

## Quick path

`scripts/setup.sh` runs steps 2 to 5 below and stops with a message at the first thing that is missing. It is safe to run more than once. If you prefer to go step by step, follow the list.

## Steps

### 1. See what is missing

Run `./lyla doctor`. It prints one line per tool, `ok` or `missing` with how to fix it. It exits 1 only when Blood or Swift is missing. Codex, Gemini, Cursor, OpenCode and T3 Code are optional.

### 2. Xcode command line tools

Swift builds the listening program in `ears/`, and `xcrun actool` and `codesign` come from Xcode. Rust (`cargo`, from https://rustup.rs) builds the second one, TinyASR, in `ears-tiny/`. Without Rust the app still builds, with Parakeet only.

- Check: `xcode-select -p` prints a folder and `swift --version` works.
- Fix: run `xcode-select --install`. It opens an installer window, so ask the owner to click through it, then check again.

### 3. Blood at the pinned version

The version is in `package.blood`, on the `toolchain:` line (0.0.25 today).

- Check: `blood --version` prints that version.
- Fix: tell the owner to install it from https://github.com/anomalyco/blood. Do not pipe a remote install script to `sh`. Let the owner run the installer.

### 4. Claude Code, signed in

Lyla thinks through `claude -p` on the owner's Claude account.

- Check: `command -v claude` prints a path.
- Fix: ask the owner to install Claude Code from https://claude.com/claude-code, then run `claude` once in a terminal and sign in. You cannot sign in for them.
- `build.sh` writes the location of `claude` and `CLAUDE_CONFIG_DIR` into the app. If either changes later, build again.

### 5. Build

Run `./lyla build`. It runs `blood check`, `blood lint`, `blood test` and `./build.sh`, stops at the first failure, and on success keeps a copy in `build/last-good/Lyla.app`.

- Check: it ends with `lyla: built build/Lyla.app ...`.
- If `build.sh` prints "no Apple Development certificate, so reminders will not show", the app still works, but macOS will not show its reminders. See step 7.

### 6. Open the app

Run `./lyla run`.

- The first start downloads the speech model (600 MB) if it is not on the Mac yet, and each new build can take up to a minute to prepare it. Tell the owner to expect that.

## What to ask the owner

These need a person at the Mac. Ask for each one, and wait for a yes before you go on.

1. Sign in to Claude: run `claude` once in a terminal and sign in.
2. Allow the microphone when macOS asks, the first time they talk to Lyla (click the orb or press Space).
3. Allow notifications when macOS asks, the first time the app opens. `./lyla background on` refuses to start until this has happened.
4. For reminders, an Apple Development certificate. Xcode makes one for free: open Xcode, Settings, Accounts, add their Apple ID, then Manage Certificates and add "Apple Development". Then run `./lyla build` again.
5. Optional: to keep Lyla working with the window closed, `./lyla background on`.
6. Optional: connect Gmail and Google Calendar on claude.ai (Settings, Connectors) with the same Claude account, for the email and calendar agents.

## When a step fails

- Run `./lyla doctor` again and fix the first `missing` line.
- `blood check`, `blood lint` or `blood test` failing on a clean checkout means the Blood version is wrong or the checkout is broken. Compare `blood --version` with `package.blood`. Do not edit the code to make a fresh checkout build. Report it to the owner.
- `./build.sh` failing in `swift build`: check step 2, then try `swift build -c release --package-path ears` alone to see the full error.
- `claude is not on your PATH` from `build.sh`: see step 4.
- A new build that does not start: `./lyla rollback` puts the last good build back, then `./lyla run`.
- `./lyla logs` shows the background process's log, if it has run.
