#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
stage="$(mktemp -d "$TMPDIR/vanta-tests.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
fixture=Tests/AgentChecks.swift
if [[ "${1:-}" == "--benchmark" ]]; then fixture=Tests/Benchmark.swift; fi
cat Vanta.swift "$fixture" > "$stage/Vanta.swift"
swiftc -D VANTA_TESTS -parse-as-library -module-cache-path "$TMPDIR/vanta-swift-cache-$(uname -m)" -swift-version 5 -target "$(uname -m)-apple-macos14.0" Tests/GroundingChecks.swift Tests/PrismChecks.swift Tests/ProviderChecks.swift Tests/ScreenChecks.swift Grounding.swift ActionEngine.swift Prism.swift ModelHub.swift SessionInterfaces.swift ScreenState.swift VisualUnderstanding.swift AccessibilityEngine.swift ScreenEngine.swift Observation.swift AgentSession.swift "$stage/Vanta.swift" VantaUpdater.swift -o "$stage/AgentTests"
"$stage/AgentTests"
