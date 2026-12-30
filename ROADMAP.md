# Vanta engineering roadmap

Performance first; intelligence second; visual polish third. Public releases are staged and independently validated.

| Version | Scope | Status |
|---|---|---|
| 2.3 | Startup, cancellable serialization, streaming, baseline instrumentation | Implemented; see release and testing notes |
| 2.4 | Intelligence, natural speech, real-time observation | Planned |
| 2.5 | Accessibility-first hybrid interaction, screenshot independence where reliable | Planned |

## 2.3 — Performance foundation

The native AppKit application already has on-demand captures, a short-lived target-validated frame cache, exact JPEG-based OCR reuse, local exact-name app actions, provider streaming, native speech, approval checks and a cancellation generation. Preserve them. Settings now constructs its expensive views on demand, and the image/request preparation paths do not monopolize the UI thread. Keep the complete layout benchmark and separately measure initial island readiness. The full-layout target remains 0.5–0.7 s.

## 2.4 — Intelligence and real-time interaction

- Compare the current on-device Speech framework with faster or more accurate alternatives using multilingual and noisy test recordings, partial/final accuracy and recognition-to-dispatch percentiles. Keep microphone audio local by default; remote transcription requires explicit opt-in and separate privacy/cost disclosure.
- Retain partial transcription, natural interruption, echo suppression and latest-command-wins semantics. Evaluate endpointing and context-aware vocabulary before replacing the speech pipeline.
- Separate capture/observation from model planning and action verification with bounded queues, cancellation, adaptive sampling, and per-task target identity. Do not continuously upload frames or audio by default.
- Evaluate actual model latency, first meaningful text, action validity, reliability, image input, tool support, context, costs and quotas. Retain only image-capable assistant models for general interaction; specialist speech is a separate subsystem.

### Provider research

[Groq speech-to-text documentation](https://console.groq.com/docs/speech-to-text) lists multilingual Whisper models. The [API reference](https://console.groq.com/docs/api-reference) describes audio-file transcription; do not assume it is a full-duplex streaming voice interface. [OpenRouter image inputs](https://openrouter.ai/docs/guides/overview/multimodal/image-understanding) support multipart image requests. Its [provider routing documentation](https://openrouter.ai/docs/guides/routing/provider-selection) describes routing based on performance and cost. These are candidates, not verified performance winners.

Use the same prompt/image corpus per eligible model, record availability and quota, run at least 20 trials per workload and compare median/P90/P95, structured-decision accuracy and errors. Compare time to first content separately from verified action. Do not automatically move private content to a new provider or select a paid model merely to reduce latency.

## 2.5 — Screenshot independence

- Extend the existing native observation seam with bounded macOS Accessibility traversal, semantic roles and labels, native app/window metadata and stable target identifiers. Browser DOM access must be explicit and authorized; do not assume access to every browser page.
- Select the least costly reliable observation per task. Use semantic actions for exact, eligible targets, independently revalidate target identity and permission immediately before dispatch, and verify afterwards.
- Fall back to screenshots for canvas, games, graphical content, incomplete accessibility data, and visual verification. Never treat an unchanged coarse image map as proof that input is safe.
- Measure structured-only success and screenshot-required fraction by workload, and retain existing permission, Trusted Mode, emergency stop, review, and privacy boundaries.

## Benchmark programme

Keep all existing tests. Add repeated real-world Mac trials for startup, first model text, first verified action, multitasking, sustained memory/CPU, two-display observation, accessibility precision, screenshot dependence, speech accuracy and interruption latency. Report error rate and resource consumption alongside percentile latency. Mark fixture tests clearly; never use simulated timings as evidence of live-provider speed.
