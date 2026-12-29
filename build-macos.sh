#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p dist
stage="$(mktemp -d "${TMPDIR:-/tmp}/vanta-build.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
bundle="$stage/Vanta.app"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
iconset="$stage/VantaIcon.iconset"
mkdir -p "$iconset"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" Assets/VantaIcon.png --out "$iconset/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" Assets/VantaIcon.png --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$iconset" -o "$bundle/Contents/Resources/VantaIcon.icns"
cp Info.plist "$bundle/Contents/Info.plist"
swiftc -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/vanta-swift-cache" -swift-version 5 -target "$(uname -m)-apple-macos14.0" -O Vanta.swift -o "$bundle/Contents/MacOS/Vanta"
signing_identity="${VANTA_CODESIGN_IDENTITY:--}"
codesign --force --sign "$signing_identity" "$bundle"
codesign --verify --strict "$bundle"
"$bundle/Contents/MacOS/Vanta" --self-test
ditto -c -k --noextattr --keepParent "$bundle" "dist/Vanta-$version-$(uname -m).zip"

