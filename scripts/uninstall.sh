#!/bin/bash
set -eu

BUNDLE_ID="com.charleslee.awake"
APP="$HOME/Applications/Awake.app"
launchctl bootout "gui/$UID/$BUNDLE_ID" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"
rm -rf "$APP"
if [ -L "$HOME/.local/bin/awake" ]; then
    rm -f "$HOME/.local/bin/awake"
fi
printf 'Uninstalled Awake. Config and state were left in ~/Library/Application Support/Awake.\n'
printf 'To remove the optional sudoers rule, run: sudo scripts/install-privileged.sh --uninstall\n'
