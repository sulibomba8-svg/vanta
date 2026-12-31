<p align="center"><img src="Assets/VantaIcon.png" alt="Vanta glass app icon" width="116"></p>

# Vanta

Vanta is a compact Mac assistant. Ask by voice or text, share a screen when you choose, and review desktop actions before they run. Connect your own provider or use a compatible local Ollama model.

## Status

**[Vanta 2.8](https://github.com/sulibomba8-svg/vanta/releases/tag/v2.8)** · macOS 14+ · Apple Silicon and Intel

## What's new in 2.8

- Ask “What can I click?” or “Qué controles hay” to list controls in the active window. Turn on the eye and native app context in Vision, and allow Accessibility.
- Vanta can now target a specific control by reference. If the control moves or the target is ambiguous, Vanta stops. Clicks based on coordinates alone require review, even in Trusted Mode.
- Vanta checks for changes such as a selected tab, a checked box or a newly focused field. An uncertain result can pause automation for review.
- Prism adds status shapes and the live HUD shows the target app and evidence behind an action.
- Choose an on-device recognition language in Voice. Try “pausa”, “reanuda” and “detente”.
- Live Mode can skip repeated image processing on idle frames. Model Hub handles queued responses and quota warnings more carefully. NVIDIA’s hosted endpoint uses Nemotron 3 Nano Omni only.

[Release notes](RELEASE-2.8.md) · [Test results and known limits](TESTING-2.8.md) · [Architecture](ARCHITECTURE-2.8.md) · [Repository audit](AUDIT-2.8.md)

## Install

[Download for Apple Silicon](https://github.com/sulibomba8-svg/vanta/releases/download/v2.8/Vanta-2.8-arm64.zip) · [Download for Intel](https://github.com/sulibomba8-svg/vanta/releases/download/v2.8/Vanta-2.8-x86_64.zip)

Extract the ZIP and move **Vanta.app** to Applications. Already installed? Open **Settings → About & updates** to check for updates.

GitHub builds are ad-hoc signed and aren't notarized by Apple. macOS may ask for permissions again after an update.

## Getting started

In System Settings → Privacy & Security, enable Accessibility for native control discovery and authorized input. Enable Screen & System Audio Recording for global capture or use Select display for a scoped session. Microphone and Speech Recognition are separate voice permissions. Relaunch if macOS requests it. A new ad-hoc build can need renewed consent.

Enable the eye and Settings → Vision → Use native app context and change detection. Try “Which window is active?” or “Where is the button "Play"?” The eye tooltip and expanded context line show observation activity. A missing native answer may use visual evidence and your configured provider. Disable screen text recognition to skip local OCR.

## Prism and the live HUD

Open **Settings → General → Cursor, Focus & history**. Choose Split, Solid or Off, adjust size, turn on Focus, or reduce movement. Prism follows your Appearance accent. Green means verified, orange means unverified, and red signals failure. For typing or other actions without a reliable point, check the HUD.

Choose **Live HUD** from the menu bar. Drag its background to move it, use − to collapse it, or × to hide it. Pause suspends the task. Stop ends the session and clears transient action history. To review the latest retained trace without sending input, choose **Replay last action timeline** in General. Keep the HUD clear of the target.

## Use Vanta

- **Appearance:** choose from eleven themes and a custom accent, change island position, reply size and popup duration, or reduce popup motion. The original Midnight palette is the default. Appearance changes update the compact island, detached reply and themed Settings immediately.
- Open **Settings → Model Hub**. Choose NVIDIA, OpenRouter, Groq, OpenAI, Claude, Gemini, DeepSeek, xAI, local Ollama or a custom HTTPS endpoint. Save the provider key in Keychain, or run Ollama locally without a key. Load and search the catalog, then select an image-capable model. Some providers may have no compatible model available. Custom catalogs must declare image input.
- Use **Test Connection** before sharing private material. Synthetic image probes and speed comparisons consume quota. You can pin a model for screen requests, choose a same-provider text fallback, cap request attempts per launch or restrict chat to OpenRouter free routes. Check quota where available. Set spending limits directly with your provider.
- **Microphone:** start a hands-free voice conversation. Speak, pause briefly, and Vanta displays an animated text reply below the island. Optional native spoken replies are available in Settings → Voice (off by default), with system voice and speed selection. Choose hands-free or click-to-talk (start/send). In hands-free mode, start speaking to interrupt a spoken response — no wake phrase. On-device recognition suppresses playback-like words to reduce false interruptions; wait for Listening, then continue your command. Voice processing is best effort and depends on your microphone and language. Click the microphone as a fallback. The text reply always remains available.
- **Eye:** opt in to screen context. With persistent system permission, Vanta captures the display containing the active application window when a request needs it. If permission is unavailable or fails, the eye can open Apple’s display picker for explicit session-scoped sharing. The selected display must contain the active target. Default capture is on demand. Settings → Vision → Keep a live local display session enables an optional persistent ScreenCaptureKit stream after the first screen request or local capture test, with 4/8/12 fps options. It keeps a single-slot pixel buffer and can retain the latest processed live image for reuse, samples coarse changes locally, and never continuously uploads frames. Screen images and optional locally recognized text are sent to your selected provider only during that request. Picker sharing stays on demand. Turn screen text recognition off in Vision. Use the gear → Vision → Test screen capture for a local no-upload diagnostic, or Select display to recover without repeated global permission prompts. Enable persistent screen access opens the macOS privacy pane. Vanta remembers eye and hands-free microphone choices when global access remains granted; picker authorization is session-scoped and must be selected again if lost or after relaunch.
- **Gear:** open Settings directly from the island or menu bar, without expanding anything. **Chevron:** expand the island for typed messages, the last reply, conversation history, copy, task activity, current screen target, and Settings. Control–Option–V opens the composer when the shortcut is available. Vanta automatically recognizes task requests. In normal mode, each model-proposed action requires explicit approval. Mouse and keyboard actions require screen context, Accessibility permission, and the original target app/window/display. Native accessibility button presses are preferred where available. After input, Vanta distinguishes a dispatched action from a visible screen change; neither proves goal completion.
- **Immediate commands** — A new request replaces the active or paused task, including a pending approval. Previously dispatched input cannot be undone. Say “pause”, “resume” or “stop”. For an independent text question, try “Meanwhile, what is 14 times 6?” or open Agent. One parallel question can run alongside one desktop task.
- **Open apps:** say or type “Open Notes,” “Launch Safari,” or the exact installed app name. Native macOS app launching and normal exact-name quitting work without an API request or screen capture; quitting never force-closes apps, and save dialogs remain under your control. More complex model-planned tasks can propose app launching as well.
- **Shield (Trusted Mode):** read the warning and authenticate with macOS password or Touch ID. Eligible routine actions can execute without individual confirmation. Coordinate-only clicks require review. Unsupported, sensitive, or unverifiable actions stop the task; disable Trusted Mode to review a supported action manually. The mode expires after 30 minutes, and Stop or Quit disables it.
- **Stop (⌃⌥Esc when available):** cancel the active request, disable Trusted Mode and turn off both the microphone and screen context. Vanta's menu-bar item also provides Clear conversation, Trusted Mode, Stop, Settings and Quit.

Provider API keys are isolated by endpoint. Free quotas and available vision models vary. Choose from Vanta’s filtered image-input model list. Provider documentation: [NVIDIA](https://build.nvidia.com/), [OpenRouter](https://openrouter.ai/docs/quickstart), [Groq](https://console.groq.com/docs/openai).

The assistant keeps a short conversation history in memory and clears it when stopped. Enable Remember conversation in General to save recent text prompts and replies locally across launches; it is off by default. Screenshots and prompts are sent to your configured model only when a request is made with screen context enabled. Avoid private onscreen content. Native voice recognition is on-device and depends on your installed language and microphone. Desktop actions are limited to 12 steps and stop rather than retry an identical action after no visible change; approval and validation reduce risks but do not guarantee safety.

## Local memory

Settings → Memory lets you explicitly create, edit, delete and clear up to 50 short preferences. It is disabled by default and separate from conversation history. When enabled, Vanta includes at most three relevant saved preferences in the active request. Never save credentials or confidential content. Memory is not permission for automation.

## Architecture

The application remains one native Swift/AppKit process. ScreenEngine owns a scoped ScreenCaptureKit session and single-slot frame buffer. Local window and control questions try Accessibility first. Other requests can gather native hints alongside a masked image and regional OCR. Visual evidence remains essential for general desktop control.

| Logical boundary | Implementation |
|---|---|
| VantaCore | Partial: existing application delegate and AgentSession lifecycle |
| ScreenEngine | Implemented: persistent capture, bounded buffer, freshness gates, fallback coordination and native observation |
| RealtimeEngine | Partial: existing streamed provider replies and task cancellation; multimodal coordination planned |
| AudioEngine | Partial: existing native microphone and speech recognition |
| ModelRouter | Ten profiles, vision filtering, optional measured routing and fallback |
| PerceptionEngine | Native role classification, grouped controls and optional OCR matches |
| GroundingEngine | Reference binding, overlap checks and state verification |
| ActionEngine | Shared point mapping, event batches and native validation |
| SafetyEngine | Partial: existing permission, trusted-action, confirmation and cancellation checks |
| MemoryEngine | Partial: existing session history, explicit preferences and recent screen frame |
| PerformanceEngine | Local capture, provider, usage and timing diagnostics |
| VisualEngine | Prism, Focus, live HUD, read-only replay, island and settings |

No additional processes or dependencies are required. See [roadmap](ROADMAP.md) for the staged migration.

## Build from source

Developers need only Apple Xcode Command Line Tools. Run `bash build-macos.sh`. The script builds the native executable, verifies its signature, runs local validation self-tests, and produces `dist/Vanta-<version>-<architecture>.zip`. By default it uses an ad-hoc signature; set `VANTA_CODESIGN_IDENTITY` to a signing identity from Keychain Access to build with a stable local identity. For local GUI checks, extract the ZIP and run `Vanta.app/Contents/MacOS/Vanta --layout-test` and `Vanta.app/Contents/MacOS/Vanta --startup-test` on a graphical Mac session. See the testing notes for benchmark methodology.

Voice input is **turn-based**, and compatible providers stream conversational replies. Response speed depends on the selected provider and model. Vanta does not execute model-generated shell commands. It is an independent project with its own interface.

## Project documentation

- [Skydive comparison](SKYDIVE-RESEARCH.md)

- [Development roadmap](ROADMAP.md)

- [Release benchmarks](CONTRIBUTING.md#release-benchmarks)
- [Changelog](CHANGELOG.md)
- [Terms and risk notice](TERMS.md)
- [Privacy notice](PRIVACY.md)
- [Security policy](SECURITY.md)
- [Support and troubleshooting](SUPPORT.md)
- [Contributing](CONTRIBUTING.md)

MIT license.
