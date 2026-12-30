# Vanta 2.1 validation

Run `bash test-agent.sh` for the integration checks and `bash test-agent.sh --benchmark` for the replacement benchmark. Run `bash build-macos.sh` on a Mac with Command Line Tools. Extract the matching ZIP and run the executable with `--layout-test` in a graphical session.

## Intel Mac measurements

The test starts a 1.8 second simulated provider call and submits a new command once the old request reaches the fixture. It polls every 10 ms until the replacement reaches that same fixture. The same Swift benchmark ran against both versions. To reproduce on 2.0, use the 2.1 test script and Benchmark.swift alongside the 2.0 sources.

| Measurement | 2.0 | 2.1 |
| --- | ---: | ---: |
| Replacement dispatch, three runs in ms | 2007, 1828, 1835 | 207, 16, 18 |
| Peak resident memory at last sample | 67.5 MB | 66.0 MB |
| Cumulative process CPU time including test setup | 2.61 s | 2.82 s |
| Optimized layout test, three runs in seconds | 2.75, 2.48, 2.89 | 2.27, 2.07, 2.11 |

Small samples, warm-up and machine load affect these results. The layout smoke test exercises different controls in each version. The CPU sample rose and does not establish steady-state CPU usage. These numbers measure local behavior only. Provider generation, microphone recognition and actual time to desktop effects are separate.

## What to check on a device

- Replace a slow task, replace an approval, pause and resume, then send 25 rapid requests. Only the latest should proceed. Previously posted input remains. Ask “Meanwhile, what is 3 + 4?” and inspect the independent answer in Agent.
- Test short and long utterances, repeated commands, natural pauses, noisy rooms, device disconnection and reconnect. Watch the dot, preview and Performance timeline. Input level is an estimate and noise can trigger it. Use push to talk if needed.
- Test a disposable document with Trusted Mode off. Switch focus or open a dialog before approving. Check that changed targets stop the action. A visual change alone does not verify a click. Try network loss and retry with a new command.
- Compare first transcript, detected audio to commit, dispatch and observed effects on actual Macs. Test screen authorization after relaunch and display changes. Inspect the preview in light and dark themes with Reduce Motion enabled.

Native Intel self-tests, layout, update package verification, 17 fixture checks and both architecture builds passed locally. Live provider outages, physical audio, real desktop input, sustained load, Apple Silicon runtime and full update installation remain unverified. Screen capture is still on demand and uses full frames when necessary. Vanta does not perform continuous region tracking or custom noise suppression.
