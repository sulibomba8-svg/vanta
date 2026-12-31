# Vanta 2.7 — Prism

- Follow pointer actions with Prism. Its split, faceted marker shows where Vanta is acting. Green means a result was verified. Orange means the outcome is still unknown.
- Open Settings → General to customize Prism, outline matched controls, show the movable live HUD or replay recent events without sending input.
- With takeover enabled, typing or using the mouse pauses monitored desktop work. A new speech partial can suspend pending work before the instruction is complete.
- Pin a screen model in Model Hub. Review provider-reported capabilities and median and p95 response times.
- Live screen sessions reuse an unchanged image after macOS confirms the frame is idle. Broken stream fragments now stop the reply.

Update in Settings → About & updates or download the ZIP for your Mac. Extract Vanta.app and move it to Applications. Requires macOS 14+. Ad-hoc signatures may require renewed consent.

Prism does not control the system pointer. Actual desktop actions may move it. The display picker uses the existing review guide instead of Prism. Replay is a read-only timeline. Voice remains turn-based and live frames stay local between requests. Provider tests use simulated responses.

[Validation and limitations](https://github.com/sulibomba8-svg/vanta/blob/v2.7/TESTING-2.7.md) · [Engineering report](https://github.com/sulibomba8-svg/vanta/blob/v2.7/ARCHITECTURE-2.7.md)
