# Vanta 2.6 validation

Run `bash test-agent.sh` on macOS 14+ with Swift tools. The Intel run passed 104 checks with zero failures. Vision OCR and live Accessibility skipped locally because the runtime or authorized foreground window was unavailable. The Intel package passed the self-test and update verification. This run does not establish Apple Silicon runtime behavior.

## Benchmark against 2.5

Follow the [release procedure](CONTRIBUTING.md#release-benchmarks) with v2.5 at 160495195e3fb886da907cbe583536080ce732e3. Compare optimized executables copied out of both ZIPs on the same Intel Mac in alternating order. Use the unchanged simulated provider fixture for three dispatch rounds. Run `python3 Tests/ResourceProbe.py /path/to/v25 /path/to/v26` separately. [Latency samples](PERFORMANCE-2.6.json) · [Resource samples](RESOURCES-2.6.json)

| Test | n each | Median 2.5 → 2.6 | p95 2.5 → 2.6 |
|---|---:|---:|---:|
| startup (ms) | 9 | 234.27 → 235.76 | 498.45 → 768.64 |
| layout (ms) | 9 | 1929.19 → 2006.50 | 1996.61 → 2256.74 |
| replacement (ms) | 30 | 19.03 → 17.90 | 215.38 → 242.17 |
| startup mean cpu percent | 5 | 99.27 → 100.05 | 99.54 → 101.00 |
| startup peak mb | 5 | 23.95 → 24.12 | 24.02 → 24.24 |
| layout mean cpu percent | 5 | 96.15 → 100.15 | 99.87 → 100.43 |
| layout peak mb | 5 | 60.06 → 64.33 | 60.13 → 64.45 |

Zero failed benchmark runs. Median replacement improved 6%. Startup and full layout regressed 0.6% and 4% respectively. All three latency p95 values increased. Profile cold starts and settings construction next.

CPU is process CPU time divided by elapsed time. Memory is peak resident size in decimal MB. Small samples make p95 the maximum for interface and resource tests. These runs measure launch and layout work, not sustained live capture. Simulated replacement includes polling and excludes network and real desktop input. Timings are advisory.

## Coverage and gaps

| Area | Evidence and limits |
|---|---|
| Instruction recognition and interruption | Local steering, cancellation and replacement fixtures. No spoken recognition accuracy score. |
| Screen understanding and change detection | Native control and region fixtures, stale state and ambiguity checks. No live screen accuracy claim. |
| Multistep tasks and recovery | Plan checkpoints, pause, resume and invalidation tests. No unattended endurance run. |
| Tool accuracy | Decision validation and policy checks. No measured real model success rate. |
| First token and first action | First displayed content and execution phase are instrumented proxies. Neither provider latency nor physical action latency was measured. |
| Long context | Bounded state and history checks only. No long-context inference trial. |
| Connection and streaming | NVIDIA, OpenRouter, Groq, OpenAI, Claude, Gemini, DeepSeek, xAI, Ollama and custom each exercised separately with simulated JSON and event streams. All ten passed. No real keys, account checks or sustained network load. |
| Transcription | Meter backlog and timing logic tested. No real microphone latency distribution. |
| CPU, memory and UI responsiveness | See paired results above. |

A separate warm app lookup microbenchmark used two local records and 101 batches of 100 hits. Median batch-average lookup was 0.004286 ms and p95 was 0.00513 ms. This excludes discovery, launch and speech.

## Device acceptance still needed

Repeat the [screen, audio and action checks](TESTING-2.5.md#device-acceptance) on each architecture. Test every intended endpoint with a non-sensitive synthetic image and an authorized quota. Check invalid credentials, temporary throttling, cancellation, connection loss, free-only restrictions and selected-model identity. Verify mouse takeover during planning and after resume in a disposable document. Measure first visible response and observable action separately. Never log keys or private screen contents.
