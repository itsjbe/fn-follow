#!/bin/zsh
# Builds FnFollow, installs it to ~/Applications and (re)starts it as a login agent.
#
# The app is signed ad hoc, so macOS treats every rebuild as a new app: after reinstalling,
# switch FnFollow off and on again in System Settings > Privacy & Security > Input Monitoring.
set -euo pipefail

here=${0:A:h}
app=~/Applications/FnFollow.app
label=local.fn-follow
agent=~/Library/LaunchAgents/$label.plist

swift build -c release --package-path "$here"

mkdir -p "$app/Contents/MacOS"
cp "$here/Support/Info.plist" "$app/Contents/Info.plist"
cp "$(swift build -c release --package-path "$here" --show-bin-path)/FnFollow" "$app/Contents/MacOS/FnFollow"
codesign --sign - --force --identifier "$label" "$app"

cat > "$agent" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$label</string>
	<key>ProgramArguments</key>
	<array>
		<string>$app/Contents/MacOS/FnFollow</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
	<key>ProcessType</key>
	<string>Interactive</string>
</dict>
</plist>
EOF

launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$agent"
echo "FnFollow installed and running. Logs: log stream --predicate 'subsystem == \"local.fn-follow\"'"
