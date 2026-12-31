# Vanta 2.8 · More precise desktop actions

- Ask “What can I click?” or “Qué controles hay” to list controls in the active window. Turn on the eye and native app context in Vision, and allow Accessibility.
- Vanta can now target a specific control by reference. If the control moves or the target is ambiguous, Vanta stops. Clicks based on coordinates alone require review, even in Trusted Mode.
- Vanta checks for changes such as a selected tab, a checked box or a newly focused field. An uncertain result can pause automation for review.
- Prism adds status shapes and the live HUD shows the target app and evidence behind an action.
- Choose an on-device recognition language in Voice. Try “pausa”, “reanuda” and “detente”.
- Live Mode can skip repeated image processing on idle frames. Model Hub handles queued responses and quota warnings more carefully. NVIDIA’s hosted endpoint uses Nemotron 3 Nano Omni only.

## Install

Choose the arm64 ZIP for Apple Silicon or x86_64 for Intel. Extract it and move Vanta.app to Applications. Existing users can check Settings → About & updates. Requires macOS 14 or later. The app is ad-hoc signed and not notarized. macOS may require renewed permission.

## Scope

Use supervised tasks. Some apps expose few native controls. A changed screen alone cannot prove a task succeeded. Speech availability depends on your Mac. See the [validation report](https://github.com/sulibomba8-svg/vanta/blob/v2.8/TESTING-2.8.md) for measurements and device coverage.
