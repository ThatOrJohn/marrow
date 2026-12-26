#!/bin/bash
# Builds build/Marrow.app, and build/Marrow-VERSION.zip to share.
#
#   tools/make_app.sh                   signed for this Mac only: others are warned the first time
#   SIGN="Developer ID Application: NAME (TEAM)" NOTARY=PROFILE tools/make_app.sh
#                                       signed and notarized by Apple, with a login that was saved by
#                                       `xcrun notarytool store-credentials PROFILE`
set -euo pipefail
cd "$(dirname "$0")/.."

out=build
suffix=
if [ -n "$(git status --porcelain)" ]; then
  out=build/preview
  suffix=" (local edits)"
fi
app="$out/Marrow.app"
rm -rf "$app" "$out/Marrow.iconset"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Licenses"

blood build app.home.main --release -o "$app/Contents/MacOS/Marrow" &
building=$!
swift tools/icon.swift "$out/Marrow.iconset"
iconutil -c icns "$out/Marrow.iconset" -o "$app/Contents/Resources/Marrow.icns"
rm -rf "$out/Marrow.iconset"
wait $building

cp tools/Info.plist "$app/Contents/Info.plist"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")

# Blood's own code ends up in the program, so its license and notices have to come along.
wanted=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' workspace.blood)
for home in "$HOME/.blood/toolchains/v$wanted" "$(dirname "$(realpath "$(command -v blood)")")"; do
  [ -f "$home/THIRD-PARTY-NOTICES.md" ] && break
done
cp LICENSE "$app/Contents/Resources/Licenses/Marrow.txt"
cp "$home/LICENSE" "$app/Contents/Resources/Licenses/Blood.txt"
cp "$home/THIRD-PARTY-NOTICES.md" "$home/UNICODE-LICENSE.txt" "$app/Contents/Resources/Licenses/"
echo "Marrow $version, built from https://github.com/ThatOrJohn/marrow at $(git rev-parse HEAD)$suffix" >"$app/Contents/Resources/Licenses/Source.txt"

if [ -n "${SIGN:-}" ]; then stamp=--timestamp; else stamp=--timestamp=none; fi
codesign --force --options runtime $stamp --entitlements tools/entitlements.plist --sign "${SIGN:--}" "$app"
codesign --verify --strict "$app"

zip="$out/Marrow-$version.zip"
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
if [ -n "${NOTARY:-}" ]; then
  xcrun notarytool submit "$zip" --keychain-profile "$NOTARY" --wait
  # With the ticket attached, the app opens without a warning even offline.
  xcrun stapler staple "$app"
  spctl --assess --type execute --verbose "$app"
  rm -f "$zip"
  ditto -c -k --keepParent "$app" "$zip"
fi
echo "$zip"
shasum -a 256 "$zip"
