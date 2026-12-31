# Skydive and Vanta 2.8

Research snapshot for the 2.8 cycle. P0 = safety or correctness, P1 = next major engineering work, P2 = later refinement. This comparison covers public behavior and Vanta source. It is not a head-to-head benchmark.

| Area | Public Skydive evidence | Vanta 2.8 and remaining work | Priority |
|---|---|---|---|
| Screen transport | OpenAI describes live desktop video continuing during actions [1]. | Optional ScreenCaptureKit, one recent local frame, 4/8/12 fps with power ceilings. Requests still use discrete images. Measure dropped frames and age across monitors. | P1 |
| Speech | Voice reaches the model as audio tokens [1]. | On-device Speech partials, bounded level updates and speech synthesis. No remote audio stream. Test noisy speakers, languages and echo. | P1 |
| Multimodal input | Voice and typing can alternate, and work may start before speaking ends [1,2]. | Typed and spoken instructions share submission. A partial launch may prepare lookup only. Frame and speech arrival times share a clock. Transport synchronization is missing. | P1 |
| Actions | Cross-app navigation, clicking and typing [1,2]. | Local exact launch/quit, capped sequential plans, AXPress and validated input. Check changes in target, labels, context and display. More semantic postconditions needed. | P0 |
| Interruption | Live redirection and immediate stop controls [1,3]. | Generation invalidation, bounded retries, phase tracking, pause and resume. A remote call already transmitted cannot be recalled. Test during each phase. | P0 |
| Takeover | Mouse movement prioritizes the user [1,4]. | Mouse and key-down monitoring cover trusted screen planning. Verify delivery on actual devices. Keyboard priority and hardware races need more work. | P0 |
| Feedback | Text, visual guidance, cursor progress [1,2]. | Prism, movable HUD and read-only timeline. Actions stay unverified unless evidence supports completion. Add structured failure reasons. | P1 |
| Annotations | Overlay drawings and contextual callouts [1]. | Passive faceted marker and optional native control outline. No freeform drawing. Evaluate geometry at fractional scaling. | P2 |
| Model choices | OpenAI identifies its GPT family and speed options [1]. | Ten connection profiles, endpoint-scoped choices, measured routing with reliability and free-route checks. No proof of a particular internal Skydive router. | P1 |
| Speed | OpenAI measures new visual stimulus to click and reports OSWorld tasks [1,5]. | Paired startup, full interface and synthetic dispatch tests measure different work. Add timestamped stimulus-to-verified-effect trials, include failures and p95. | P1 |
| Session lifetime | Shortcut, session start, stop and switching input [1,3]. | Per-task checkpoints, cancellation, limited microphone recovery and session-local counters. No resumable server conversation. | P1 |
| Safety | Review pauses, real-time checks and user priority [1]. | Local denial rules, Keychain, confirmation and opt-in controls. Incomplete trees and misleading pixels remain risks. Require disposable fixtures and adversarial tests. | P0 |

## Transport decision

Keep local observation and inference transport separate. WebRTC offers a media path and control events, but requires real provider support, scoped session authentication, congestion control and interruption semantics. A WebSocket adapter would need explicit buffering, input timestamps and client playback cancellation. Test both against recorded, consented synthetic media before adding either. Use a bounded queue, drop obsolete frames, preserve speech order, reject outputs of cancelled turns and never grant input authority to a partial transcript. Public SDK transport examples [6] are design references. Skydive’s internal transport, codec, sampling policy, prompts, routing weights and exact safety implementation are undisclosed.

## Sources

