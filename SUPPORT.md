# Support

## Start here

Read [README.md](README.md), then install the matching macOS package. Check the [Actions build page](https://github.com/sulibomba8-svg/vanta/actions) for the latest successful artifacts.

## Troubleshooting

- **API key rejected**: check the selected provider, key and model. Keys are stored separately for each endpoint; switching providers does not reuse the old key.
- **Model not found or invalid response**: choose a supported chat-completions model; vision capability is required. In Settings → Intelligence, Test connection checks real image recognition using a synthetic image. Compare speed measures up to three candidates using your API quota. Preview models are labeled; a short benchmark cannot guarantee future performance.
- **Free rate limit**: wait for the provider's limit to reset or choose another available free model. Vanta never changes billing settings.
- **Screen unavailable**: click the eye. If global Screen Recording is unavailable, select your display in Apple’s native picker. Open the gear → Vision → Test screen capture to obtain the capture method, elapsed time and exact error without uploading your screen. Select display is also available there. If using persistent authorization instead, choose Enable persistent screen access and grant access to the single copy in Applications; fully quit other copies and relaunch if macOS requires it. Picker grants are scoped to the current session and can require reselecting a display.
- **Input control not working**: grant Accessibility permission. Trusted Mode stops when a target cannot be verified.
- **Shortcut unavailable**: Control–Option–V opens the composer when Vanta is running. Some apps or macOS shortcuts may already use that combination.
- **Voice unavailable**: check microphone and speech recognition permissions, language and on-device recognition availability.
- **Trusted Mode unavailable**: verify that macOS device-owner authentication is working. Enabling the mode requires authentication each session.
- **App does not open**: verify macOS 14+, package architecture and the status of the build. Vanta is experimental and not yet notarized.

## Bug reports

Open an issue with Vanta version, macOS version, architecture, appropriate reproduction steps and a sanitized error message. Use [SECURITY.md](SECURITY.md) for security-sensitive reports.

For community support, there are no guaranteed response times. See [TERMS.md](TERMS.md) and [PRIVACY.md](PRIVACY.md).

## New in 1.9

- To speak replies, enable Settings → Voice. Choose a system voice and speed. If Vanta is speaking in hands-free mode, start speaking to interrupt, then wait for Listening before continuing the command. No fixed phrase is required. Automatic interruption can be disabled in Voice settings. Playback-like words can be suppressed to reduce false triggers; if interruption does not work, click the microphone.
- The eye remembers your intent across launches while macOS continues to grant global access. If a picker grant expires, select the display again. Stop switches both off. Ad-hoc builds may still need permissions renewed after updates.
- Use either direct gear icon to open Settings. Fast uses a smaller image without OCR; Balanced and Deep can retain more detail.
- Exact-name open and quit commands do not require an API key or screen access; quit requests are graceful, never forced.
- In 2.1 a new command replaces the foreground task. Use “Meanwhile, what is …” for an independent text question or enter one in Agent.
- Enable launch at login in General if desired.
- Click-to-talk begins listening on the first click and sends the captured phrase on the next click (or recognizer final result).
- If the screen target changes, refocus the intended application window and ask again. A visible screen change does not prove an action succeeded.
- Use Settings → Memory to inspect or remove preferences. Clear conversation does not delete explicit memory.
- A model recommendation is based on the stable vision choices Vanta knows or has measured; there is no universal guaranteed fastest provider.

## In-app updates (1.7+)

Open Settings → About & updates → Check for updates, then Install and restart if a newer stable release is offered. The first migration from 1.6 or earlier still requires manually installing the latest release. Place Vanta in a writable Applications folder; macOS may ask for App Management permission. If checking the official ZIP checksum or code signature fails, no update is installed. The updater keeps your old app if restart fails; if startup cannot be confirmed while the new app remains running, the backup is retained in a hidden sibling .vanta-update directory. No admin elevation or security bypass is attempted. Unavailable or damaged downloads can still be installed manually from GitHub after verification.

## Vanta 2.0

See [the test guide](TESTING-2.0.md). In 2.0, screen diagnostics moved to Vision, model selection to Intelligence and updates to About & updates. Performance shows the session timeline. If an action says “Effect unverified”, inspect the target before repeating it. Pause and resume cannot undo input already sent.

## Vanta 2.1

Use Voice → Pause before sending to choose Quick, Natural or Deliberate. If speech is cut short, choose Deliberate or push to talk. The dot reflects input level, including background noise. If audio drops out, repeat the full command after recovery. Check [2.1 tests and limits](TESTING-2.1.md).

## Vanta 2.2

Use General to configure mouse takeover, click markers and the emergency shortcut. Experimental native context is in Vision. Early speech is in Voice. See [testing](TESTING-2.2.md).
