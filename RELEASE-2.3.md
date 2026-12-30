# Vanta 2.3 — Performance Foundation

- Faster initialization: the island is presented without building the entire Settings window or model list. Runtime preferences and emergency controls are still prepared immediately.
- JSON request serialization and screen image data-URL encoding run off the main UI thread. Screen target validation and cancellation remain mandatory.
- Streaming content is delivered immediately on the first delta; subsequent UI notifications are coalesced to reduce unnecessary updates. Full responses still undergo validation before any action.
- New first-paint smoke test and additional integration checks for startup, cancellation and exact image payloads. All existing layout and agent tests are retained.

The first-paint test is around 0.71 s median on the local Intel Mac; the complete layout test remains about 1.89 s. These are distinct tests, not an end-to-end provider or voice latency measurement. See [testing](TESTING-2.3.md) and [roadmap](ROADMAP.md).

Download the ZIP matching your Mac (arm64 for Apple Silicon, x86_64 for Intel). Existing installs can use Settings → About & updates → Check for updates. macOS 14 or newer is required. Public builds remain ad-hoc signed, so macOS may require new permissions after updating.
