# Vanta roadmap

## Current release · 2.7

[What's new](RELEASE-2.7.md) · [Architecture](ARCHITECTURE-2.7.md) · [Validation](TESTING-2.7.md) · [Comparison](SKYDIVE-RESEARCH.md)

### Shipped

- Prism and Focus for pointer targets, adjustable motion and accent, a movable HUD, typed action events and read-only session replay.
- Generation checks, keyboard takeover, immediate partial-speech suspension, complete input batches and separate dispatch and verification states.
- Screen model pinning, provider-reported capabilities, malformed stream rejection, response percentiles and session diagnostics.
- Local idle-frame reuse and a stale transcript guard. Original screenshot recovery remains available.

### Partial and awaiting device checks

- Prism has a passive overlay fixture. Verify actual click alignment on mixed-scale displays, full-screen apps and rapid monitor changes. No drag, right-click or speculative typing animations.
- Live Mode uses local frames and on-device speech. Evaluate explicit-consent WebRTC and WebSocket sessions, translation, echo cancellation and recovery on real networks. Keep audio and frame ownership bounded.
- Check physical takeover, switch and text verification, screen access across updates, and sustained power and memory on both processor families. Verify provider responses with authorized accounts.
- Session history is volatile. Replaying real input requires fresh evidence and a separate confirmation policy. Keep destructive replay disabled.
- Median time changes against 2.6 were startup +0.6%, layout -0.7%, replacement -3.3%. Positive values mean slower results. Review cold launch, layout and replacement outliers with every release. See the linked validation report for paired medians, p95 and peak memory.

## Planned · 2.8 — Advanced computer intelligence

- Improve structured element identification, spatial grounding, layout tracking and coordinate accuracy.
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

- Refine CursorEngine animation, accessibility and measured event-to-display latency across mixed-scale displays.
- Validate continuous multimodal sessions, visual guidance and supervised long-running tasks across supported providers.
- Publish real-device reliability, recovery, action accuracy and end-to-end latency results. Document unsupported combinations.

Future milestones are targets. Each release moves verified changes into the current summary and carries unfinished requests forward.
