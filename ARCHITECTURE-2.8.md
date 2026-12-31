# Vanta 2.8 · How a control becomes an action

[Audit](AUDIT-2.8.md) · [Tests](TESTING-2.8.md) · [Roadmap](ROADMAP.md)

## Example

Ask Vanta to check a box labeled Wrap. With native context and Accessibility enabled, Vanta can tell the model that Wrap is a checkbox inside a toolbar. The model can return a reference such as `s3-w.1`. Vanta resolves that reference locally. If Wrap moves while you review the action, the old plan is rejected. If the box is pressed but the app never reports the expected state change, Vanta stops. Check the box yourself before asking again.

## Evidence and lifecycle

1. **Capture and identify.** ScreenEngine supplies the latest eligible frame or falls back to a screenshot. A global live request can reuse encoding, hashes and OCR only for the identical image object, target and processing flags with a successful sample. A new observation still checks native state. The extra image reference can increase live memory. Picker captures remain on demand.
2. **Observe.** Native reads share window validation inside the pending job. Previously a second reader could get an unchecked tree. The native index reuses observations for up to 200 ms with matching scope. The scan limits breadth, depth and time. It no longer requests an unused action list per control. LayoutDelta counts additions, removals, movement, resizing and state changes across comparable scans. Switching windows clears the index. This is volatile context, never a stored click location.
3. **Describe.** PerceptionEngine in Grounding.swift classifies native roles. The local inventory lists at most ten named non-field controls. A separate map supplies up to 16 candidate references from a nonmodal window. It excludes secure subroles, disabled controls and centers outside the window or display. It includes the parent role, normalized center and a short label outside editable fields. An exact case-insensitive label match with OCR confidence at least 0.85 and midpoint inside the box can corroborate a native label. This flag measures agreement, not intent or trust. Treat screenshots, OCR and control names as untrusted content.
4. **Bind.** GroundingEngine accepts a reference for click, double click or move from the current request. It rejects missing or duplicate matches, conflicting coordinates and ambiguous hits. It computes the center using the display origin and inclusive coordinate range. The resulting ordinary action uses the existing point transform, review overlay and input pipeline. Coordinates without a reference are still supported. Clicks without a reference, unknown enablement or missing labels require review. References are step and path labels scoped by the request, not permanent IDs.
5. **Recheck and act.** The existing session generation, focus, window, approval and takeover checks remain in force. The plan checks a fresh control and compares identity, hierarchy, geometry and state before execution. The input layer checks the live hit and uses supported native presses or validated event batches. A race can still occur between the last check and OS dispatch. Stop cannot undo delivered events.
6. **Check the effect.** A single click can require a changed switch value, new selection of an inactive tab or radio button, or focus entering a field. Existing exact text and pointer tests remain. Missing required proof ends the task. Changed pixels alone leave the action unverified and further input needs review. A state transition proves that effect only. It cannot prove that the user intended that control or that a remote service completed a transaction. A fresh request supersedes old approvals.

## Other boundaries

| Responsibility | Current owner and remaining coupling |
|---|---|
| Session, safety and events | AgentSession and Vanta.swift own cancellation, checkpoints, approvals and generation checks. ActionTimeline records attempts and results. Replay sends no input. The delegate still orchestrates work. |
| Cursor and visual feedback | Prism scales the overlay on both axes and avoids redundant frame changes. Status shapes supplement color. The HUD includes app and evidence context. Actual display latency needs hardware measurement. |
| Speech and realtime | The existing audio path uses the chosen locale and local Speech recognition. Steering accepts short Spanish commands. Text streaming and discrete image requests remain separate. There is no new remote A/V connection. |
| Routing | ModelHub and ModelConfig constrain hosted NVIDIA to Nemotron 3 Nano Omni. Manual selection remains available for other providers. Automatic candidates can be excluded by reported remaining quota or context. A queued response is incomplete. No automatic polling or pricing guarantee. |
| Memory and performance | User preferences stay separate from temporary screen state. Local timing windows include perception, binding and task completion. See the validation report for measured scope. There is no new telemetry service. |

## Boundaries to test next

Custom canvases, inaccessible web controls and long lists can fall outside the scan. Similar labels, reflow, modal transitions and inconsistent native identifiers can cause a safe stop or a wrong proposal. Review the target. Validate external applications and mixed displays before widening autonomy. Drag, context menus, arbitrary gestures, automatic destructive retries, stored input replay and unattended task restoration remain outside this release.

## Compatibility record

| Environment | Current evidence | Safe next trial |
|---|---|---|
| Local AppKit panel | Hit test, checkbox action, field selection and movement checked | Repeat through external Accessibility |
| Browsers and forms | Native roles and label fixtures only | Duplicate labels, embedded frames, tab changes, navigation |
| Text editors | Local field editor only | Verify selection in a disposable document |
| File managers | Window and control fixtures only | Folder navigation with no file changes |
| Development and productivity apps | No app-specific verification | Inspect read-only toolbars, dialogs and split panes |
| Creative software | Custom canvas actions unverified | Restrict initial testing to native panels and menus |

The automatic context filter is a conservative estimate using instruction byte count and an allowance. It cannot predict image tokens or the exact provider tokenizer. Retain provider-side limits.
