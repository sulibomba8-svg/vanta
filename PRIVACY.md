# Privacy notice

Vanta is a local native macOS application. It does not require a Vanta account or operate a project-hosted inference server.

| Data | Purpose and handling |
| --- | --- |
| API keys | Stored in macOS Keychain under the endpoint's own account entry. Sent as an authorization header only to the selected HTTPS endpoint. |
| Provider, model, endpoint and appearance preferences | Stored locally in macOS UserDefaults. |
| Microphone | Used only when you enable voice input. Transcription uses the on-device macOS speech recognizer; availability varies by language. |
| Screen | When the eye is enabled, Vanta samples the primary screen locally, excluding its own windows where supported. A recent image may be included in a request to the configured provider. Merely enabling the eye does not continuously upload screenshots. |
| Prompts and replies | Sent to the configured provider; a limited conversation history is held in app memory and cleared by Stop, Clear conversation, or app exit. |
| Trusted Mode | Uses macOS device-owner authentication via LocalAuthentication. Vanta receives an authentication result, not your password or biometric data. Activation lasts up to 30 minutes and is not saved across launches. |

Vanta includes no project telemetry or analytics integration. macOS, GitHub (when you use the repository), and configured model providers may have their own logging and retention practices. Their policies are separate.

The configured provider may retain, log, process, or route requests under its own policies. Review provider-specific terms before sharing data. Free model access is not a privacy guarantee.

## Control your data

- Disable the microphone or eye independently, or use Stop to cancel work and turn both off.
- Clear conversation history from the Vanta menu. This does not delete copies already processed by a model provider.
- Remove stored API keys via macOS Keychain Access when you no longer use them; revoke keys at the provider if compromised.
- Review Screen Recording, Microphone, Speech Recognition and Accessibility permissions in macOS System Settings. Revoking OS permissions prevents further access but cannot undo prior actions.
- Do not share unredacted logs, API keys, screenshots or identifying information in public GitHub issues.

This notice describes the application as implemented; it is not a promise of any third-party service's privacy practices.
