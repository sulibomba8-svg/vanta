# Vanta 2.3 testing

## Native checks

- Intel package: compiled, signed, self-test and package verification passed.
- Apple Silicon package: cross-compiled and signature/architecture verified; runtime test still needed on Apple Silicon.
- Agent integration: existing tests plus deferred startup, JSON request serialization and cancellation, image data-URL round trip. Tests use synthetic provider replies and image fixtures.
- Full layout checks remain intact: island controls, expanded panel, floating reply, all themes and Settings navigation, pause and cancellation, native app discovery.
- No live provider key was used. Actual model first token, microphone accuracy, screen capture and desktop action timings remain unmeasured.

## Repeated timings

Local Intel Mac, optimized executables, fresh process for each sample, same machine, seven interleaved runs of each case. Elapsed wall-clock seconds including process setup. Quantiles are nearest-rank (P90/P95 are both the maximum with seven samples). All 21 invocations succeeded.

| Test | Median | P90 | P95 | Success |
|---|---:|---:|---:|---:|
| 2.2 complete layout | 1.907 | 2.149 | 2.149 | 7/7 |
| 2.3 complete layout | 1.894 | 2.129 | 2.129 | 7/7 |
| 2.3 initial island first-paint smoke | 0.711 | 0.958 | 0.958 | 7/7 |

Raw samples:

- 2.2 layout: 1.444, 1.753, 2.149, 2.026, 1.864, 1.907, 1.914.
- 2.3 layout: 1.508, 1.876, 2.129, 1.926, 1.894, 1.921, 1.847.
- 2.3 first paint: 0.605, 0.798, 0.958, 0.694, 0.757, 0.711, 0.710.

An earlier independent five-run 2.2 baseline was 1.61 s median; variable host load matters. The tiny difference in the seven-run full-layout medians does not establish a material improvement. The first-paint test lays out and displays the normal compact island but excludes Keychain access, permission prompts, model network traffic and first-time Settings construction. It is new in 2.3 and has no comparable 2.2 first-paint measurement. It does **not** meet the separate full-layout 0.5–0.7 s goal.

Run `bash test-agent.sh`, `bash test-agent.sh --benchmark`, `bash build-macos.sh`, and the extracted executable's `--layout-test` and `--startup-test` on a graphical Mac session. The dispatch benchmark uses a synthetic transport, not a real model or actual desktop actions.

## Simulated replacement dispatch

The 2.3 synthetic replacement benchmark completed 10/10 dispatches: 16.1 ms median, 28.1 ms P90, 166.7 ms P95; peak process RSS 62.4 MB. The older three-trial 2.2 fixture had 17.7 ms median, 210.3 ms maximum and 62.6 MB peak RSS. These different small sample sizes cannot establish a reliable speedup. The measurement is local task replacement to fixture transport invocation, not first token, network latency or a real desktop action.

## Manual validation still needed

Test real screen permissions, display picker recovery, actual speech interruption, full/partial provider streams, desktop verification, and in-app updates on both architectures. Ad-hoc builds cannot guarantee macOS will remember permissions across updates. No continuous audio/video upload or accessibility-only desktop automation is introduced in this release.
