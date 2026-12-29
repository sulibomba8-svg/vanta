# Vanta

Vanta is a native macOS desktop voice assistant powered by your own NVIDIA API key. It floats in a small island near the top of the screen. No Electron, npm, Node.js, browser extension, or third-party app is required.

## Install

Download the latest successful [macOS build](https://github.com/sulibomba8-svg/vanta/actions) for your Mac (Intel x64 or Apple Silicon arm64). Extract the artifact and inner ZIP, then move Vanta.app to Applications. Requires macOS 14 or newer. The builds are ad-hoc signed, not Apple-notarized.

## Use Vanta

- **Settings:** paste your NVIDIA API key once. Vanta saves it automatically in macOS Keychain when you finish editing. The key is retained on relaunch; clearing the field does not erase it. Choose a vision-capable model and test the connection.
- **Microphone:** start a hands-free voice conversation. Speak, pause briefly, and Vanta responds aloud. Listening automatically resumes after a reply. The mic is paused while Vanta speaks to avoid hearing itself.
- **Eye:** opt in to screen context. Grant macOS Screen Recording permission when prompted. Vanta refreshes the current primary display locally about every two seconds and obtains a fresh frame for questions. It never mirrors your desktop in the window or sends images merely because the eye is enabled.
- **Chevron:** expand the island for typed messages, replies, and optional desktop actions. Each mouse or keyboard action requires explicit approval, Accessibility permission, and the original target app/display.
- **Stop:** cancel the active request and turn off both the microphone and screen context. Vanta's menu-bar item also provides Stop, Settings and Quit.

The assistant keeps a short conversation history in memory and clears it when stopped. Screenshots and prompts are sent to your configured HTTPS model only when a request is made with screen context enabled. Avoid private onscreen content. Native voice recognition is on-device and depends on your installed language and microphone. Desktop actions are limited to 24 steps; approval and validation reduce risks but do not guarantee safety.

## Build from source

Developers need only Apple Xcode Command Line Tools. Run `bash build-macos.sh`. The script builds the native executable, verifies its signature, runs local validation self-tests, and produces `dist/Vanta-<architecture>.zip`.

## Status

0.4.0 introduces the floating island, automatic voice turns, and live screen context. Voice is **turn-based**, not a full-duplex audio stream; response latency and vision compatibility depend on NVIDIA's model and free-tier limits. Live microphone, permission, and model API behavior still require interactive testing. Vanta is an independent project with its own interface.

MIT license.
