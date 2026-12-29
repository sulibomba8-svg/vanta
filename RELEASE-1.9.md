# Vanta 1.9

Screen capture recovery, performance and a cleaner interface.

- **Screen capture rebuilt:** use persistent macOS permission or explicitly choose a display in Apple's native screen-sharing picker. The picker uses a brief ScreenCaptureKit stream, rather than relying on global screenshot permission. No continuous idle capture.
- **Real local diagnostics:** Settings → General → Test screen capture shows the method, frame size, timing or actual error. No screenshot or OCR is sent to an API by the test.
- **Reliable recovery:** screen errors distinguish authorization, missing displays, changed targets and capture failures. A fresh filter and single-frame stream provide a fallback when the regular screenshot API fails. Capture operations have bounded waits; ordinary requests no longer reopen System Settings.
- **Faster everyday use:** Fast is the default for new preferences, with smaller JPEGs, no OCR, shorter reasoning budgets and fewer redundant window queries. Compatible providers that reject streaming are remembered for the session. Existing explicitly selected performance profiles stay intact.
- **Native open and quit:** exact-name commands such as “open Safari” or “quit Notes” work without model or screen access. Quitting is graceful, not force quit.
- **Interface:** official glass app mark in the macOS menu bar, an activity indicator, and direct settings gears on the island and menu bar. No need to expand the conversation first.

## Screen setup

Click the eye, then select a display if the macOS picker appears. The selected display must contain your active app. If anything fails, open the gear → General → Test screen capture; Select display is available there too. Persistent Screen Recording remains an option in General. The picker is session-scoped, so it may require selection again after relaunch or revocation. Apple controls permission persistence; these public packages are ad-hoc signed, not notarized.

## Update or install

From Vanta 1.7 or later, use Settings → Updates → Check for updates → Install. For first installation, download the appropriate ZIP below (Intel or Apple Silicon), extract it and move Vanta.app to Applications. Requires macOS 14 or later.

Vanta is still in public beta. Native Apple Silicon runtime, real installed-app updates, and live screen/microphone permissions require device testing.
