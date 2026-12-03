#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/BreezePic.app"
ICONSET="$ROOT/build/AppIcon.iconset"
BUILD_ONLY=false
if [[ "${1:-}" == "--build-only" ]]; then
    BUILD_ONLY=true
    shift
fi

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ICONSET"
xcrun swiftc -swift-version 5 -target "$(uname -m)-apple-macos14.0" \
    "$ROOT"/BreezePic/*.swift -o "$APP/Contents/MacOS/BreezePic"

cp "$ROOT/BreezePic/Info.plist" "$APP/Contents/Info.plist"
plutil -replace CFBundleDevelopmentRegion -string en "$APP/Contents/Info.plist"
plutil -replace CFBundleExecutable -string BreezePic "$APP/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string com.ogawaaya.BreezePic "$APP/Contents/Info.plist"
plutil -replace CFBundleName -string BreezePic "$APP/Contents/Info.plist"
plutil -replace LSMinimumSystemVersion -string 14.0 "$APP/Contents/Info.plist"

for size in 16 32 128 256 512; do
    cp "$ROOT/BreezePic/Assets.xcassets/AppIcon.appiconset/BreezePicIcon-$size.png" "$ICONSET/icon_${size}x${size}.png"
    cp "$ROOT/BreezePic/Assets.xcassets/AppIcon.appiconset/BreezePicIcon-$size@2x.png" "$ICONSET/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - --entitlements "$ROOT/BreezePic/BreezePic.entitlements" "$APP"
printf 'Built %s\n' "$APP"

if [[ "$BUILD_ONLY" == false ]]; then
    open -n -a "$APP" "$@"
fi
