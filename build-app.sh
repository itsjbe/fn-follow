#!/bin/zsh
# Builds FnFollow.app, universal (Apple silicon and Intel), into OUTPUT_DIR and signs it.
# install.sh and make-dmg.sh both use it, so the app is assembled in one place.
#
# Signing: FNFOLLOW_SIGN_IDENTITY if set, else the keychain identity "FnFollow Local Signing" if
# present (a self-signed code-signing certificate; see README), else ad hoc. With a fixed identity
# macOS keeps the Input Monitoring permission across rebuilds. An ad-hoc signature makes every
# rebuild a new app: switch FnFollow off and on again in Privacy & Security > Input Monitoring.
set -euo pipefail

here=${0:A:h}
out=${1:?usage: build-app.sh OUTPUT_DIR}
label=local.fn-follow
arch_flags=(--arch arm64 --arch x86_64)

swift build -c release --package-path "$here" $arch_flags
binary="$(swift build -c release --package-path "$here" $arch_flags --show-bin-path)/FnFollow"

app="$out/FnFollow.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$here/Support/Info.plist" "$app/Contents/Info.plist"
cp "$binary" "$app/Contents/MacOS/FnFollow"

identity=${FNFOLLOW_SIGN_IDENTITY:-}
if [[ -z $identity ]] && security find-identity -p codesigning | grep -q '"FnFollow Local Signing"'; then
  identity="FnFollow Local Signing"
fi
codesign --sign "${identity:--}" --force --identifier "$label" --timestamp=none "$app"
echo "Built $app, signed with: ${identity:-ad hoc}"
