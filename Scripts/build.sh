#!/bin/bash
# Builds and signs build/Vaka.app.
set -euo pipefail
cd "$(dirname "$0")/.."

app=build/Vaka.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"

swift build -c release
cp "$(swift build -c release --show-bin-path)/Vaka" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"

swiftc Sources/Vaka/Rune.swift Scripts/make-icon/main.swift -o build/make-icon
build/make-icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"

codesign --force --options runtime --entitlements Resources/Vaka.entitlements \
    --sign "${SIGN_IDENTITY:-Apple Development}" "$app"
echo "Built $app"
