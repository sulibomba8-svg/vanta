# Vanta

A native desktop assistant for macOS and Windows using your own NVIDIA API key. No Electron, npm, Node.js, browser extension, or third-party application is required to run the native version.

## Install

Download the matching artifact from the latest successful [GitHub Actions build](https://github.com/sulibomba8-svg/vanta/actions). Extract the downloaded artifact ZIP first.

- **macOS 14 or later:** extract the Vanta ZIP for your Mac's processor (Intel x64 or Apple silicon arm64), then copy Vanta.app into Applications. Builds are ad-hoc signed and not notarized.
- **Windows 11/10 x64 with .NET Framework 4.8:** extract and open Vanta.exe. It uses the Windows-provided framework. No separate installer or runtime is bundled or required on these supported systems.

## Getting started

1. Enter an NVIDIA API key, endpoint and a model with image input support. Save settings to store the key using Keychain or Windows DPAPI. Press Test connection.
2. On macOS, use the Screen permission and Input permission buttons to request screen recording and Accessibility permissions; reopen Vanta if macOS requests it.
3. Enter an instruction, then Start. Vanta captures the primary display and requests one proposed action. Review the action and approve it; there is a two-second delay to focus the intended window before it runs. Stop cancels the task and prevents future actions.
4. The microphone button uses the OS's available speech recognition. macOS requires on-device recognition; Windows needs an installed speech language. Review the transcript before starting. Optional spoken replies use native speech synthesis.

Screen images are transmitted to your configured HTTPS service during task runs. The app needs internet access and a valid model API key. Avoid private screen content, and only approve actions you understand. Tasks are limited to 24 steps and sensitive requests are blocked, but these safeguards are not a complete security guarantee.

## Build from source

Only developers need build tools: Apple Xcode Command Line Tools on macOS and the Microsoft .NET Framework 4.8 developer targeting pack on Windows. No third-party libraries are used.

macOS: `bash build-macos.sh` → `dist/Vanta-<architecture>.zip`

Windows: `powershell -File build-windows.ps1` → `dist/Vanta.exe`

## Status

0.3.0 is a native rewrite in development. Screen, voice, action execution and API compatibility need interactive validation before a stable release. Free NVIDIA API availability and quotas can change. Native builds have a distinct Vanta interface and are independent of OpenAI.

MIT license.
