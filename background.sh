#!/bin/sh
# ./background.sh on   keeps reminders, research, sync, T3 Code and the phone link going while the window is closed, from login on
# ./background.sh off  stops that and removes it
# The switch in the settings runs the copy inside the app, which then registers that app.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
app=$here/build/Lyla.app
[ ! -x "$here/../MacOS/Lyla" ] || app=$(cd "$here/../.." && pwd)
label=com.revaik.lyla.background
plist=$HOME/Library/LaunchAgents/$label.plist
job=gui/$(id -u)/$label
stop() {
    launchctl bootout "$job" 2>/dev/null || return 0
    while launchctl print "$job" >/dev/null 2>&1; do sleep 0.2; done
}
case "${1:-}" in
on)
    [ -f "$HOME/Lyla/alerted" ] || { echo "Open Lyla first, and allow its notifications." >&2; exit 1; }
    # macOS runs an app that was not moved out of its download from a place that goes away.
    case "$app" in */AppTranslocation/*|/Volumes/*) echo "Move Lyla to Applications and open it there first." >&2; exit 1 ;; esac
    stop
    mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
    rm -f "$plist"
    add() { /usr/libexec/PlistBuddy -c "Add :$1" "$plist" >/dev/null; }
    add "Label string $label"
    add "ProgramArguments array"
    add "ProgramArguments: string $app/Contents/MacOS/Lyla"
    add "ProgramArguments: string --background"
    add "AssociatedBundleIdentifiers string com.revaik.lyla"
    add "RunAtLoad bool true"
    add "KeepAlive bool true"
    add "StandardErrorPath string $HOME/Library/Logs/Lyla.log"
    launchctl bootstrap "gui/$(id -u)" "$plist"
    echo "Lyla now reminds you and does her research in the background."
    ;;
off)
    stop
    rm -f "$plist"
    echo "Lyla now works only while her window is open."
    ;;
*) echo "usage: ./background.sh on|off" >&2; exit 2 ;;
esac
