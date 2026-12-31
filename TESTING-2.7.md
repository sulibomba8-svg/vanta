# Vanta 2.7 validation

## What ran

On an Intel Mac with macOS 26.7.3, run `bash test-agent.sh`. The local run passed 127 checks. A second run including the additional HUD and trace integration tests passed all 133 checks. A real AppKit HUD collapsed and expanded, showed read-only replay without another model request and cancelled playback on shutdown. The local Vision OCR runtime and live external Accessibility observation were unavailable. Check the [GitHub jobs](https://github.com/sulibomba8-svg/vanta/actions) for the separate runner results. Use `bash build-macos.sh` with VANTA_TARGET_ARCH set to x86_64 or arm64. The matching Intel package runs self-test and update-package verification. A cross-build cannot establish Apple Silicon runtime behavior.

## Paired measurements

Use the [unchanged release fixture](Tests/ReleaseBenchmark.swift) and [reproduction steps](CONTRIBUTING.md#release-benchmarks) with baseline v2.6 at 7ca26e4fd107abedd32560e7d6dd318733f4057b. Alternate optimized executable order for each matched pair on one host. The simulated replacement harness measures 3 × 10 instructions per version with a 10 ms polling interval. No remote inference or physical input is included. Run `python3 Tests/ResourceProbe.py /path/to/v26 /path/to/v27` separately. [Timings](PERFORMANCE-2.7.json) · [Resources](RESOURCES-2.7.json)

| Test | n each | Median 2.6 → 2.7 | p95 2.6 → 2.7 |
|---|---:|---:|---:|
| startup (ms) | 9 | 284.28 → 286.02 | 385.81 → 818.34 |
| layout (ms) | 9 | 2377.15 → 2359.92 | 2413.79 → 2581.64 |
| replacement (ms) | 30 | 16.30 → 15.77 | 174.06 → 167.58 |
| startup CPU (%) | 5 | 100.33 → 99.92 | 100.75 → 100.60 |
| startup peak RSS (MB) | 5 | 24.04 → 24.17 | 24.12 → 24.22 |
| layout CPU (%) | 5 | 97.17 → 99.82 | 100.39 → 100.11 |
| layout peak RSS (MB) | 5 | 63.93 → 64.79 | 64.08 → 64.93 |

Zero failed benchmark runs. Median time changes against 2.6 were startup +0.6%, layout -0.7%, replacement -3.3%. Positive values mean slower results.

The first candidate startup took 818.34 ms. The other eight took 281–292 ms rounded. The full layout p95 also regressed. No sample was discarded. Profile cold starts and repeat on Apple Silicon before treating the small median differences as durable gains.

Resource samples are independent of the latency trials. CPU is process CPU seconds over wall time. Peak memory is maximum resident size in decimal MB. P95 uses nearest rank and equals the slowest sample for n=5 and n=9. These are short runs, not evidence of idle or sustained live-session cost.

## Prism and subsystem checks

| Area | Evidence | Remaining acceptance |
|---|---|---|
| Cursor | 128 synthetic alternating point updates on a real AppKit panel. Submission median 0.457 ms, p95 0.742 ms. Through displayIfNeeded median 0.496 ms, p95 0.832 ms. A second run measured 0.413/0.568 ms for submission and 0.449/0.614 ms through displayIfNeeded. Pointer remained stationary. Panel could not become key or main and ignored mouse events. | Not display scanout or GPU frame pacing. Test actual Retina and mixed-scale displays, hot-plug, Spaces and full-screen apps. |
| Actions | Phase guards, stale trace rejection, cancellation, nil event rejection, invalid key coordinates, simulated replacement, pause and resume. 10,000 interruptions retained 48 transitions and zero after opting out. | Verify external AX effects, takeover while typing, monitor latency and actual app focus on a disposable desktop. No input replay or drag support. |
| Screen | 10,000-frame overload, duplicate and stale rejection, idle confirmation, target replacement, masks, region changes, timeout and recovery fixtures. 10,100 local lookup hits, zero misses. Median and p95 batch averages 0.00663 and 0.01158 ms. | Verify authorized display capture, blanking, OCR and extended capture cost on hardware. |
| Audio | Meter backlog, silence decisions, stalled partial rejection, interruption, timing alignment and speech lead fixtures. | Measure real onset to transcript, speech overlap, noise, device changes and reconnect. No live translation test. |
| Model Hub | Ten separate profile fixtures exercised JSON and SSE. Includes malformed stream, 429, 401, 402, 403, timeout policy, fallback restrictions, synthetic budget and metadata checks. | No live accounts, paid traffic or real provider success rates. Validate pinned models, cost, availability and network failure with authorized test keys. |
| Diagnostics | Settings → Performance reports routing, scheduling, speech onset, action, verification, cancellation cleanup and Prism submission samples. Model Hub shows first content and total response statistics. | No substitute for user-to-effect latency, physical takeover, cold network timing, long-running memory growth or GPU profiling. |

## Manual device procedure

1. Install one copy in Applications and verify the update path. Exercise permission denial and recovery, picker sharing, global capture, sleep and display changes.
2. With a disposable document, show the HUD and enable Focus. Compare a proposed control with its actual bounds. Move the window before approval. No input should be delivered to a new target.
3. Test exact-value typing and a toggle. Check that a generic screen change stays unverified. Interrupt during planning, review, typing and verification. Try resuming after a display change.
4. Verify that replay makes no changes. Disable retention and stop the session. Check for remaining overlays and capture indicators.
5. Repeat on both processor families and measure a sustained live session with microphone, network interruption, application switching and memory pressure. Log only timing and outcome data.
