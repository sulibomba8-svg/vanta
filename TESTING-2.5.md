# Vanta 2.5 validation

**Under validation.** Public downloads remain on 2.4. A successful build alone does not authorize a release.

## Reproduction

On a logged-in graphical Mac with macOS 14 or later and Apple Swift tools, run `bash test-agent.sh`. It compiles the app against Tests/AgentChecks.swift and Tests/ScreenChecks.swift. Check the log for SKIP entries. No live provider credentials are needed. Use `VANTA_TARGET_ARCH=x86_64 bash build-macos.sh` and repeat with arm64. Only the matching host architecture runs package verification and self-tests. Use a matching Mac for the other runtime.

Use [the performance gate procedure](CONTRIBUTING.md#mandatory-speed-gate-for-public-releases) against tag v2.4 at 2d36a0ce6a93a7797b19a4120842afad3196feed. Keep the fixture unchanged. For comparable executable tests, copy both optimized Contents/MacOS/Vanta files outside the bundles, with distinct names. Run `python3 Tests/ResourceProbe.py /path/to/v24 /path/to/v25` separately for five alternating pairs per interface test. CPU percentage is process CPU seconds divided by elapsed seconds, so multicore work may exceed 100%. Peak memory is process max RSS in decimal MB. These short runs do not establish idle or sustained capture cost.

## Device acceptance

1. On a non-private test desktop, deny access, activate the eye, verify recovery and select one display. Switch displays, resize and revoke permission. No stale response or queued input should survive.
2. With global recording access, run the extracted binary with `--screen-engine-probe` and record latency, fallback count and frame age. Exit 77 means unavailable. Test sleep/wake, idle, rapid updates and memory pressure. Measure idle and active CPU and memory in Activity Monitor.
3. With Accessibility and native context enabled, compare a known window, focus, labelled controls, disabled controls and duplicated labels. Use a canvas fixture to exercise OCR. Replace text across a band edge. Check accuracy manually. Test typed text only in a disposable document.
4. Move the target before approval, switch apps, speak an interruption and stop during each phase. Verify rejection, no repeated event and no automatic approval. Confirm a toggle transition and a failed toggle separately.
5. On both processor families, launch the actual app, test update, on-device speech, microphone, a configured provider, network loss and recovery. Never attach private content or credentials to test logs.
