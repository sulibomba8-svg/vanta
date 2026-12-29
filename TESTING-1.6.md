# Vanta 1.6 development and verification log

## Baseline
- Source snapshot from main at 374bb9ee60b79bd2b301581c8c523c8b39a5355e (1.5).
- Existing project: native Swift/AppKit, ScreenCaptureKit, local Speech, Vision, Keychain, provider model list, Trusted Mode, eight themes; no third-party dependencies in the native build.
- Legacy Electron sources were preserved without modification and are not part of the active native build.
- Intel macOS host: baseline Swift compile and existing native self-tests passed. Baseline packaging failed at iconutil (Invalid Iconset); the build now has a PNG-backed ICNS fallback.

## New implementation
- Native speech settings, manual and wake-phrase interruption; during enabled hands-free synthesis, the local recognizer can only stop playback, never submit overlap text.
- Explicit local preference CRUD and relevance selection.
- Active window/display matching, conservative AX checks, native AX buttons, screen-change observation and no identical retry on unchanged frames.
- Expanded UI, context and task activity, stable-only suggestion; strict parsing and bounded response handling.

## Automated validation
- Native debug Swift compilation: passed on Intel.
- Expanded self-tests: passed (decision consistency, bounds, trusted policy, memory relevance/limits/serialization, display identity, provider isolation, theme contrast).
- Final Intel release build: passed, ad-hoc signed; signature check and ZIP integrity passed.
- ICNS fallback: macOS sips recognized a 1024×1024 icon.
- Final executable GUI layout smoke test: passed when copied outside the .app bundle (including Voice and Memory tabs and existing theme checks). Direct packaged --layout-test aborted within macOS _RegisterApplication / NSApplication initialization, before Vanta UI setup. Normal installed-app launch remains to be tested.
- Packaged version: 1.6. Installer: dist/Vanta-1.6-x86_64.zip (prior local iteration).
- No live provider key, actual screen/microphone, live AX execution, real echo cancellation, or Apple Silicon hardware testing was performed. These are release gates, not claimed passed.

## Manual release tests still required
1. Install each architecture ZIP on supported macOS; launch, grant and revoke each permission separately, and upgrade from 1.5.
2. Speak with hands-free and click-to-talk, select another installed system voice, interrupt via “Vanta stop” or microphone button, confirm non-trigger phrases and self-echo do not submit a request, stop during playback, switch microphones and deny permissions.
3. Ask for screen context on each display; switch windows after plan approval and verify input is refused. Test modal windows, app focus and resolution changes.
4. Run harmless supported tasks in normal and Trusted Mode, verify sensitive targets are blocked, and verify global stop and timeout.
5. Use a real vision provider for valid, unsupported, streaming, rate-limited and malformed responses; measure end-to-end latency and confirm model choice is never silently changed.
6. Save, edit, delete and clear explicit memory; toggle it off, verify no retrieval, restart, and verify settings and theme contrast across all eight themes.
7. Review expanded UI and settings with accessibility and reduced motion.

- Apple Silicon cross-target typecheck did not finish in the local verification window; no arm64 result is claimed. Use the existing native arm64 CI job before publication.

## Automatic interruption update
- Rebuilt Intel ZIP with hands-free stop phrase detection: compile, self-tests (including positive/negative phrase cases), signature, archive integrity and direct executable layout smoke test passed.
- SHA-256: ca297582817c2e3cefaba909287c6dbf9c20af5527ffe6d89ff4aca6e42d5b50.
- Live audio interruption and echo behavior have not been verified on actual microphone/speaker hardware; the listener is stop-only and fallback is the microphone button.
- Release workflow builds both architectures and creates the public release with both ZIPs for a new version on main. It never replaces an existing published release.
