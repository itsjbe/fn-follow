#!/bin/zsh
# Builds FnFollow, installs it to ~/Applications, and starts it.
#
# The app writes its own login agent (~/Library/LaunchAgents/local.fn-follow.plist) the first
# time it runs, so this script never bootstraps it. It does stop a copy that is already running
# (started by launchd at login, or by hand), so the new build replaces it instead of running beside it.
# Signing is decided in build-app.sh.
set -euo pipefail

here=${0:A:h}
label=local.fn-follow
staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT

"$here/build-app.sh" "$staging"

# Stop any running copy first: one launchd started (boot out), then one started by hand. SIGTERM makes
# the app quit normally, which puts the keyboards back to the default mode.
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
killall FnFollow 2>/dev/null || true
for _ in {1..50}; do pgrep -x FnFollow >/dev/null || break; sleep 0.2; done
killall -KILL FnFollow 2>/dev/null || true

mkdir -p ~/Applications
rm -rf ~/Applications/FnFollow.app
ditto "$staging/FnFollow.app" ~/Applications/FnFollow.app

open ~/Applications/FnFollow.app
echo "FnFollow installed and running. Logs: /usr/bin/log stream --info --predicate 'subsystem == \"local.fn-follow\"'"
