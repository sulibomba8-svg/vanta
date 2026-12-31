# Vanta 2.8 validation

## Local release checks

The final Intel run of `bash test-agent.sh` on macOS 26.7.3 returned 157 passes, zero failed assertions and two explicit skips. Local Vision OCR was unavailable and the process lacked an accessible external foreground app. The Intel package passed its self-test and update-package verification. The local icon build used the PNG-backed ICNS fallback. Check the [release jobs](https://github.com/sulibomba8-svg/vanta/actions) for both architecture builds and separate runner results. A cross-build does not establish Apple Silicon runtime behavior.

## Same-host comparison

Baseline v2.7 at c534bd8886bad35ae0cd72c9a9e262b93d5611ba. [Release fixture](Tests/ReleaseBenchmark.swift) · [Reproduction](CONTRIBUTING.md#release-benchmarks) · [Raw timings](PERFORMANCE-2.8.json) · [Resource samples](RESOURCES-2.8.json)

Production launch and full interface layout ran in alternating pairs. Both replacement harnesses used the same fixture and flags with three groups of ten simulated instructions per version and a 10 ms polling interval. No provider request or external desktop input is part of this measurement. A separate run of `python3 Tests/ResourceProbe.py /path/to/v27 /path/to/v28` alternated five pairs per workload. CPU is process CPU time divided by elapsed time. Peak RSS uses wait4 in decimal MB. P95 uses nearest rank, so the maximum dominates small samples. This session had no attached display.

| Test | n each | Median 2.7 → 2.8 | p95 2.7 → 2.8 |
|---|---:|---:|---:|
| startup (ms) | 9 | 191.74 → 195.93 | 237.01 → 642.77 |
| layout (ms) | 9 | 1671.90 → 1716.04 | 1723.34 → 2111.66 |
| replacement (ms) | 30 | 13.97 → 16.40 | 123.96 → 124.57 |
| startup CPU (%) | 5 | 100.13 → 100.27 | 101.12 → 101.09 |
| startup peak RSS (MB) | 5 | 24.12 → 24.05 | 24.15 → 24.12 |
| layout CPU (%) | 5 | 98.74 → 100.61 | 100.88 → 100.92 |
| layout peak RSS (MB) | 5 | 67.42 → 68.14 | 67.56 → 68.44 |

All three first-run medians regressed. The first candidate startup took 643 ms and the second layout took 2,112 ms. Median peak layout RSS grew by 0.72 MB. These workloads cannot isolate the cause. The replacement fixture polls in 10 ms intervals and the first replacement in each batch includes extra initialization. It does not exercise control binding.

### Repeat and combined results

The [second series](PERFORMANCE-2.8-repeat.json) used the same executables and harnesses after the resource run. Both series are included in the pooled analysis, including cold starts. Values are milliseconds. Positive median changes mean slower results.

| Series | Test | n each | Median 2.7 → 2.8 | Change | p95 2.7 → 2.8 |
|---|---|---:|---:|---:|---:|
| Repeat | startup | 15 | 194.44 → 191.94 | -1.3% | 254.37 → 199.84 |
| Repeat | layout | 15 | 1651.02 → 1675.37 | +1.5% | 2134.15 → 1711.32 |
| Repeat | replacement | 60 | 17.48 → 17.54 | +0.3% | 122.83 → 122.18 |
| Combined | startup | 24 | 193.85 → 192.31 | -0.8% | 237.01 → 355.19 |
| Combined | layout | 24 | 1657.08 → 1684.64 | +1.7% | 1723.34 → 1723.50 |
| Combined | replacement | 90 | 16.68 → 17.18 | +3.0% | 123.82 → 123.00 |

## Interaction measurements

- Local lookup median/p95 0.00436/0.00441 ms. Native map and reference binding 0.030/0.031 ms. Both use 101 batch averages of 100 small fixture operations with zero mismatches in 10,100 attempts each. These are repeated deterministic examples. They do not estimate accuracy across apps.
- Prism submission 0.302/0.315 ms median/p95. Through AppKit displayIfNeeded 0.330/0.343 ms for 128 samples. This excludes compositor and monitor latency.
- [Control checks](Tests/GroundingChecks.swift) exercise an actual AppKit panel using synthetic display bounds locally. A generated point hit the checkbox. A direct performClick changed its value, a field editor replaced a selected range, and a 30-point shift invalidated the target. The fixture creates records from local widget geometry. It does not send system input to an external app.
- The initial panel experiment required an attached display. The fixture now reports whether it used native or simulated screen bounds. This preserves the widget tests on headless hosts.

## Coverage and limits

| Area | Evidence | Still required |
|---|---|---|
| Perception | Role grouping, optional OCR match from a fixture, secure exclusions, expired or duplicate labels, layout changes and moved windows during concurrent reads | Live OCR accuracy, partial trees, browser and custom controls |
| Grounding | Negative display origins, scale transforms, overlap, hierarchy change and stale references | Actual mixed displays, display removal mid-click and full-screen windows |
| Verification | Toggle, selection, field focus, missing state and unknown outcomes | Slow dialogs, navigation, remote save completion and text entry in multiple external apps |
| Takeover | 10,000 synthetic interruptions, pending approval invalidation, pause, resume, stop and late result rejection | Physical mouse/keyboard takeover and noisy speech while a real request is pending |
| Live frames | Session reuse, late frames, timeout, cleanup, identical-image reuse guards and pressure events | Hour-long capture, memory growth, GPU and thermal load, sleep and wake |
| Voice and HUD | Silence gate, partial speech, read-only replay, collapse, restore and cleanup | Real language packs, microphone disconnect, echo, live transcription and audio latency |
| Models | Fixture JSON and SSE, queued and rate-limit errors, NIM allowlist and cache bypass prevention | Authorized service availability, billing, context estimates, first-token and end-to-end task latency |
| Packaging | Intel local validation and separate CI builds | Real upgrades with retained permissions on both processor families, signing and notarization |

## Next acceptance run

Use disposable local documents and a test account. In Finder, change selection while approval is open. In TextEdit, replace selected text and verify the exact result. In Safari, test two identically labeled form controls and insert a modal before acceptance. In Settings, inspect a harmless control without changing privacy grants. Repeat at two display scales and interrupt by voice, typing and pointer movement. Record correct targets, rejected valid requests, unintended inputs, missed cancellations, recovery and median/p95 from instruction to verified effect. Stop on any unintended input.

Ready for supervised recovery development. Broader unattended execution still needs that matrix, extended sessions and live provider measurements. No claim of instant cloud replies, cross-app success rate or continuous remote audio/video.
