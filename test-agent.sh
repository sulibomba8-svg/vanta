#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
stage="$(mktemp -d "$TMPDIR/vanta-tests.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
cat Vanta.swift Tests/AgentChecks.swift > "$stage/Vanta.swift"
swiftc -D VANTA_TESTS -parse-as-library -module-cache-path "$TMPDIR/vanta-swift-cache-$(uname -m)" -swift-version 5 -target "$(uname -m)-apple-macos14.0" AgentSession.swift "$stage/Vanta.swift" VantaUpdater.swift -o "$stage/AgentTests"
"$stage/AgentTests"
