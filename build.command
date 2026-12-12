#!/bin/bash
# Double-click to build LolCaps.app (universal: Apple Silicon + Intel).
# Requires only the Xcode Command Line Tools (xcode-select --install).
set -euo pipefail
cd "$(dirname "$0")"

APP="build/LolCaps.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "Compiling…"
swiftc -O -parse-as-library -target arm64-apple-macos13.0  -o build/LolCaps-arm64  Sources/*.swift
swiftc -O -parse-as-library -target x86_64-apple-macos13.0 -o build/LolCaps-x86_64 Sources/*.swift
lipo -create build/LolCaps-arm64 build/LolCaps-x86_64 -output "$APP/Contents/MacOS/LolCaps"
rm build/LolCaps-arm64 build/LolCaps-x86_64

cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp -R Resources/Sounds "$APP/Contents/Resources/Sounds"
# Sign a copy outside the project: in an iCloud Drive folder macOS adds Finder metadata
# that codesign rejects ("resource fork, Finder information, or similar detritus").
STAGE="$(mktemp -d)"
ditto --norsrc --noextattr "$APP" "$STAGE/LolCaps.app"
codesign --force --sign - "$STAGE/LolCaps.app"
rm -rf "$APP"
ditto "$STAGE/LolCaps.app" "$APP"
rm -rf "$STAGE"

echo
echo "Done: $(pwd)/$APP"
echo "Move LolCaps.app to Applications and launch it."
open build
