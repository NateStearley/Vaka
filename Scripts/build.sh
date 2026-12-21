#!/bin/bash
# Builds build/Vaka.app and signs it.
# Set SIGN_IDENTITY to choose a certificate; otherwise the first usable one is taken.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -z "${SIGN_IDENTITY:-}" ]]; then
    identities=$(security find-identity -v -p codesigning)
    for kind in "Developer ID Application" "Apple Development"; do
        SIGN_IDENTITY=$(grep "\"$kind" <<<"$identities" | head -1 | awk '{print $2}' || true)
        [[ -n "$SIGN_IDENTITY" ]] && break
    done
fi
if [[ -z "$SIGN_IDENTITY" ]]; then
    echo "warning: no signing certificate found. Everything works except staying awake with the lid closed." >&2
    SIGN_IDENTITY="-"
fi

swift build -c release
bin=$(swift build -c release --show-bin-path)
app=build/Vaka.app

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Library/LaunchDaemons"
cp "$bin/Vaka" "$bin/VakaHelper" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/dev.vaka.helper.plist "$app/Contents/Library/LaunchDaemons/"

swiftc Sources/Vaka/Rune.swift Scripts/make-icon/main.swift -o build/make-icon
build/make-icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
cp build/AppIcon.icns "$app/Contents/Resources/"

codesign --force --options runtime -i dev.vaka.helper -s "$SIGN_IDENTITY" "$app/Contents/MacOS/VakaHelper"
codesign --force --options runtime -s "$SIGN_IDENTITY" "$app"
codesign --verify --strict --deep "$app"
echo "Built $app"
