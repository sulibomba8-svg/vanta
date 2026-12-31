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

## Engineering results for source 928a91e

**Hold publication.** The full interface median increased by 2.0%. Each median must improve by at least 2%. The 2.4 exemption expired. The next optimization target is Settings construction and tab navigation, followed by another full interleaved run. Keep the current public download on 2.4.

### Latency

Same Intel Mac, macOS 26.7.3, Swift 5 mode, macOS 14 deployment target. Alternating order, no concurrent builds. Startup and full layout used optimized executables extracted from the packages and copied outside the app bundles. Both dispatch executables used the same unmodified release fixture with a simulated provider and a 10 ms polling interval. No network, inference, or actual action latency was measured. The small dispatch difference needs replication. The reported P95 is the maximum for nine samples.

| Test | n per version | Median ms, 2.4 → 2.5 | P95 ms, 2.4 → 2.5 | Median change |
| --- | ---: | ---: | ---: | ---: |
| Initial interface | 9 | 445.37 → 228.57 | 653.19 → 350.87 | 48.7% faster |
| Full interface | 9 | 1534.42 → 1564.87 | 1608.73 → 1890.19 | 2.0% slower |
| Replacement dispatch | 30 | 13.83 → 13.42 | 138.54 → 129.55 | 3.0% faster |

No failed timed samples in the completed gate (0/48 per version). [Raw comparison](PERFORMANCE-2.5.json). A separate deterministic two-element fixture returned the expected result in 10,100/10,100 lookups. Median 0.00472 ms and P95 0.00553 ms across 101 averages of 100 calls. These figures exclude AX retrieval. One paired reuse fixture produced one cache hit in one eligible lookup. Production hit rates remain unknown.

### Process resource medians

| Workload | CPU seconds, 2.4 → 2.5 | CPU %, 2.4 → 2.5 | Peak MB, 2.4 → 2.5 |
| --- | ---: | ---: | ---: |
| Startup | 0.418 → 0.172 | 95.2 → 98.9 | 26.19 → 23.90 |
| Full interface | 1.675 → 1.637 | 100.0 → 100.0 | 59.84 → 60.66 |

[Separate raw resource runs](RESOURCES-2.5.json). Five pairs per workload, all completed. The small layout memory increase warrants follow-up. The dedicated latency run determines the gate.

### Verification and unresolved risks

Both architecture packages built. Intel native self-test, signature and updater archive checks passed. Apple Silicon was cross-compiled only. The local suite passed 77 named checks. The local Vision backend and live AX sample were unavailable. [GitHub Intel validation](https://github.com/sulibomba8-svg/vanta/actions/runs/52808730190/job/163464663959) passed 79 checks including rendered Vision text and retaining an unaffected region, and reported a two-node live AX sample. This small sample does not establish cross-app accuracy. Simulated checks include coalescing, cancellation, display geometry, stale and disabled controls, ambiguous matches, toggle evidence, picker masking and stream recovery.

On this restricted Mac, a paired startup attempt inside the extracted bundles aborted for both versions in macOS RegisterApplication before the UI test. Earlier packaged 2.4 attempts also aborted. Standalone results do not establish installed startup. CI now tests the bundled executable separately. Screen Recording preflight returned 77. No live screen capture, sustained idle/stream cost, live takeover, external app manipulation, real permission transitions, Apple Silicon launch, microphone or paid provider test was performed. The manual device checklist remains open. Before 2.6, test frame freshness and accuracy on authorized displays while switching apps and measure idle resource use.
