# Vanta

Vanta is a native macOS desktop assistant powered by your own model API key. It floats in a compact customizable island near the top of the screen. No Electron, npm, Node.js, browser extension, or third-party app is required.

## Install

Download the latest successful [macOS build](https://github.com/sulibomba8-svg/vanta/actions) for your Mac (Intel x64 or Apple Silicon arm64). Extract the artifact and inner ZIP, then move Vanta.app to Applications. Requires macOS 14 or newer. Current GitHub artifacts are ad-hoc signed and not Apple-notarized; macOS may ask again for permissions after a rebuilt version because ad-hoc signatures don’t provide a stable app identity. A stable signing identity is supported for local builds with `VANTA_CODESIGN_IDENTITY`. Build ZIPs include the app version in the filename.

## Use Vanta

- **Appearance:** choose from eight themes (Midnight, Graphite, Arctic, Lavender, Ocean, Forest, Rose, Sand), change island position, reply size and popup duration, or reduce popup motion. The original Midnight palette is the default. Appearance changes are saved locally and take effect immediately.
- **Models & API:** choose NVIDIA, OpenRouter, Groq, or a custom HTTPS chat-completions endpoint. Load that provider’s model list and select an entry, or type a custom model ID. Paste the provider’s key once; Vanta stores keys separately by endpoint in macOS Keychain. Vision support depends on the selected model.
- **Microphone:** start a hands-free voice conversation. Speak, pause briefly, and Vanta displays an animated text reply below the island. No spoken output. The popup fades away automatically; expand the island to see the full last reply. Listening resumes automatically.
- **Eye:** opt in to screen context. Vanta captures the primary display only when an active request needs a frame; it does not capture continuously while idle. Screen images are sent to your selected provider only during that request.
- **Chevron:** expand the island for typed messages, the last reply, and Settings. Vanta automatically recognizes task requests. In normal mode, each model-proposed action requires explicit approval. Mouse and keyboard actions require screen context, Accessibility permission, and the original target app/display.
- **Open apps:** say or type “Open Notes,” “Launch Safari,” or the exact installed app name. Native macOS app-launching works without an API request or screen capture. More complex model-planned tasks can propose app launching as well.
- **Shield (Trusted Mode):** read the warning and authenticate with macOS password or Touch ID. Supported routine actions execute without individual confirmation. Unsupported, sensitive, or unverifiable actions stop the task; disable Trusted Mode to review a supported action manually. The mode expires after 30 minutes, and Stop or Quit disables it.
- **Stop:** cancel the active request, disable Trusted Mode and turn off both the microphone and screen context. Vanta's menu-bar item also provides Clear conversation, Trusted Mode, Stop, Settings and Quit.

Provider API keys are isolated by endpoint. Existing default NVIDIA keys remain accessible; older custom endpoint keys may need to be entered once again. Free quotas and vision models vary. OpenRouter’s free preset is optional, and Groq requires selecting a compatible model. Provider documentation: [NVIDIA](https://build.nvidia.com/), [OpenRouter](https://openrouter.ai/docs/quickstart), [Groq](https://console.groq.com/docs/openai).

The assistant keeps a short conversation history in memory and clears it when stopped. Screenshots and prompts are sent to your configured HTTPS model only when a request is made with screen context enabled. Avoid private onscreen content. Native voice recognition is on-device and depends on your installed language and microphone. Desktop actions are limited to 24 steps; approval and validation reduce risks but do not guarantee safety.

## Build from source

Developers need only Apple Xcode Command Line Tools. Run `bash build-macos.sh`. The script builds the native executable, verifies its signature, runs local validation self-tests, and produces `dist/Vanta-<architecture>.zip`. By default it uses an ad-hoc signature; set `VANTA_CODESIGN_IDENTITY` to a signing identity from Keychain Access to build with a stable local identity. For a local GUI-layout check, extract the ZIP and run `Vanta.app/Contents/MacOS/Vanta --layout-test` on a graphical Mac session.

## Status

**Latest published build: 0.6.1. Current development version: 1.1 (Build 6).** The app shows its version in Settings → General, and build ZIP filenames include it. Future updates continue as 1.2, 1.3, and onward.

**In development:** version 1.1 adds a provider model picker, on-demand screen capture, smaller screen uploads, a lower NVIDIA reasoning budget, one-time permission-request handling, stable local signing support, and an Intel compiler fix. These changes still need a full macOS build and interactive permission/API checks before release.

Voice input is **turn-based**; response speed and vision support depend on the selected provider and model. Vanta does not execute model-generated shell commands. It is an independent project with its own interface.

## Project documentation

- [Terms and risk notice](TERMS.md)
- [Privacy notice](PRIVACY.md)
- [Security policy](SECURITY.md)
- [Support and troubleshooting](SUPPORT.md)
- [Contributing](CONTRIBUTING.md)

MIT license.

