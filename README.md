# Open Skydive

An independent open source desktop assistant for macOS, Windows, and Linux. It accepts typed or spoken instructions, captures screen context, asks a multimodal model for one small action at a time, and visibly controls the desktop until the task finishes or you stop it. Completed responses can also be read aloud through the operating system’s speech service.

The project is inspired by computer-use assistants. It is not affiliated with OpenAI and does not use the Skydive name as a product brand.

## What works in this build

- Electron desktop app with an automatically refreshed screen preview
- Typed instructions and microphone recording with audio transcription through the configured model; review the transcript before starting the task
- Optional local speech readout for completed responses
- NVIDIA NIM OpenAI-compatible chat endpoint, with editable endpoint and model settings
- API key encryption through the operating system secure storage
- Iterative screenshot → next action → execution loop
- Visible progress and action log, Stop control, 24-step task cap, bounded typing and scrolling
- Input validation and task-level blocks for sending, publishing, purchases, deleting, and sensitive settings
- macOS, Windows, and Linux package targets; Linux desktop control currently requires X11 (Wayland is not supported by the input library)

This remains an early release. It does not yet have full live streaming while a person is speaking, app-specific accessibility/DOM grounding, broad benchmark coverage, or signed/notarized installer builds. NVIDIA’s free hosted endpoints can have changing availability, quotas, and terms. An endpoint that supports image and audio inputs is required for the default experience.

## Requirements

- Node.js 22 or later
- NVIDIA API key with access to a multimodal endpoint
- Desktop operating-system screen-recording and accessibility/input permissions

## Setup

```sh
npm install
cp .env.example .env
```

You can enter the endpoint, model ID, and API key in **Settings** after opening the app. The key is encrypted with OS secure storage. For development, the optional `.env` file can also supply `NVIDIA_API_KEY`, `NVIDIA_BASE_URL`, and `NVIDIA_MODEL`; it is ignored by Git.

Default model:

```text
nvidia/nemotron-3-nano-omni-30b-a3b-reasoning
```

The default model was selected because NVIDIA currently lists it with image and audio input and a free prototype endpoint. Endpoint availability can change. Select a currently available multimodal model in Settings if this default is unavailable.

```sh
npm run build
npm test
npm start
```

Build platform packages with `npm run package` after installing dependencies. Native input permissions and packaging may require platform-specific setup.

## Screen, microphone, and key privacy

- Screen images are sent to the configured model only while a task is running. The preview itself remains local.
- Microphone audio is recorded only after you click the microphone button. It is sent to the configured model for transcription after recording stops.
- The model provider receives this content under its API terms. Do not use the app with private or sensitive screen/audio content unless you accept those terms.
- API keys entered in Settings are encrypted using OS secure storage and are not included in the repository.
- Stop interrupts the current model request when possible and prevents additional actions. A native input event already in progress may finish.

## Safety

The agent validates each action and limits a task to 24 steps. It blocks common high-impact request words, but that filter and model instruction are not a complete safety guarantee. Review the screen while it works. Do not use this build for payments, account changes, credential entry, publishing, sending messages, or deletion.

## Development status

Version 0.2.0 is a working prototype, not a stable release. The repository will track platform builds, model compatibility, test coverage, and issues as these are verified. Reports with the OS, app version, selected model, and exact error (without API keys or private screenshots) are especially useful.

## License

MIT. See [LICENSE](LICENSE).
