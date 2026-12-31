# Privacy notice

Vanta is a local native macOS application. It does not require a Vanta account or operate a project-hosted inference server.

| Data | Purpose and handling |
| --- | --- |
| API keys | Stored in macOS Keychain under the endpoint's own account entry. Sent as an authorization header only to the selected HTTPS endpoint. |
| Provider, model, endpoint, appearance and explicit microphone/screen choices | Stored locally in macOS UserDefaults. |
| Microphone | Used only when you enable voice input. Transcription uses the on-device macOS speech recognizer; availability varies by language. |
| Screen | When the eye is enabled, Vanta samples the display containing the active application window locally when globally authorized; alternatively the macOS picker grants explicit access to a chosen display for the session. Vanta excludes its own windows from ordinary captures and masks their visible rectangles locally when using the picker. A local test captures a frame but never uploads it. A recent image and optionally up to 2,400 characters of locally recognized screen text may be included in an active request to the configured provider. Screen text recognition can be turned off in Settings → Vision and is skipped in Fast mode. Merely enabling the eye does not continuously upload screenshots. Optional live mode (disabled by default) maintains one local display pixel buffer after the first request/test until stopped or invalidated, with bounded OS buffering and sparse local change sampling. It does not save images, transmit idle frames or capture audio. Picker sharing remains on demand. |
| Spoken replies | Optional, off by default. Uses macOS system speech synthesis; during enabled hands-free playback, optional on-device recognition detects speech distinct from the current playback, without a required phrase. Overlapping speech is discarded and never submitted as a command or sent to a provider. No new Vanta audio service or stored recording. |
| Commands | New commands replace the foreground task. A request already sent to a provider cannot be recalled. A short instruction excerpt appears below the island and may be visible to others. Sensitive keyword filtering is best effort. A parallel question sends its text without history, screen or controls. |
| Explicit memory | Up to 50 user-entered preferences stored locally in UserDefaults, disabled by default. Up to three matching preferences may be included in an active model request when enabled. Separate from history. |
| Prompts and replies | Sent to the configured provider; a limited conversation history is held in app memory. If you opt in to Remember conversation, recent text prompts and replies are saved locally in UserDefaults, can persist across restarts, and may contain screen-derived information from replies. Screenshots are not saved. Stop, Clear conversation, changing provider endpoints, or disabling Remember conversation clears the saved history. |
| Vision model checks | Test connection and Compare speed send synthetic digit images to your configured provider, never screenshots. Timing results are stored locally for up to 24 hours of recommendation use; provider charges or quotas may apply. |
| Trusted Mode | Uses macOS device-owner authentication via LocalAuthentication. Vanta receives an authentication result, not your password or biometric data. Activation lasts up to 30 minutes and is not saved across launches. |

Vanta includes no project telemetry or analytics integration. macOS, GitHub (when you use the repository), and configured model providers may have their own logging and retention practices. Their policies are separate.

The configured provider may retain, log, process, or route requests under its own policies. Review provider-specific terms before sharing data. Free model access is not a privacy guarantee.

## Control your data

- Disable the microphone or eye independently, or use Stop to cancel work and turn both off. Explicit hands-free and eye choices are restored on launch only if macOS still grants persistent permission; the system picker’s selected filter is kept only in memory and never restored across launches. Launch at login is optional and off unless enabled.
- Delete or clear explicitly saved preferences in Settings → Memory. Disabling memory stops retrieval but retains saved items until deleted.
- Clear conversation history from the Vanta menu, or turn off optional local history persistence. This does not delete copies already processed by a model provider.
- Remove stored API keys via macOS Keychain Access when you no longer use them; revoke keys at the provider if compromised.
- Review Screen Recording, Microphone, Speech Recognition and Accessibility permissions in macOS System Settings. Revoking OS permissions prevents further access but cannot undo prior actions.
- Do not share unredacted logs, API keys, screenshots or identifying information in public GitHub issues.

This notice describes the application as implemented; it is not a promise of any third-party service's privacy practices.

In-app update checks contact GitHub's public release API; installation downloads the selected architecture ZIP from GitHub's release asset service. These requests do not contain the model API key, screen data, memory, or prompts.

## 2.0 changes

Hands-free recognition can remain active during planning and input. Verification can inspect focused fields locally. Subsequent model requests can include focused control roles, recent action evidence and fresh screen context. Project labels scope explicit preferences only. Conversation history can span projects. Optional local activity tracks up to 20 app transitions. The session timeline is held in memory. The independent Agent question sends text to your provider without desktop tools, screen images or conversation history. Optional Fast routing uses measurements on the same endpoint. Retries and independent questions may use provider quota.

## 2.1 input and observation

Microphone level estimates drive the meter and speech endpoint locally. The most recent normalized voice instruction may be held in memory for duplicate detection until replaced or the session stops. Focused window type and modal state may accompany screen context. Performance timings stay local. Cancellation prevents future steps but cannot reverse dispatched input.

## 2.2 observation

Optional screen change detection samples a coarse image locally. Captures and screen-derived context may still be sent to your configured provider. Mouse monitoring runs during desktop actions when enabled. Optional early speech speaks a partial text-only response before the provider finishes.

## Native observation

When Accessibility is authorized, a bounded native observation may supply the focused role, window type, modal state, and (with native context enabled) a small number of button/tab/control labels to the selected provider during a screen-enabled request. Field values are not read by this observation. The role-only exact local question does not require an image or a provider call. Latency and buffer counters are local and contain no pixels or labels.

### Native context

With the eye, native context and OS access enabled, local discovery can read window titles, accessible control labels, static text, states and geometry. It excludes editable field values from the discovery index. Local window and control answers can appear in the popup or be spoken. The provider can receive up to eight untrusted control hints and, for action planning, up to 16 control references with roles, parent roles, normalized centers, OCR match flags and short labels (blank for editable fields), role and window type alongside the screenshot and optional OCR during a screen request. Sensitive-word filtering is incomplete. Screen images and OCR can contain sensitive data. Turn off the eye before handling private content. Screen records and OCR regions are transient and separate from saved preferences. Diagnostics use counts and timing, without a tree dump.

### 2.6 Model Hub

Cloud keys remain scoped to the selected HTTPS base and stored in Keychain. The only plaintext HTTP exception is the fixed 127.0.0.1:11434 Ollama server. Vanta omits authentication there. Use only a trusted local installation. Check its own processing and forwarding rules. Model discovery and optional OpenRouter quota checks contact the provider. Saving fallback authorizes another eligible model at the same provider to receive the request on eligible service failures. Requests may contain approved screen context. Model health and usage counters live in process memory. Audio metering keeps no raw samples. Performance diagnostics include relative timing, without a recording.

### Prism and live HUD

The HUD is opt-in. It can display your instruction, app activity, chosen model and microphone or screen state to anyone looking at your display. Close it before sharing sensitive material. The cursor layer is visual only. The system pointer and physical keyboard remain available. The takeover monitor checks input type, movement and Vanta's own event marker. It does not collect characters or key codes.

In Settings → General → Cursor, Focus & history, choose 48 transitions, 12 or none. This applies to the new in-memory action timeline only. It may include coordinates, process and display numbers, time, step, action kind and verification state. It stores no screenshots, audio, field contents or typed arguments. Active state, regular activity messages and saved conversation preferences are separate. Use Stop session to clear transient action state. Playback displays history without executing it.

A live request can retain its latest image and processed sample in memory for reuse when the same image, target and processing options match. Screen text can also appear in labels on other controls. The recognition language preference is saved locally. Choosing a language does not enable cloud speech recognition.
