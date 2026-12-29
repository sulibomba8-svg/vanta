# Support

## Start here

Read [README.md](README.md), then install the matching macOS package. Check the [Actions build page](https://github.com/sulibomba8-svg/vanta/actions) for the latest successful artifacts.

## Troubleshooting

- **API key rejected**: check the selected provider, key and model. Keys are stored separately for each endpoint; switching providers does not reuse the old key.
- **Model not found or invalid response**: choose a supported chat-completions model; vision capability is required for screen questions.
- **Free rate limit**: wait for the provider's limit to reset or choose another available free model. Vanta never changes billing settings.
- **Screen unavailable**: grant Screen Recording in System Settings and relaunch the app.
- **Input control not working**: grant Accessibility permission. Trusted Mode stops when a target cannot be verified.
- **Voice unavailable**: check microphone and speech recognition permissions, language and on-device recognition availability.
- **Trusted Mode unavailable**: verify that macOS device-owner authentication is working. Enabling the mode requires authentication each session.
- **App does not open**: verify macOS 14+, package architecture and the status of the build. Vanta is experimental and not yet notarized.

## Bug reports

Open an issue with Vanta version, macOS version, architecture, appropriate reproduction steps and a sanitized error message. Use [SECURITY.md](SECURITY.md) for security-sensitive reports.

For community support, there are no guaranteed response times. See [TERMS.md](TERMS.md) and [PRIVACY.md](PRIVACY.md).
