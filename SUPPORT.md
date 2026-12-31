# Support

## Start here

Read [README.md](README.md), then install the matching macOS package. Check the [Actions build page](https://github.com/sulibomba8-svg/vanta/actions) for the latest successful artifacts.

## Troubleshooting

- **API key rejected**: check the selected provider, key and model. Keys are stored separately for each endpoint; switching providers does not reuse the old key.
- **Model not found or invalid response**: choose a supported chat-completions model; vision capability is required. In Settings → Model Hub, Test connection checks real image recognition using a synthetic image. Compare speed measures up to three candidates using your API quota. Preview models are labeled; a short benchmark cannot guarantee future performance.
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

## Everyday controls

- To speak replies, enable Settings → Voice. Choose a system voice and speed. If Vanta is speaking in hands-free mode, start speaking to interrupt, then wait for Listening before continuing the command. No fixed phrase is required. Automatic interruption can be disabled in Voice settings. Playback-like words can be suppressed to reduce false triggers; if interruption does not work, click the microphone.
- The eye remembers your intent across launches while macOS continues to grant global access. If a picker grant expires, select the display again. Stop switches both off. Ad-hoc builds may still need permissions renewed after updates.
- Use either direct gear icon to open Settings. Fast uses a smaller image without OCR; Balanced and Deep can retain more detail.
- Exact-name open and quit commands do not require an API key or screen access; quit requests are graceful, never forced.
- A new command replaces the foreground task. Use “Meanwhile, what is …” for an independent text question or enter one in Agent.
- Enable launch at login in General if desired.
- Click-to-talk begins listening on the first click and sends the captured phrase on the next click (or recognizer final result).
- If the screen target changes, refocus the intended application window and ask again. A visible screen change does not prove an action succeeded.
- Use Settings → Memory to inspect or remove preferences. Clear conversation does not delete explicit memory.
- A model recommendation is based on the stable vision choices Vanta knows or has measured; there is no universal guaranteed fastest provider.

## In-app updates

Open Settings → About & updates → Check for updates, then Install and restart if a newer stable release is offered. If you cannot find the update button, download the latest release manually. Place Vanta in a writable Applications folder; macOS may ask for App Management permission. If checking the official ZIP checksum or code signature fails, no update is installed. The updater keeps your old app if restart fails; if startup cannot be confirmed while the new app remains running, the backup is retained in a hidden sibling .vanta-update directory. No admin elevation or security bypass is attempted. Unavailable or damaged downloads can still be installed manually from GitHub after verification.

## Prism, takeover and live activity

- If Prism is hidden, check General → Cursor, Focus & history. Turn on click proposals for a marker during review. Prism appears only at pointer targets. Apple's display picker uses a separate review guide. For native control outlines, enable Focus and native context in Vision. A missing outline does not identify a safe target.
- If actions unexpectedly pause, check for keyboard, mouse or speech activity. Review the application and target before resuming. For missing takeover events, check Accessibility permission and use the visible Stop button or emergency shortcut.
- Move the live HUD by dragging its background. Use the menu bar to show or hide it. Replay requires retained events and an idle task. Stop session clears the record.
- Choose Quick, Natural or Deliberate in Voice. If background noise prevents a reliable pause, use click-to-talk.
- Use Model Hub to pin a screen model. A question mark means the catalog or session has not supplied that information. A response from a synthetic image test does not establish remote audio or video streaming support.

## Control targeting

Enable the eye, Vision → Use native app context and change detection, and macOS Accessibility. Focus a window, then ask “list controls”. The inventory is limited. If a reference expires, check the result of the last step, dismiss unexpected dialogs yourself, focus the intended window and ask again. Avoid repeating an action that may already have succeeded. A missing label or custom-drawn control may require manual interaction.

In Voice, choose System language or a language supported on-device. If recognition cannot start, try the typed composer. If a provider queues a request, check its status before resubmitting. An HTTP 429 by itself does not establish a daily limit.
