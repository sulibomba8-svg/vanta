# Vanta 1.9 verification

## Automated checks
- Compile and verify the signed Intel app and its updater-compatible ZIP; run existing parser, safety, model, interruption and updater tests.
- Test exact-name app quit parsing and ensure non-permission screen failures are distinguished.
- Smoke-test the compact island, direct settings control, glass logo, expanded layout and settings tabs.
- Cross-compile and verify the Apple Silicon artifact. Native arm64 execution is separate.

## Live macOS checks (not automated)
- With global Screen Recording allowed, test actual screen capture, ask about visible content, and verify capture timing and a real vision-model response.
- With global permission denied, use the macOS picker, select one display, run a local test and multiple screen requests. Confirm the OS grant remains valid for the session, including after a stream stops. If it expires, choose the display again; never bypass the privacy dialog.
- Try permission revocation, display disconnect, multiple displays, cancellation and switching the active window. Confirm no screenshot is uploaded after Stop or a failed validation.
- Test persistent permission after updating or restarting with one installed copy. Ad-hoc code signing cannot guarantee identity continuity across releases.
- Try direct gear access, activity indication, exact-name open/quit without an API key, save-dialog behavior, and Fast/Balanced/Deep profiles.
- Verify actual provider latency on the user's network and the complete installed-app upgrade. No hardware latency benchmark or live permission test is claimed by compilation alone.
