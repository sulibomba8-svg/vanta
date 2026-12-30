#!/bin/bash
# Build either version against the exact same release comparison fixture.
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
source_dir="$(cd "$1" && pwd)"
output="$2"
stage="$(mktemp -d "${TMPDIR:-/tmp}/vanta-release-bench.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
cat "$source_dir/Vanta.swift" "$root/Tests/ReleaseBenchmark.swift" > "$stage/Vanta.swift"
sources=()
for path in "$source_dir"/*.swift; do
  [[ "$(basename "$path")" == Vanta.swift ]] || sources+=("$path")
done
swiftc -D VANTA_TESTS -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/vanta-swift-cache-$(uname -m)" -swift-version 5 -target "$(uname -m)-apple-macos14.0" "${sources[@]}" "$stage/Vanta.swift" -o "$output"
