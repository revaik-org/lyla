#!/bin/sh
# Sets up the app on macOS or Linux: checks the tools, then builds and opens it. Safe to run again.
# It never installs Blood by piping a remote script to sh. It says where to get it instead.
set -eu
cd "$(dirname "$0")/.."

case "$(uname -s)" in
Darwin) ;;
Linux)
    # Linux needs clang, wgpu-native and some libraries instead of Xcode. doctor checks them.
    ./lyla doctor || { echo "setup: install what is missing above (see \"On Linux\" in README.md), then run setup again" >&2; exit 1; }
    ;;
*) echo "setup: on Windows run scripts\\setup.ps1 in PowerShell" >&2; exit 1 ;;
esac

if [ "$(uname -s)" = Linux ]; then
    :
elif xcode-select -p >/dev/null 2>&1 && command -v swift >/dev/null 2>&1; then
    echo "setup: checking for the Xcode command line tools"
    echo "setup: found them at $(xcode-select -p)"
else
    echo "setup: they are missing. Run this, finish the installer, then run setup again:" >&2
    echo "    xcode-select --install" >&2
    exit 1
fi

want=$(sed -n 's/^ *toolchain: "\(.*\)"/\1/p' package.blood)
echo "setup: checking for Blood $want"
have=$(blood --version 2>/dev/null | awk '{ print $2 }') || have=
if [ "$have" = "$want" ]; then
    echo "setup: found Blood $have"
else
    if [ -n "$have" ]; then echo "setup: found Blood $have, but this code needs $want" >&2
    else echo "setup: Blood is not on your PATH" >&2; fi
    echo "setup: get Blood $want from https://github.com/anomalyco/blood, then run setup again" >&2
    exit 1
fi

echo "setup: checking for claude"
if command -v claude >/dev/null 2>&1; then
    echo "setup: found $(command -v claude). If it is not signed in yet, run claude once and sign in."
else
    echo "setup: claude is missing. Install Claude Code from https://claude.com/claude-code," >&2
    echo "setup: run claude once to sign in, then run setup again." >&2
    exit 1
fi

echo "setup: building"
./lyla build
echo "setup: opening the app"
./lyla run
