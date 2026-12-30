# Vanta 2.4 — Persistent Screen Engine and Performance Foundation

Public update. Live ScreenEngine remains opt-in while real device capture is being validated. The owner approved a one-time exception to publish despite a full-layout regression. Startup and simulated replacement dispatch improved; subsequent releases must pass all three performance checks.

- Optional persistent ScreenCaptureKit session for globally authorized display capture. Enable in Vision; 4, 8 or 12 fps. The first capture initializes the session, subsequent observations reuse it.
- A single newest-frame slot, fresh host-clock timestamps, bounded ScreenCaptureKit queue, adaptive sparse change probe, and image conversion only when requested. An explicit idle frame can confirm the most recent valid pixels; blank or suspended frames invalidate them.
- Original screenshot and scoped display-picker capture remain available. Failure or timeout uses on-demand fallback. Display changes, sleep, session inactivity and memory pressure invalidate the live stream; memory-pressure recovery cools down for 30 seconds. No continuous model uploads.
- Bounded native Accessibility focused-role/window/modal/control hints gathered off the UI thread in parallel with image capture; exact focused-control role questions can avoid a model call when hybrid context is enabled. General computer control retains visual verification.
- Local capture, processing and native metadata timing summaries and stream counters. Updated live status and Settings controls.
- New test fixtures for buffer overload, freshness, restart, timeout, fallback, cancellation and regression behavior.
- Lighter initial interface construction, deferred expanded panel and reply popup, linear Settings layout, cached controls and reduced repeated popup operations.
- Mandatory same-machine performance comparison for future public updates: initial interface, full layout, and simulated replacement dispatch.

Existing providers, speech, trusted mode policy, updater, settings, native application commands and desktop action checks remain. See [testing and limitations](TESTING-2.4.md) and [architecture roadmap](ROADMAP.md). No bundle identity changes.

## Performance comparison (same Intel Mac)

| Metric | 2.3 median | 2.4 median | Change |
|---|---:|---:|---:|
| Startup | 857.22 ms | 655.88 ms | 23.5% faster |
| Full layout | 2166.83 ms | 2233.52 ms | 3.1% slower |
| Simulated replacement | 21.94 ms | 18.49 ms | 15.7% faster |

Raw samples: [PERFORMANCE-2.4.json](PERFORMANCE-2.4.json). The complete layout gate failed; the maintainer explicitly authorized this release. 57 automated checks, Intel self-test/update verification and arm64 cross-build passed. Live screen permissions prevented device measurements; no actual capture or provider speed claim is made.