1. [OpenAI product and safety overview](https://openai.com/index/meet-skydive/)
2. [OpenAI demonstration](https://www.youtube.com/watch?v=OA4coY6IbQ4)
3. [OpenAI setup and control guide](https://help.openai.com/en/articles/20001745-using-skydive-on-mac-and-windows)
4. [Android Authority hands-on](https://www.androidauthority.com/chatgpt-skydive-hands-on-how-to-use-3748612/) corroborates interaction behavior. Its observations do not establish platform internals.
5. [Independent OSWorld evaluation repository](https://github.com/xlang-ai/OSWorld) and [OSWorld Verified](https://xlang.ai/blog/osworld-verified). Vanta has no OSWorld score.
6. [OpenAI Agents SDK realtime transport reference](https://github.com/openai/openai-agents-js/blob/main/.agents/references/realtime-transport-audio-and-events.md)

## Public evidence and 2.8 coverage

The categories below concern Vanta. They make no assumptions about private implementations.

| Category | Capability | Evidence or gap |
|---|---|---|
| Fully implemented and verified in fixtures | Trace ordering, interruption rejection, retention cap and coordinate transform | Native test suite and synthetic negative-origin displays |
| Implemented, needs refinement | Prism and manual takeover | Passive window and stationary-pointer tests. Full-screen and physical typing checks outstanding |
| Partial | Multimodal operation and progress | Local single-frame observation, partial speech, review checkpoints and HUD. No persistent remote A/V |
| Missing | Freeform annotation, vetted autonomous input replay | Replay is a visual record only |
| Externally limited | Provider realtime sessions, OAuth, billing and macOS permissions | Need per-service authorization, endpoint tests and device consent |
| Not applicable | Private Skydive transport or implementation parity | No private protocol inferred or reproduced |

### Transport and macOS implementation

| Option | Interaction, cost and integration | Decision |
|---|---|---|
| Existing HTTPS and SSE | Request overhead, ordered response, broad chat compatibility, easy cancellation. No persistent upstream audio. | Keep as default and fallback. Limit payloads and reject malformed frames. |
| WebRTC | Media tracks with congestion control, signaling, codecs, NAT traversal and extra runtime cost. Requires service-specific session credentials. | Investigate for explicit live sharing. [OpenAI Live guide](https://developers.openai.com/api/docs/guides/live) describes media and data channels. |
| WebSocket | Persistent duplex event stream, ordered transport can stall behind earlier data. The client must pace media, bound queues and handle reconnect. | Compare against WebRTC using the same capture budget. [Gemini Live guide](https://ai.google.dev/gemini-api/docs/live-api/get-started-sdk) illustrates a separate provider session. |

These are architectural tradeoffs. No remote media latency comparison was run. Apple's [mouse passthrough](https://developer.apple.com/documentation/appkit/nswindow/ignoresmouseevents), [screen backing scale](https://developer.apple.com/documentation/appkit/nsscreen/backingscalefactor) and [application exclusion filter](https://developer.apple.com/documentation/screencapturekit/sccontentfilter/init(display:excludingapplications:exceptingwindows:)) inform the overlay. Geometry uses desktop points, with layer scale used for drawing. Display reconfiguration invalidates screen work. Per-display alignment still needs hardware testing.

## Control evidence and provider boundaries

Vanta now binds native targets locally and checks specific, observable effects. The checkbox and edit fixtures exercise real AppKit controls. External desktop accuracy is still open. [Apple’s Accessibility hit test](https://developer.apple.com/documentation/applicationservices/1462077-axuielementcopyelementatposition) uses screen coordinates with a top-left origin. Keep AppKit overlay conversion separate from input.

[NVIDIA’s model documentation](https://docs.nvidia.com/nemo/megatron-bridge/nightly/models/nemotron-3-omni.html) describes multimodal inputs. The [hosted API reference](https://build.nvidia.com/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning/apireference) describes chat completions and streaming. Vanta uses text and still images with Nemotron 3 Nano Omni. It does not rely on live video ingestion, native function calls or duplex audio. Test the exact endpoint with authorized fixtures before enabling other input types.

[OpenRouter limits](https://openrouter.ai/docs/api_reference/limits) depend on account and route. A rate limit or bucket name alone cannot identify daily exhaustion. Treat unknown counts as unknown. [Realtime WebSockets](https://developers.openai.com/api/docs/guides/voice-websockets?voice-api=realtime) illustrate a separate event transport. Future trials must measure first output, audio alignment, cancellation, reconnect and cost under explicit consent. Text streaming does not demonstrate those capabilities.

[NVIDIA’s model card](https://huggingface.co/nvidia/Nemotron-3-Nano-Omni-30B-A3B-Reasoning-BF16) includes self-hosted examples that configure tool parsing. Those server flags provide no guarantee for hosted requests. Before adopting hosted tools, test a harmless read-only schema, streamed argument assembly, malformed input rejection and cancellation without granting the model direct desktop access.
