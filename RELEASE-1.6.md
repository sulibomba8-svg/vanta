# Vanta 1.6

A major beta update for macOS 14 or later, with Apple Silicon and Intel downloads.

## Highlights
- Optional native spoken replies with system voice and speed selection. Hands-free and click-to-talk input; say “Vanta stop” to automatically interrupt spoken replies. Text remains available.
- The compact island opens a wider command area with conversation history, copy, task activity and current screen target. Voice and Memory settings follow the existing appearance.
- Explicit, local, editable preferences, separate from conversation history; relevant preferences are included only when enabled.
- Active application display targeting, window identity checks, bounded frame reuse, accessibility button presses when available and screen-change observations.
- Strict JSON decisions, bounded response sizes, safer stream completion, global stop shortcut (Control–Option–Escape), response timing in activity, stable-only model recommendation and bounded action retries.

## Known limitations
- Voice is turn-based. Interruption uses a local wake phrase, not arbitrary speech, with best-effort voice processing. The playback-overlap transcript is discarded; click the microphone if the wake phrase is unavailable. Live microphone behavior varies by device and has not been verified on every configuration.
- Window metadata is inferred from the active app's on-screen windows; captures still contain the selected display, not just a single window.
- Screen change is observational, not reliable semantic verification. Accessibility support varies by app.
- No performance benchmark against a live provider is claimed. Provider charges, quotas and availability vary.
- Ad-hoc signing may require permissions again after updates. Not Apple-notarized.

