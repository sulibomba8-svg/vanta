<p align="center"><img src="Assets/VantaIcon.png" alt="Vanta glass app icon" width="116"></p>

# Vanta

Vanta is a native macOS desktop assistant powered by your own model API key. It floats in a compact customizable island near the top of the screen. No Electron, npm, Node.js, browser extension, or third-party app is required.

**Public download — 1.9** · **Main — [2.0 testing and known limits](TESTING-2.0.md)**

## Install

Download the [latest public release](https://github.com/sulibomba8-svg/vanta/releases/latest) for Apple Silicon (arm64) or Intel (x86_64). Version 1.9 packages: [Apple Silicon](https://github.com/sulibomba8-svg/vanta/releases/download/v1.9/Vanta-1.9-arm64.zip) · [Intel](https://github.com/sulibomba8-svg/vanta/releases/download/v1.9/Vanta-1.9-x86_64.zip). Extract the ZIP and move Vanta.app to Applications. [All releases](https://github.com/sulibomba8-svg/vanta/releases/latest). Requires macOS 14 or newer. GitHub builds are ad-hoc signed and not Apple-notarized; macOS may ask again for permissions after a rebuilt version because ad-hoc signatures don’t provide a stable app identity. A stable signing identity is supported for local builds with `VANTA_CODESIGN_IDENTITY`.

## Use Vanta 1.9

- **Appearance:** choose from eight themes (Midnight, Graphite, Arctic, Lavender, Ocean, Forest, Rose, Sand), change island position, reply size and popup duration, or reduce popup motion. The original Midnight palette is the default. Appearance changes update the compact island, detached reply and themed Settings immediately.
- **Models & API:** choose NVIDIA, OpenRouter, Groq, or a custom HTTPS chat-completions endpoint. Vanta lists only models verified to accept image input; load the provider’s model list and select one. Custom endpoints must return image-input modality metadata. Paste the provider’s key once; Vanta stores keys separately by endpoint in macOS Keychain. Models shows a suggested vision model, an opt-in synthetic image speed comparison, and Fast, Balanced or Deep response modes. Comparison uses provider quota; actual performance varies.
- **Microphone:** start a hands-free voice conversation. Speak, pause briefly, and Vanta displays an animated text reply below the island. Optional native spoken replies are available in Settings → Voice (off by default), with system voice and speed selection. Choose hands-free or click-to-talk (start/send). In hands-free mode, start speaking to interrupt a spoken response — no wake phrase. On-device recognition suppresses playback-like words to reduce false interruptions; wait for Listening, then continue your command. Voice processing is best effort and depends on your microphone and language. Click the microphone as a fallback. The text reply always remains available.
- **Eye:** opt in to screen context. With persistent system permission, Vanta captures the display containing the active application window when a request needs it. If permission is unavailable or fails, the eye can open Apple’s display picker for explicit session-scoped sharing. The selected display must contain the active target. It does not capture continuously while idle. Screen images and optional locally recognized text are sent to your selected provider only during that request. Turn screen text recognition off in General. Use the gear → General → Test screen capture for a local no-upload diagnostic, or Select display to recover without repeated global permission prompts. Enable persistent screen access opens the macOS privacy pane. Vanta remembers eye and hands-free microphone choices when global access remains granted; picker authorization is session-scoped and must be selected again if lost or after relaunch.
- **Gear:** open Settings directly from the island or menu bar, without expanding anything. **Chevron:** expand the island for typed messages, the last reply, conversation history, copy, task activity, current screen target, and Settings. Control–Option–V opens the composer when the shortcut is available. Vanta automatically recognizes task requests. In normal mode, each model-proposed action requires explicit approval. Mouse and keyboard actions require screen context, Accessibility permission, and the original target app/window/display. Native accessibility button presses are preferred where available. After input, Vanta distinguishes a dispatched action from a visible screen change; neither proves goal completion.
- **Task queue:** submit up to five additional requests while Vanta is busy, including hands-free speech during model planning. Cancel the current request or clear the queue separately. Model-planned desktop actions execute sequentially; queued actions require review even with Trusted Mode.
- **Open apps:** say or type “Open Notes,” “Launch Safari,” or the exact installed app name. Native macOS app launching and normal exact-name quitting work without an API request or screen capture; quitting never force-closes apps, and save dialogs remain under your control. More complex model-planned tasks can propose app launching as well.
- **Shield (Trusted Mode):** read the warning and authenticate with macOS password or Touch ID. Supported routine actions execute without individual confirmation. Unsupported, sensitive, or unverifiable actions stop the task; disable Trusted Mode to review a supported action manually. The mode expires after 30 minutes, and Stop or Quit disables it.
- **Stop (⌃⌥Esc when available):** cancel the active request, disable Trusted Mode and turn off both the microphone and screen context. Vanta's menu-bar item also provides Clear conversation, Trusted Mode, Stop, Settings and Quit.

Provider API keys are isolated by endpoint. Existing default NVIDIA keys remain accessible; older custom endpoint keys may need to be entered once again. Free quotas and available vision models vary. Choose from Vanta’s filtered image-input model list. Provider documentation: [NVIDIA](https://build.nvidia.com/), [OpenRouter](https://openrouter.ai/docs/quickstart), [Groq](https://console.groq.com/docs/openai).

The assistant keeps a short conversation history in memory and clears it when stopped. Enable Remember conversation in General to save recent text prompts and replies locally across launches; it is off by default. Screenshots and prompts are sent to your configured HTTPS model only when a request is made with screen context enabled. Avoid private onscreen content. Native voice recognition is on-device and depends on your installed language and microphone. Desktop actions are limited to 12 steps and stop rather than retry an identical action after no visible change; approval and validation reduce risks but do not guarantee safety.

## Local memory

Settings → Memory lets you explicitly create, edit, delete and clear up to 50 short preferences. It is disabled by default and separate from conversation history. When enabled, Vanta includes at most three relevant saved preferences in the active request. Never save credentials or confidential content. Memory is not permission for automation.

## Build from source

Developers need only Apple Xcode Command Line Tools. Run `bash build-macos.sh`. The script builds the native executable, verifies its signature, runs local validation self-tests, and produces `dist/Vanta-<version>-<architecture>.zip`. By default it uses an ad-hoc signature; set `VANTA_CODESIGN_IDENTITY` to a signing identity from Keychain Access to build with a stable local identity. For a local GUI-layout check, extract the ZIP and run `Vanta.app/Contents/MacOS/Vanta --layout-test` on a graphical Mac session.

## Status

**Current version: 1.9.** Reworked screen acquisition with a native display picker, bounded screenshot/stream recovery, local capture diagnostics, direct gear shortcuts, full-color glass logo with active indicator, faster default profile and native app quitting. Includes natural interruption, queued requests, remembered choices and optional launch at login. One-click in-app updates with checksum and code-signature verification, automatic restart, and rollback on launch failure. Also includes native spoken replies, hands-free voice interruption, explicit memory, multi-display context, expanded command center, safer actions, stable model recommendations and response timing. Public downloads are published automatically when matching release notes exist and both macOS packages build successfully. Apple Silicon may be cross-compiled; native runtime testing is separate. The project remains in beta. Use Settings → Updates → Check for updates → Install to download and restart directly. Versions before 1.7 require a one-time manual installation of the latest version. A writable application location is required; macOS may still ask for app-management or privacy permissions.

Version 1.1 added the provider model picker, on-demand screen capture, smaller screen uploads, and the Intel compiler fix. Version 0.6.1 added eight appearance themes and tabbed settings. Version 0.6.0 added authenticated Trusted Mode, provider presets with isolated credentials, and conversation controls. Version 1.3 added the in-app stable release checker. Version 1.4 adds the official glass icon and performance improvements. Version 1.5 adds the compact interface, intelligence and model diagnostics. Version 1.6 adds optional speech, automatic wake-phrase interruption, explicit memory, multi-display targeting, safer action observations and stricter response parsing. See [1.9 release notes](RELEASE-1.9.md), [1.9 testing](TESTING-1.9.md), [1.8 release notes](RELEASE-1.8.md), [1.8 testing](TESTING-1.8.md), [1.7 release notes](RELEASE-1.7.md), [1.7 testing](TESTING-1.7.md), and [1.6 release notes](RELEASE-1.6.md).

Voice input is **turn-based**, and compatible providers stream conversational replies. Response speed depends on the selected provider and model. Vanta does not execute model-generated shell commands. It is an independent project with its own interface.

## Project documentation

- [Terms and risk notice](TERMS.md)
- [Privacy notice](PRIVACY.md)
- [Security policy](SECURITY.md)
- [Support and troubleshooting](SUPPORT.md)
- [Contributing](CONTRIBUTING.md)

MIT license.

