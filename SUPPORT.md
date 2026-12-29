# Support

## Start here

Read [README.md](README.md), then install the matching macOS package. Check the [Actions build page](https://github.com/sulibomba8-svg/vanta/actions) for the latest successful artifacts.

## Troubleshooting

- **API key rejected**: check the selected provider, key and model. Keys are stored separately for each endpoint; switching providers does not reuse the old key.
- **Model not found or invalid response**: choose a supported chat-completions model; vision capability is required. In Settings → Models, Test connection checks real image recognition using a synthetic image. Compare speed measures up to three candidates using your API quota. Preview models are labeled; a short benchmark cannot guarantee future performance.
- **Free rate limit**: wait for the provider's limit to reset or choose another available free model. Vanta never changes billing settings.
- **Screen unavailable**: use Settings → General → Check permissions, grant Screen Recording and relaunch. Screen permission performs a small local capture to verify access.
- **Input control not working**: grant Accessibility permission. Trusted Mode stops when a target cannot be verified.
- **Shortcut unavailable**: Control–Option–V opens the composer when Vanta is running. Some apps or macOS shortcuts may already use that combination.
- **Voice unavailable**: check microphone and speech recognition permissions, language and on-device recognition availability.
- **Trusted Mode unavailable**: verify that macOS device-owner authentication is working. Enabling the mode requires authentication each session.
- **App does not open**: verify macOS 14+, package architecture and the status of the build. Vanta is experimental and not yet notarized.

## Bug reports

Open an issue with Vanta version, macOS version, architecture, appropriate reproduction steps and a sanitized error message. Use [SECURITY.md](SECURITY.md) for security-sensitive reports.

For community support, there are no guaranteed response times. See [TERMS.md](TERMS.md) and [PRIVACY.md](PRIVACY.md).

## New in 1.6

- To speak replies, enable Settings → Voice. Choose a system voice and speed. If Vanta is speaking in hands-free mode, say “Vanta stop” to interrupt, then wait for Listening before giving the next command. Automatic interruption can be disabled in Voice settings. If recognition is unavailable, click the microphone. Arbitrary speech is not an interruption trigger.
- Click-to-talk begins listening on the first click and sends the captured phrase on the next click (or recognizer final result).
- If the screen target changes, refocus the intended application window and ask again. A visible screen change does not prove an action succeeded.
- Use Settings → Memory to inspect or remove preferences. Clear conversation does not delete explicit memory.
- A model recommendation is based on the stable vision choices Vanta knows or has measured; there is no universal guaranteed fastest provider.

## In-app updates (1.7+)

Open Settings → Updates → Check for updates, then Install and restart if a newer stable release is offered. The first migration from 1.6 or earlier still requires manually installing 1.7. Place Vanta in a writable Applications folder; macOS may ask for App Management permission. If checking the official ZIP checksum or code signature fails, no update is installed. The updater keeps your old app if restart fails; if startup cannot be confirmed while the new app remains running, the backup is retained in a hidden sibling .vanta-update directory. No admin elevation or security bypass is attempted. Unavailable or damaged downloads can still be installed manually from GitHub after verification.
