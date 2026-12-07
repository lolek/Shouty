#!/bin/bash
# Double-click to build Shouty.app (universal: Apple Silicon + Intel).
# Requires only the Xcode Command Line Tools (xcode-select --install).
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Shouty.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "Compiling…"
swiftc -O -parse-as-library -target arm64-apple-macos13.0  -o build/Shouty-arm64  Sources/*.swift
swiftc -O -parse-as-library -target x86_64-apple-macos13.0 -o build/Shouty-x86_64 Sources/*.swift
lipo -create build/Shouty-arm64 build/Shouty-x86_64 -output "$APP/Contents/MacOS/Shouty"
rm build/Shouty-arm64 build/Shouty-x86_64

cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp -R Resources/Sounds "$APP/Contents/Resources/Sounds"
codesign --force --sign - "$APP"

echo
echo "Done: $(pwd)/$APP"
echo "Move Shouty.app to Applications and launch it."
open build
