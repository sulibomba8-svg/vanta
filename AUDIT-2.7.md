# Vanta 2.7 audit and decisions

The starting point was the public 2.6 source on main at 7ca26e4fd107abedd32560e7d6dd318733f4057b. The retained Intel executable and replacement harness match the two candidate hashes in PERFORMANCE-2.6.json. The historical medians were 235.76 ms startup, 2006.50 ms full layout and 17.90 ms simulated replacement. Use the new paired measurements for comparisons.

## Implementation order and findings

1. **Execution integrity.** The app controller checked Accessibility, approval, generation and target identity. The global monitor omitted keys and queued a second main-actor callback. A missing CGEvent was silently ignored. A key command could include irrelevant coordinates and redirect the AX check. Fix these first. Preserve the existing action allowlist and sensitive-target denials.
2. **Visual feedback.** GuideOverlay only marked proposals. AgentSession retained human-readable messages but lacked a typed action history. Use one event sequence for verified results, an independent passive cursor and a separate interactive HUD. Never derive input from an overlay or history.
3. **Audio and screen.** The old silence timeout could submit an old partial over continuing speech. LatestFrame accepted duplicate timestamps. Idle delivery repeated pixel conversion. Bound reuse to the source frame and explicit idle evidence. Preserve picker masks and screenshots.
4. **Provider handling.** The stream loop ignored malformed JSON fragments. Buffered JSON parsed twice and checked size late. Statistics used the upper observation for even medians. Model sorting parsed provider URLs during comparisons. Explicit screen routing needs to stay stable during a task.
5. **Rendering and lifecycle.** Settings eagerly measured all document rows and observed editable fields. Retain wrapping-label invalidation and reflow on display. Check all ten pages. Keep hidden HUD and cursor work off the startup path.
6. **Validation.** Run native checks after migration, test cancellation and passive overlays, then compare the unchanged workloads on the same Mac and review regressions. Publish after both packages and the Intel tests pass.

## Remaining review items

The app still coordinates many services in Vanta.swift. AX calls at input time and Keychain operations can block the main actor. The provider HTTP transport still buffers non-streamed data before the parsing limit. Long-running physical capture, GPU load, remote provider restrictions and input-monitor delivery cannot be established by fixtures. No claim of leak freedom, complete prompt-injection immunity or guaranteed takeover latency.
