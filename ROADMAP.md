# Vanta roadmap

## Current release · 2.8

[What's new](RELEASE-2.8.md) · [Architecture](ARCHITECTURE-2.8.md) · [Validation](TESTING-2.8.md) · [Comparison](SKYDIVE-RESEARCH.md)

### Shipped with local coverage

- Ask for a partial list of controls. Bind a click or move to a named native element, reject overlapping or stale references, and check supported state transitions.
- Require review of coordinate-only clicks and further input after uncertain effects. Validate shared observations before returning them to any caller.
- Reuse eligible idle samples and track layout changes without storing a history of coordinates. Add Prism status shapes, HUD context, language selection and Spanish steering.
- Constrain NVIDIA hosted inference to Nemotron 3 Nano Omni. Improve queued response handling and automatic model eligibility.

### Partial or awaiting field tests

- AppKit and simulated controls cover only part of desktop use. Validate Safari forms, Finder navigation, TextEdit selections and Settings toggles on physical Intel and Apple Silicon Macs. Include multi-display changes, permission recovery, voice interruption and manual takeover.
- OCR corroboration cannot establish intent. Extend coverage for scrolling, repeated labels, custom web content and modal transitions. Keep ambiguous clicks supervised.
- Measure sustained capture memory, power, audio latency, frame age and actual cursor alignment. Verify routing, usage, cost and timeouts with authorized provider accounts. Speech availability depends on installed languages.
- Combined medians against 2.7 improved 0.8% for startup but regressed 1.7% for layout and 3.0% for simulated replacement. Profile startup outliers, settings construction and task handoff next. [Measurements](TESTING-2.8.md). macOS 14+, Swift/AppKit and existing system frameworks remain the baseline.

## 2.9 · Advanced Autopilot

Start with external-app accuracy and failed-action diagnosis. Add user-reviewed recovery checkpoints for longer tasks, interruption during planning, and task-specific proof of results. Require a fresh observation and consent on resume. Test duplicate prevention after delays and application restarts. Keep automatic destructive replay disabled. Evaluate scrolling, right-click and drag only with reliable target and outcome tests.

## 3.0 · Unified integration

Separate the main delegate's observation, audio, safety, event and session lifecycles. Validate cancellation, permission changes and memory cleanup across all engines. Keep discrete screenshots as fallback. Prototype provider-independent, explicit-consent realtime sessions with bounded queues, reconnection, device selection, translation and echo handling.

## 3.1 · Adaptive intelligence

Route by measured task quality, latency, reliability, context and real provider cost. Preserve manual control. Add spend limits where prices are verifiable, provider-specific adapters and authorized account flows. Tune energy and thermal behavior from sustained profiles.

## 3.2 · Unified Vanta platform

Integrate Prism, multimodal input, control mapping and supervised Autopilot. Publish measured action accuracy, overlay alignment, recovery and end-to-end timing across displays, devices, networks and supported providers.

## Longer-term milestones

| Target | Product goal | Evidence required before advancing |
|---|---|---|
| 4.0 · Workspace | Projects, reusable workflows and app integrations | Project isolation, reliable import/export, editable steps |
| 5.0 · Creator | Coding, research, documents, media and creative workflows | App-specific validation, provenance and review before saving |
| 6.0 · Autonomous | Persistent projects and coordinated background tasks | Bounded permissions, visible cancellation, crash recovery and duplicate prevention |
| 7.0 · Connect | Collaboration and optional cross-device synchronization | Consent, revocation, conflict resolution and secure transport |
| 8.0 · Intelligence | Multimodal reasoning and controllable personalization | Repeatable quality tests, transparent memory controls and sustained reliability |
| 9.0 · Vanta One | Production readiness | Physical-device matrix, security and privacy review, accessibility, stable signing and notarization, tested updates and rollback, support documentation and recovery drills |

These milestones have no fixed deadlines. Keep 9.0 open until release criteria are met. Afterward, possible public generation names include One, Orbit, Nexus, Ascend and Infinity. Keep engineering versions for compatibility. [Changelog](CHANGELOG.md) · [Release archive](https://github.com/sulibomba8-svg/vanta/releases)
