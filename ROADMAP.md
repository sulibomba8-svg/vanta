# Vanta roadmap

## Current release · 2.6

[What's new](RELEASE-2.6.md) · [Architecture](ARCHITECTURE-2.6.md) · [Test results](TESTING-2.6.md) · [Capability comparison](SKYDIVE-RESEARCH.md)

### Shipped

- Model Hub with ten connection profiles, searchable vision models, connection tests, optional fallback and a session request cap.
- More specific OpenRouter limit messages, a quota check and revised NVIDIA requests.
- Local usage and timing diagnostics, power-aware screen sampling, fewer queued microphone meter updates and earlier mouse takeover.
- Public release highlights and download links for both Mac architectures.

### Partial

- **Live Mode** keeps a local display session. Speech is turn-based. Continuous remote audiovisual sessions need a transport, explicit consent and reconnect handling.
- **Autopilot** supports bounded, supervised work. Pause and takeover exist. Persistent jobs and recovery across launches remain open.
- **Performance Intelligence** uses recent measurements for optional routing. Median simulated replacement improved 6%. Startup and layout slowed by 0.6% and 4%. All three p95 measurements increased.
- **Architecture** separates provider and session logic. Settings and much of the orchestration still share the app controller.

### Needs verification

- Test all ten profiles with authorized accounts or local servers, especially NVIDIA connection failures and OpenRouter quota exhaustion. Simulated responses passed.
- Check screen permission recovery after restart and update, real microphone interruption, OCR, Accessibility, and Apple Silicon runtime behavior on physical Macs.

## Next · 2.7 — Advanced realtime

- Profile cold starts, Settings layout, memory and slow outliers. Publish paired timings and separate app processing from network and inference time.
- Reduce duplicate requests, cancel obsolete work promptly and measure first visible text, first action and confirmed feedback.
- Synchronize speech, translated text and changed screen regions. Prepare safe lookups from partial speech and wait for a committed instruction before acting.
- Prototype opt-in streaming with explicit sharing indicators, bounded buffers, reconnect and immediate stop.
- Verify contrast, clipping, animation and focus across themes, display scales and reduced motion.

## Planned · 2.8 — Computer interaction

- Test target accuracy across displays, zoom levels and moving windows. Verify effects after keyboard, mouse and native actions.
- Improve planning and contextual memory. Show the target, progress and recovery options without obscuring controls.
- Strengthen defenses against instructions embedded in screen content. Keep consequential actions subject to review.

## Planned · 2.9 — Supervised Autopilot

- Add resumable checkpoints and background coordination for long tasks. Allow new instructions during a task.
- On takeover, invalidate stale plans and approvals. Recheck the target before resuming and prevent duplicate input.

## Planned · 3.0 — Unified architecture

- Integrate live sessions, model routing, memory and action verification behind independent interfaces.
- Expand provider adapters and add account sign-in only where officially supported for API use. Verify billing and permissions separately.
- Validate privacy, consent, cancellation and recovery across the full desktop workflow.

## Planned · 3.1 — Adaptive intelligence

- Route by task complexity, model capability, context limits, reliability, latency and cost. Preserve manual selection.
- Add task-specific benchmarks, clearer cost estimates and enforceable spend limits where pricing is reliable.
- Adapt resource use to sustained CPU, memory, power and thermal measurements.

## Target · 3.2 — Unified desktop assistant

- Validate continuous multimodal sessions, visual guidance and supervised long-running tasks across supported providers.
- Publish real-device reliability, recovery, action accuracy and end-to-end latency results. Document unsupported combinations.

Future milestones are targets. Each release moves verified changes into the current summary and carries unfinished requests forward.
