# Vanta 2.5 — Advanced Screen Intelligence

Enable the eye and **Settings → Vision → Use native app context and change detection**. Try “Which window is active?” or “Where is the button \"Play\"?” Vanta can answer supported questions locally. If native information is incomplete, screen-enabled requests may use visual evidence and your configured provider.

- Regional OCR reuses unchanged text. The island shows when Vanta is checking Accessibility or using visual fallback.
- Vanta checks for overlapping, moved or disabled controls and verifies recognized checkbox and switch transitions.
- The conversation editor loads on demand. Settings opens at its final size and avoids redundant styling.
- Benchmark results remain visible. A slower timing no longer blocks a release.

Use the in-app update checker or download the arm64 ZIP for Apple Silicon or x86_64 ZIP for Intel. Extract it and move Vanta.app to Applications. Requires macOS 14+. Ad-hoc signing may require renewed permissions.

Live screen recording, cross-app actions and native Apple Silicon startup still need device verification. [Testing and performance](https://github.com/sulibomba8-svg/vanta/blob/v2.5/TESTING-2.5.md).

In paired Intel tests against 2.4, median startup fell from 497 to 234 ms. Full layout was nearly unchanged (0.5% faster). Simulated replacement was 0.28 ms slower. Startup P95 increased from 544 to 702 ms. These are local tests, excluding provider latency.
