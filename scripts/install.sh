#!/bin/bash
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
APP="$HOME/Applications/Awake.app"
BUNDLE_ID="com.charleslee.awake"
AGENT="$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"

cd "$ROOT"
swift build -c release

launchctl bootout "gui/$UID/$BUNDLE_ID" 2>/dev/null || true
for attempt in {1..50}; do
    if ! launchctl print "gui/$UID/$BUNDLE_ID" >/dev/null 2>&1; then
        break
    fi
    if [ "$attempt" -eq 50 ]; then
        printf 'Awake did not shut down before reinstall\n' >&2
        exit 1
    fi
    sleep 0.1
done
mkdir -p "$APP/Contents/MacOS" "$HOME/Library/LaunchAgents"
rm -f "$APP/Contents/MacOS/Awake"
cp "$ROOT/.build/release/Awake" "$APP/Contents/MacOS/Awake"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Awake</string>
    <key>CFBundleIdentifier</key><string>com.charleslee.awake</string>
    <key>CFBundleName</key><string>Awake</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSUIElement</key><true/>
    <key>NSAppSleepDisabled</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"

cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$BUNDLE_ID</string>
    <key>ProgramArguments</key>
    <array><string>$APP/Contents/MacOS/Awake</string></array>
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key>
    <dict><key>SuccessfulExit</key><false/></dict>
    <key>StandardOutPath</key><string>/tmp/awake.log</string>
    <key>StandardErrorPath</key><string>/tmp/awake.log</string>
</dict>
</plist>
PLIST
launchctl bootstrap "gui/$UID" "$AGENT"

for attempt in {1..50}; do
    if lsappinfo info -app "$BUNDLE_ID" 2>/dev/null | grep -q "bundleID=\"$BUNDLE_ID\""; then
        break
    fi
    if [ "$attempt" -eq 50 ]; then
        printf 'Awake did not register with LaunchServices\n' >&2
        exit 1
    fi
    sleep 0.1
done

if [ -d "$HOME/.local/bin" ] || [[ ":$PATH:" == *":$HOME/.local/bin:"* ]]; then
    mkdir -p "$HOME/.local/bin"
    ln -sf "$APP/Contents/MacOS/Awake" "$HOME/.local/bin/awake"
fi

printf 'Installed and started %s\n' "$APP"
