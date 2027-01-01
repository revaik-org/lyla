#!/bin/sh
# ./build.sh         builds build/Lyla.app for this Mac, with the Claude account of this shell
# ./build.sh share   builds build/share/Lyla.zip for someone else, with no sign-in or data of yours in it
# Apps opened from Finder do not see your shell's settings, so a start script inside the app sets
# them. LSEnvironment in Info.plist is meant for this, but macOS does not always apply it.
set -eu
cd "$(dirname "$0")"
account=
found=
app=build/Lyla.app
if [ "${1:-}" = share ]; then
    app=build/share/Lyla.app
else
    claude=$(command -v claude) || { echo "build.sh: claude is not on your PATH" >&2; exit 1; }
    found="$(dirname "$claude"):"
    account=${CLAUDE_CONFIG_DIR:+"export CLAUDE_CONFIG_DIR=\"$CLAUDE_CONFIG_DIR\""}
fi
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
blood build lyla.main -o "$app/Contents/MacOS/lyla-window" &
window=$!
swift build -c release --package-path ears
wait "$window"
xcrun actool assets/lyla.icon --compile "$app/Contents/Resources" --app-icon lyla --platform macosx --target-device mac \
    --minimum-deployment-target 15.0 --output-partial-info-plist build/icon.plist --errors >/dev/null
cp ears/.build/release/ears "$app/Contents/MacOS/ears"
cp background.sh assets/mascot/*.svg "$app/Contents/Resources/"
cat > "$app/Contents/MacOS/Lyla" <<EOF
#!/bin/sh
here=\$(cd "\$(dirname "\$0")" && pwd)
export PATH="\$here:$found\$HOME/.t3/bin:\$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
$account
# Claude can be somewhere only the login shell knows, such as a Node version manager.
command -v claude >/dev/null || PATH="\$PATH:\$(/bin/zsh -lic 'printf "\\n%s" "\$PATH"' 2>/dev/null | tail -1)"
# Without it `claude -p` starts before the claude.ai connectors are ready, so the Google agents see no Gmail or Calendar.
export MCP_CONNECTION_NONBLOCKING=0
LYLA_APP=\$(cd "\$here/../.." && pwd)
export LYLA_APP
LYLA_MAC=\$(/usr/sbin/scutil --get ComputerName 2>/dev/null) || LYLA_MAC=Mac
export LYLA_MAC
exec "\$here/lyla-window" "\$@"
EOF
chmod +x "$app/Contents/MacOS/Lyla"
plist=$app/Contents/Info.plist
rm -f "$plist"
set_key() { /usr/libexec/PlistBuddy -c "Add :$1 string $2" "$plist" >/dev/null; }
set_key CFBundleName Lyla
set_key CFBundleExecutable Lyla
set_key CFBundleIdentifier com.revaik.lyla
set_key CFBundlePackageType APPL
set_key CFBundleShortVersionString "$(sed -n 's/^pub const VERSION: str = "\(.*\)"/\1/p' state.blood)"
set_key CFBundleIconFile lyla
set_key CFBundleIconName lyla
set_key LSMinimumSystemVersion 15.0
set_key NSMicrophoneUsageDescription "Lyla listens when you click her or press Space. The recording stays on this Mac, and only the words go to Claude."
/usr/libexec/PlistBuddy -c "Add :LSRequiresNativeExecution bool true" "$plist" # or a script asks for Rosetta
# macOS lets an app show notifications only when a real certificate signed it. Xcode makes this one for free.
id=$(security find-identity -v -p codesigning | awk '/Apple Development/ { print $2; exit }')
[ -n "$id" ] || echo "build.sh: no Apple Development certificate, so reminders will not show" >&2
codesign --force --timestamp=none --sign "${id:--}" "$app/Contents/MacOS/ears"
codesign --force --deep --timestamp=none --sign "${id:--}" "$app"
if [ "${1:-}" = share ]; then
    ditto -c -k --keepParent "$app" build/share/Lyla.zip
    echo "Built $PWD/build/share/Lyla.zip"
    [ -z "$id" ] || echo "Its signature shows your Apple ID email to whoever gets it."
    exit
fi
# Moves the background process, if it is on, to the new build.
launchctl kickstart -k "gui/$(id -u)/com.revaik.lyla.background" 2>/dev/null || true
echo "Built $PWD/$app"
