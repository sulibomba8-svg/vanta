# Vanta 2.4 validation

## Final release comparison

The comparison uses public 2.3 optimized Intel executable and final optimized 2.4 executable on the same graphical Intel Mac. Each result includes fresh process startup, with alternating order and no concurrent builds. Nine matched UI comparisons per workload and three matched independent dispatch fixture runs of ten replacements per version. Both dispatch executables use the exact frozen 2.3 replacement fixture, compiled with the same flags. All runs succeeded. Raw latency arrays, fixture hash, binary hashes, source fingerprint and baseline public commit are in [PERFORMANCE-2.4.json](PERFORMANCE-2.4.json).

| Metric | 2.3 median | 2.4 median | 2.3 P95 | 2.4 P95 | Result |
|---|---:|---:|---:|---:|---|
| Startup (n=9 each) | 857.22 ms | 655.88 ms | 1285.06 ms | 706.25 ms | 23.5% faster |
| Full interface (n=9 each) | 2166.83 ms | 2233.52 ms | 2250.25 ms | 3328.05 ms | 3.1% slower |
| Simulated replacement (n=30 each) | 21.94 ms | 18.49 ms | 177.90 ms | 181.58 ms | 15.7% faster |

The complete layout regression (including tail latency) remains. The gate **failed** on full layout. The maintainer explicitly approved a one-time exception to publish 2.4; later updates must improve all three medians by at least 2%. Prior published timings measured under different host loads are not directly comparable. Neither synthetic dispatch nor GUI smoke tests measure live model, audio, or capture latency.

The initial optimization attempt also failed full layout: startup 820.99 → 656.86 ms, full layout 2143.10 → 2189.21 ms, replacement 22.89 → 18.51 ms (11 UI pairs, 30 replacement samples per version). The final iteration added single-pass Settings geometry and dynamic row reflow. Tests retained the original workloads and assertions; all ten Settings pages receive additional geometry checks.

## Builds and automated checks

- Native Intel ZIP: compiled, signed, self-test and updater package verification passed.
- Apple Silicon ZIP: cross-compiled, architecture and signature verified; actual Apple Silicon runtime not available.
- `bash test-agent.sh`: 57 named checks and full layout verification passed, including existing agent, speech-policy, streaming, interruption, masking, region and target checks; new persistent-session lifecycle fixtures and all ten Settings pages' non-overlapping row geometry and dynamic text reflow.
- Original iconutil fallback assembles PNG-backed ICNS successfully.
- Both ZIP builds use the original macOS 14 minimum and bundle identity.

## Screen engine device verification

Earlier in 2.4 validation, the explicit `--screen-engine-probe` returned exit code 77: Screen Recording not granted to this executable; no capture attempted. Screen engine source is unchanged by this interface optimization. The probe checks authorization without requesting it, measures seven on-demand snapshots and seven local live observations when authorized, and does not save or upload pixels:

```bash
Vanta.app/Contents/MacOS/Vanta --screen-engine-probe
```

Enable opt-in live mode in Settings → Vision and Test screen capture. Compare capture/processing/native metadata percentiles and stream start, received/replaced/delivered/change/fallback counts in Performance. Verify a changing and stationary display, device switching, disconnect/reconnect, sleep, permission revocation, memory pressure, picker fallback and restart.

Actual ScreenCaptureKit delivery, OCR/AX latency, sustained live CPU/RSS and live provider response speed remain **unmeasured**. The native observation is a time/count-bounded partial hint, not a complete accessibility tree. General desktop actions retain screenshot observation and verification. Live mode starts on first capture, stays local and is opt-in; picker remains on demand. A static display without a fresh complete/idle event uses screenshot fallback. Replacement streams do not start before previous retirement. Ad-hoc signing may require renewed macOS permissions.
