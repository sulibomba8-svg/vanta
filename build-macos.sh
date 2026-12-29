#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p dist
stage="$(mktemp -d "${TMPDIR:-/tmp}/vanta-build.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
bundle="$stage/Vanta.app"
mkdir -p "$bundle/Contents/MacOS"
cp Info.plist "$bundle/Contents/Info.plist"
swiftc -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/vanta-swift-cache" -swift-version 5 -target "$(uname -m)-apple-macos14.0" -O Vanta.swift -o "$bundle/Contents/MacOS/Vanta"
codesign --force --sign - "$bundle"
hdiutil create -ov -volname Vanta -srcfolder "$bundle" -format UDZO "dist/Vanta-$(uname -m).dmg"
