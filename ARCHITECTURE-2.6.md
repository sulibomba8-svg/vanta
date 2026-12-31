# Vanta 2.6 engineering report

[Repository audit](AUDIT-2.6.md) · [Public comparison](SKYDIVE-RESEARCH.md) · [Tests](TESTING-2.6.md) · [Roadmap](ROADMAP.md)

## How an instruction travels

Typed input and committed on-device speech enter the same AppKit controller. Steering can stop, pause or supersede work. A task generation guards model callbacks. AgentSession keeps the objective, bounded evidence, plan position and pause checkpoint. Local questions can finish without a provider. General questions and desktop work use ModelConfig, a request guard and ChatAdapter. An available text stream drives preview only. Input requires a complete Decision, app policy, target checks and existing review rules. The existing 12-step limit remains. The app has no unrestricted background desktop executor.

| Responsibility | Shipped implementation | Remaining work |
|---|---|---|
| Core and presentation | Vanta owns AppKit lifecycle, Keychain scoping, island, Model Hub and settings. The ten-pane layout test includes wrapped status and button geometry. | Extract settings controller. Test contrast, scaling and animation manually. |
| Model routing | ModelHub profiles, VisionModels capability filter, AgentPolicy and PerformanceEngine. Manual selection by default. Optional Fast routing considers recent synthetic vision latency, candidate stability, image compatibility, free-route restrictions and recent transport failure history. | No optimizer for task complexity, context length or predicted full cost. |
| Transport and events | URLSession with redirects denied. Event-stream and buffered response handling, typed retry signals, generation and cancellation guards. | RealtimeTransport is a contract. No remote continuous session, WebRTC, video upload loop or speech-to-speech service. |
| Screen and audio | ScreenEngine retains one latest frame. On new capture requests, live rate is capped at 8 fps on low power and 4 under serious thermal pressure. AudioMeterGate bounds pending meter events while recognition receives all buffers. LiveSessionClock reports recent frame arrival relative to speech on one monotonic clock. | Timing is approximate, not synchronized capture timestamps. No new translation backend. |
| Autopilot and safety | Trusted screen planning starts optional mouse takeover monitoring before provider dispatch. Approval, policy and AX rechecks remain independent. Partial launch text can prepare an app lookup after 90 ms. Only an exact final match under 1.5 seconds old with an existing URL can reuse it. | Physical takeover timing and nonstandard UI effects need device tests. A sent input cannot be recalled. |
| Memory and performance | Conversation, preference memory and transient observations remain separate. Local request counts, cancellations, failures, provider latency, first text, reported token usage and reported cost. Bounded 32-value latency windows, reset at process exit. TaskClock records time to execution phase and terminal state. | No cross-session task database. Timings include app and remote transport overhead. First text is the first displayed content callback, not raw network time. |

## Provider diagnosis

**OpenRouter.** In 2.5 every 429 became a free-tier error, regardless of provider. The code did not actually contain a daily quota check. It discarded status detail and failed to distinguish account credit errors. The revised handler separates 401, 402, 403, 404, 413, 429 and service errors. A generic 429 says rate limited. Daily wording requires specific error text. Numeric Retry-After is shown when supplied. Check quota requests only the selected OpenRouter key's own /key metadata and displays numeric daily remaining and key budget when available. No model request is needed. A provider routing restriction, temporary congestion or the user's balance cannot be inferred from the report alone. [Limits](https://openrouter.ai/docs/api_reference/limits) · [Errors](https://openrouter.ai/docs/api_reference/errors-and-debugging)

**NVIDIA.** The previous default Nemotron request sent reasoning_budget to an endpoint with a strict digit or JSON consumer. The documented default can include reasoning in content. For this specific model 2.6 requests final-only output via chat_template_kwargs.enable_thinking=false. The timeout is 90 seconds and a pasted full completions URL is normalized. Test Connection now probes the exact selected ID even when auto-routing is on. These fixes address concrete client incompatibilities. No live trace establishes whether the reported connection failure was caused by model access, service availability, a key, networking or payload rejection. [Model documentation](https://docs.api.nvidia.com/nim/reference/nvidia-nemotron-3-nano-omni-30b-a3b-reasoning)

**Retry policy.** At most one second attempt on 502/503/504 with jitter and bounded numeric Retry-After. An explicitly configured same-provider fallback can take that second attempt for conversational requests. Quota and authorization failures do not trigger a fallback. Unsupported streaming can retry buffered once. Ordinary validation errors do not cause a second call. Stop cancels model, discovery, quota and probe tasks. Error text is classified without printing raw provider bodies. An upstream server may charge for an interrupted request.

## Model Hub reference

All ten profiles share a chat-completions transport. A preset is a connection starting point. Availability depends on model retirement, region and account. Discovery relies on explicit modality metadata, recognized IDs or local capability inspection. Catalog filtering can omit compatible models. Built-in options are not a guarantee of service.

| Profile | Interface and caveat |
|---|---|
| NVIDIA | [NIM](https://docs.api.nvidia.com/nim/reference/nvidia-nemotron-3-nano-omni-30b-a3b-reasoning), model-specific final answer option |
| OpenRouter | [Model list](https://openrouter.ai/docs/api/api-reference/models/get-models), image metadata, rate and key checks |
| Groq | [Vision](https://console.groq.com/docs/vision), preview status handled conservatively |
| OpenAI | [GPT image inputs](https://developers.openai.com/api/docs/models/gpt-4.1-mini), chat completions |
| Claude | [Anthropic compatibility endpoint](https://platform.claude.com/docs/en/cli-sdks-libraries/libraries/openai-sdk), no native Messages-only options |
| DeepSeek | [Vision guide](https://api-docs.deepseek.com/guides/vision/), Flash |
| Gemini | [OpenAI compatibility](https://ai.google.dev/gemini-api/docs/openai), v1beta/openai |
| xAI | [Image understanding](https://docs.x.ai/developers/model-capabilities/images/understanding), Grok |
| Ollama | [Vision](https://docs.ollama.com/capabilities/vision), fixed local address, checks up to 32 model entries via /api/show and excludes marked cloud entries |
| Custom | HTTPS endpoint with OpenAI-compatible chat and image metadata |

Only explicit API keys and the fixed keyless localhost connection are implemented. Consumer plans are not credentials. OAuth/account linking, native transports and live provider certification remain open. The app-side cap limits requests per launch. A dollar limit requires a provider-side budget. OpenRouter pricing examples exclude extra costs including image fees. Streaming providers sometimes omit usage, particularly after terminal stop. Missing reports are not evidence of zero cost. Eligibility and reported health do not measure factual answer quality.
