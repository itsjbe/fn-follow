#!/bin/zsh
# Builds dist/FnFollow-<version>.dmg: FnFollow.app and a link to /Applications to drag it onto.
# The version comes from CFBundleShortVersionString in Support/Info.plist.
set -euo pipefail

here=${0:A:h}
version=$(plutil -extract CFBundleShortVersionString raw "$here/Support/Info.plist")
staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT

"$here/build-app.sh" "$staging"
ln -s /Applications "$staging/Applications"

mkdir -p "$here/dist"
dmg="$here/dist/FnFollow-$version.dmg"
hdiutil create -volname "FnFollow $version" -srcfolder "$staging" -fs HFS+ -format UDZO -ov "$dmg"
echo "Built $dmg"
