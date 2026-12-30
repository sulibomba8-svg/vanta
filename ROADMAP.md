# Vanta engineering roadmap

Performance first, architecture and intelligence second, visual polish third. Public releases are separately validated. 2.4 is the authorized public update; subsequent releases must satisfy the three-metric performance gate.

## Architecture audit and migration

The production build uses native Swift/AppKit, ScreenCaptureKit, Vision, Apple Speech, Accessibility, URLSession, Keychain and LocalAuthentication. Entry point: `Vanta.swift` (native main); `build-macos.sh` builds the universal architecture-specific ZIPs and `test-agent.sh` runs fixture checks. The legacy TypeScript/Electron sources remain historical and are not used by current builds. `AgentSession.swift`, `Observation.swift`, `ScreenEngine.swift` and `VantaUpdater.swift` are genuine modules. The application delegate remains the VantaCore coordinator for incremental migration.

2.3 used on-demand SCScreenshotManager for global access and a one-frame SCStream for picker/fallback; it cached shareable display metadata and exact JPEG OCR results. Screen-role queries could block the main actor. 2.4 adds the independent ScreenEngine session coordinator and bounded buffer, separates native metadata gathering, and adds actual local performance counters. Existing agent execution, voice, safety, model routing, memory and appearance are retained rather than rewritten.

| Logical module | 2.4 implementation |
|---|---|
| VantaCore | Existing delegate and AgentSession coordination; partial migration |
| ScreenEngine | Implemented ScreenEngine.swift; Observation.swift owns masking, OCR and visual region comparison |
| RealtimeEngine | Partial: existing URLSession SSE and cancellation; audio/video routing planned |
| AudioEngine | Partial: native AVAudioEngine and Speech currently coordinated by VantaCore |
| ModelRouter | Partial: ModelConfig, VisionModels, AgentPolicy within current native files |
| ActionEngine | Partial: existing native AppLauncher and AX/CGEvent execution |
| SafetyEngine | Partial: existing TrustedPolicy, permission and generation checks, takeover |
| MemoryEngine | Partial: existing AgentSession, LocalMemory, history and target-validated frame |
| PerformanceEngine | Partial: ScreenPerformance and stream counters, existing resource and task timing |
| VisualEngine | Partial: existing native island, Settings, guides and live status |

No empty components or competing application processes are introduced. Architectural status reflects real code, not future module names.

## Release progression

| Version | Focus | Status |
|---|---|---|
| 2.3 | Deferred Settings, async serialization, streaming baseline | Public |
| 2.4 | Persistent screen engine, bounded frames, native hints, state, instrumentation, faster interface path | Public update; live device validation pending |
| 2.5 | Advanced screen intelligence, contextual element identification, hybrid visual and accessibility fusion, fewer unnecessary screenshots | Planned |
| 2.6 | Real-time video pipeline, adaptive sampling and temporal understanding, frame prioritization, synchronization | Planned |
| 2.7 | Audio engine foundation, continuous microphone architecture, buffering and voice activity | Planned |
| 2.8 | Streaming speech intelligence, partial transcription, multilingual ASR and reduced latency | Planned |
| 2.9 | Interruption and barge-in, immediate cancellation and user steering | Planned |
| 3.0 | Real-time multimodal architecture, unified audio/video/event coordination, provider and session abstractions | Planned |

## Next engineering priorities

- Validate real ScreenCaptureKit startup, idle confirmations, permission recovery, and capture latency across both architectures and multiple displays. Compare on-demand and persistent operation with controlled workloads; retain fallback before changing the default.
- Extend bounded Accessibility traversal to reliably identify semantics and coordinates. Never use stale UI state to execute an action. Browser DOM access needs explicit permission. Images remain necessary for canvas, games, missing native data and visual verification.
- Continue measuring first token, verified first action, actual capture/processing times, memory, CPU, speech accuracy and screenshot dependence. Report median/P95, success rates and workload conditions. Separate synthetic fixture measurements from device results.
- Evaluate existing Speech recognition and alternative ASR on multilingual/noisy recordings. Remote transcription requires opt-in; no continuous provider audio or video upload by default.
- Compare eligible image-capable models using the same workload, actual latency, cost, context, action accuracy and availability. Preserve provider and free-tier choices. Avoid switching provider or increasing cost without consent.

Reference APIs: [Apple ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit), [Groq speech-to-text](https://console.groq.com/docs/speech-to-text), [OpenRouter image inputs](https://openrouter.ai/docs/guides/overview/multimodal/image-understanding). These are evaluation candidates, not measured performance winners.
