#!/bin/zsh
# Builds FnFollow, installs it to ~/Applications, and starts it.
#
# The app writes its own login agent (~/Library/LaunchAgents/local.fn-follow.plist) the first
# time it runs, so this script never bootstraps it. It does stop a copy that is already running
# (started by launchd at login, or by hand), so the new build replaces it instead of running beside it.
#
# The app is signed ad hoc unless FNFOLLOW_SIGN_IDENTITY names a signing identity. An ad-hoc
# signature makes macOS treat every rebuild as a new app: after reinstalling, switch FnFollow
# off and on again in System Settings > Privacy & Security > Input Monitoring.
set -euo pipefail

here=${0:A:h}
app=~/Applications/FnFollow.app
label=local.fn-follow

swift build -c release --package-path "$here"

# Stop any running copy first: one launchd started (boot out), then one started by hand. SIGTERM makes
# the app quit normally, which puts the keyboards back to the default mode.
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
killall FnFollow 2>/dev/null || true
for _ in {1..50}; do pgrep -x FnFollow >/dev/null || break; sleep 0.2; done
killall -KILL FnFollow 2>/dev/null || true

mkdir -p "$app/Contents/MacOS"
cp "$here/Support/Info.plist" "$app/Contents/Info.plist"
cp "$(swift build -c release --package-path "$here" --show-bin-path)/FnFollow" "$app/Contents/MacOS/FnFollow"
codesign --sign "${FNFOLLOW_SIGN_IDENTITY:--}" --force --identifier "$label" "$app"

open "$app"
echo "FnFollow installed and running. Logs: log stream --predicate 'subsystem == \"local.fn-follow\"'"
