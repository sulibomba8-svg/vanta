# Open Skydive

An open source desktop assistant prototype inspired by real-time computer-use tools. It accepts typed or spoken requests, captures screen context, asks a configurable vision model for a short action plan, shows the plan for review, then runs approved clicks, typing, key presses, and scrolling.

## Current prototype

- Electron desktop shell with screen preview and screenshot refresh
- Typed requests and speech input where browser speech recognition is supported
- OpenAI-compatible vision chat endpoint configuration (NVIDIA NIM defaults)
- Human review before computer actions; stop button; bounded action count
- macOS, Windows, Linux packaging targets (native input dependency may require platform-specific setup)

This is an early prototype, not a complete Skydive replacement. Live continuous video/voice, streaming interruption while planning, robust app-specific grounding, annotations, and broad safety evaluations remain to be built. The current screenshot refresh is manual, and voice recognition depends on the platform/runtime.

## Requirements

- Node.js 20+
- NVIDIA Developer account/API key for NVIDIA-hosted model calls, subject to current endpoint quotas and terms
- macOS, Windows, or Linux desktop session with screen-capture and accessibility/input permissions

## Setup

```sh
npm install
cp .env.example .env
```

Set `NVIDIA_API_KEY` in `.env`. Verify the selected model is enabled for your NVIDIA account and supports image input. Set `NVIDIA_MODEL` and `NVIDIA_BASE_URL` to an available compatible endpoint as needed.

```sh
npm run build
npm start
```

The API key stays in the local `.env` and is never intended to be committed. Keep `.env` out of screenshots and issue reports.

## Safety and privacy

The app sends a screenshot to the configured model service only when you click **Make a plan**. Screen contents can include private information; close sensitive windows before use. Review the proposed actions before running them. Do not use this prototype to enter credentials, approve payments, send messages, delete files, or change account/security settings. Model output is untrusted. The stop button interrupts between actions, so a currently executing input event may finish first.

## License

MIT. See [LICENSE](LICENSE).
