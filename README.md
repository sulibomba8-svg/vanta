# Vanta

Vanta is a native macOS desktop assistant powered by your own NVIDIA API key. It floats in a compact lavender island near the top of the screen. No Electron, npm, Node.js, browser extension, or third-party app is required.

## Install

Download the latest successful [macOS build](https://github.com/sulibomba8-svg/vanta/actions) for your Mac (Intel x64 or Apple Silicon arm64). Extract the artifact and inner ZIP, then move Vanta.app to Applications. Requires macOS 14 or newer. The builds are ad-hoc signed, not Apple-notarized.

## Use Vanta

- **Settings:** paste your NVIDIA API key once. Vanta saves it automatically in macOS Keychain when you finish editing. The key is retained on relaunch; clearing the field does not erase it. Choose a vision-capable model and test the connection.
- **Microphone:** start a hands-free voice conversation. Speak, pause briefly, and Vanta displays an animated text reply below the island. No spoken output. The popup fades away automatically; expand the island to see the full last reply. Listening resumes automatically.
- **Eye:** opt in to screen context. Grant macOS Screen Recording permission when prompted. Vanta refreshes the current primary display locally about every two seconds and obtains a fresh frame for questions. It never mirrors your desktop in the window or sends images merely because the eye is enabled.
- **Chevron:** expand the island for typed messages, the last reply, and Settings. Vanta automatically recognizes task requests. Each model-proposed action requires explicit approval; mouse and keyboard actions also require screen context, Accessibility permission, and the original target app/display.
- **Open apps:** say or type “Open Notes,” “Launch Safari,” or the exact installed app name. Native macOS app-launching works without an API request or screen capture. More complex model-planned tasks can propose app launching as well.
- **Stop:** cancel the active request and turn off both the microphone and screen context. Vanta's menu-bar item also provides Stop, Settings and Quit.

The assistant keeps a short conversation history in memory and clears it when stopped. Screenshots and prompts are sent to your configured HTTPS model only when a request is made with screen context enabled. Avoid private onscreen content. Native voice recognition is on-device and depends on your installed language and microphone. Desktop actions are limited to 24 steps; approval and validation reduce risks but do not guarantee safety.

## Build from source

Developers need only Apple Xcode Command Line Tools. Run `bash build-macos.sh`. The script builds the native executable, verifies its signature, runs local validation self-tests, and produces `dist/Vanta-<architecture>.zip`. For a local GUI-layout check, extract the ZIP and run `Vanta.app/Contents/MacOS/Vanta --layout-test` on a graphical Mac session.

## Status

0.5.0 introduces the smaller island, silent transient text replies, native application launching, and automatic action routing. Voice input is **turn-based**; response latency and vision compatibility depend on NVIDIA's model and free-tier limits. Arbitrary OS access is not supported; Vanta does not execute model-generated shell commands. Live microphone, permission, and model API behavior still require interactive testing. Vanta is an independent project with its own interface.

MIT license.
