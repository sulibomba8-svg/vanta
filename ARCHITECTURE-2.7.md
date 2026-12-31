# Vanta 2.7 engineering report

[Audit](AUDIT-2.7.md) · [Measurements](TESTING-2.7.md) · [Public research](SKYDIVE-RESEARCH.md) · [Roadmap](ROADMAP.md)

## Ownership and migration

| Area | Running implementation | Boundary |
|---|---|---|
| Core, scheduling and session | The main-actor Vanta controller owns generation tokens, one foreground request, a separate text question and an AgentSession checkpoint. | In-memory. An interruption invalidates the active generation. Resuming requires new evidence and review. |
| Actions and safety | ActionEngine converts normalized coordinates to Quartz display points and constructs complete event batches. ScreenState, AccessibilityEngine and actual pointer dispatch use the same mapping. The controller still owns trusted policy, AXPress, typing and verification. | No new permission, shell execution or general drag interface. Cancellation cannot retract input already posted. |
| Events | EventEngine records a trace and step, action kind, time, display, optional PID and point, and phase. Invalid transitions and obsolete generations are rejected. | 48, 12 or zero retained transitions in RAM. The current event and existing session diagnostics are separate. Stop clears history. |
| Visuals | CursorEngine uses nonactivating click-through panels. LiveHUD is a separate movable, interactive panel. The expanded activity view and Performance page show timeline data. | Picker capture uses masks and the previous opt-in proposal guide. Global ScreenCaptureKit excludes Vanta. |
| Live screen and speech | ScreenEngine retains one latest pixel buffer and at most one converted image. Freshness requires new pixels or an OS idle stamp. AudioEngine evaluates silence and partial age. Speech recognition, VAD and synthesis remain local. | Arrival times on one monotonic clock, not hardware A/V sync. No remote media loop or new translation service. |
| Model routing | ModelHub, AgentPolicy, provider profiles and request code retain manual selection and optional measured routing. A per-endpoint screen selection takes precedence. The active screen model stays fixed. | Catalog audio/tool fields are descriptive. No audio, tool or video endpoint is activated by metadata. Fallback is limited to eligible text requests. |
| Memory and diagnostics | Existing optional preference and conversation stores remain separate from transient screen and action data. TimingWindow retains up to 128 measurements per category. | Provider data is limited to bounded session counters and samples. No persistent telemetry or raw-event export. |

## Prism

The tip is the validated point, converted from the target display’s top-left Quartz coordinates into AppKit’s bottom-left coordinate space. The asymmetric split tip has two tinted planes, a light core and a detachable facet. An optional low-opacity trail and eased layer animation connect nearby proposals. Large jumps snap to avoid a desktop-sized overlay. The marker flips near an edge. Movement uses Core Animation time rather than a timer. The system reduced-motion preference wins. Settings → General offers style, size, motion, glow, trail, speed, Focus and retention. The accent follows Appearance.

The current action moves from planned through attempted and executing to executed. A dispatch pulse indicates posted input, never success. Verified feedback requires native evidence such as an exact text value, pointer position, switch transition or application focus. Generic screen change remains unverified. A failed check can stop the task. Cancellation clears the cursor immediately and records interruption. An exact quit request is unverified unless termination is observed. Keyboard actions have no invented position. The optional Focus outline requires a resolved native control. A point alone indicates a proposal, not a recognized control.

The pointer renderer never creates input. A real move or fallback mouse click can still reposition the native pointer. The HUD accepts interactions inside its own bounds. Keep it away from target controls. Replay reads the last retained trace into the HUD without opening applications, submitting instructions or using stored coordinates. Automatic input replay would require a separate safe workflow format with fresh targets and confirmations.

## Boundaries

Planning is incremental and capped at 12 steps. There is no speculative list of future actions, arbitrary right-click, drag or selection animation, persistent autonomous job queue, or cross-launch action recovery. Typing and thinking have HUD status rather than a floating marker without a location. Only supported actions generate visual events. Input monitoring depends on macOS authorization. Continuous video transport, provider OAuth and full engine extraction remain open. See the roadmap for follow-up tests and implementation dependencies.

## Files

- New runtime code in ActionEngine.swift and Prism.swift. Integration in Vanta.swift, AccessibilityEngine.swift, ScreenState.swift, AgentSession.swift, ScreenEngine.swift and ModelHub.swift.
- Packaging in Info.plist, build-macos.sh and test-agent.sh. Tests in Tests/PrismChecks.swift and Tests/AgentChecks.swift.
- Updated README, SUPPORT, CHANGELOG, PRIVACY, ROADMAP and SKYDIVE-RESEARCH. Added release, audit, architecture, test, performance and resource records for this version.
