#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p dist
stage="$(mktemp -d "${TMPDIR:-/tmp}/vanta-build.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
bundle="$stage/Vanta.app"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)"
arch="${VANTA_TARGET_ARCH:-$(uname -m)}"
case "$arch" in x86_64|arm64) ;; *) echo "Unsupported architecture: $arch"; exit 1;; esac
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
iconset="$stage/VantaIcon.iconset"
mkdir -p "$iconset"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" Assets/VantaIcon.png --out "$iconset/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" Assets/VantaIcon.png --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
icon="$bundle/Contents/Resources/VantaIcon.icns"
if ! iconutil -c icns "$iconset" -o "$icon"; then
  echo "iconutil unavailable; assembling standard PNG-backed ICNS."
  chunks="$stage/icon-chunks"
  : > "$chunks"
  for entry in "icp4:icon_16x16.png" "icp5:icon_32x32.png" "ic07:icon_128x128.png" "ic08:icon_256x256.png" "ic09:icon_512x512.png" "ic10:icon_512x512@2x.png"; do
    type="${entry%%:*}"
    png="$iconset/${entry#*:}"
    length=$(wc -c < "$png")
    printf '%s' "$type" >> "$chunks"
    printf '%08x' "$((length + 8))" | xxd -r -p >> "$chunks"
    cat "$png" >> "$chunks"
  done
  printf 'icns' > "$icon"
  length=$(wc -c < "$chunks")
  printf '%08x' "$((length + 8))" | xxd -r -p >> "$icon"
  cat "$chunks" >> "$icon"
fi
test -s "$icon"
cp Info.plist "$bundle/Contents/Info.plist"
swiftc -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/vanta-swift-cache-$arch" -swift-version 5 -target "$arch-apple-macos14.0" -O Grounding.swift ActionEngine.swift Prism.swift ModelHub.swift SessionInterfaces.swift ScreenState.swift VisualUnderstanding.swift AccessibilityEngine.swift ScreenEngine.swift Observation.swift AgentSession.swift Vanta.swift VantaUpdater.swift -o "$bundle/Contents/MacOS/Vanta"
signing_identity="${VANTA_CODESIGN_IDENTITY:--}"
codesign --force --sign "$signing_identity" "$bundle"
codesign --verify --strict "$bundle"
lipo "$bundle/Contents/MacOS/Vanta" -verify_arch "$arch"
if [[ "$arch" == "$(uname -m)" ]]; then
  "$bundle/Contents/MacOS/Vanta" --self-test
else
  echo "Cross-compiled $arch package; native runtime test deferred."
fi
ditto -c -k --noextattr --keepParent "$bundle" "dist/Vanta-$version-$arch.zip"


if [[ "$arch" == "$(uname -m)" ]]; then
  "$bundle/Contents/MacOS/Vanta" --verify-update-package "dist/Vanta-$version-$arch.zip" "$version"
fi
