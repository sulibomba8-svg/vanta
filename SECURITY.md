# Security policy

Vanta is experimental and should be used only under supervision. The latest version is the maintenance target; older builds may lack security fixes.

## Report vulnerabilities

Use GitHub's private vulnerability reporting option if the repository provides it. Otherwise open an issue asking for a private reporting channel without including the vulnerability details, credentials, or user data. Include the affected version, macOS version, model provider, a minimal non-sensitive reproduction and impact.

Do not publicly disclose secrets or reproducible sensitive exploits before the maintainers have had a reasonable opportunity to investigate.

## Boundaries

- Trusted Mode requires explicit macOS authentication and expires after 30 minutes. Stop or quit disables it.
- Supported automatic actions are evaluated against a local routine-action policy; unsafe or unverified actions stop the task. The model cannot enable Trusted Mode.
- Queued requests are held in memory, processed sequentially, and model-proposed actions require review even if Trusted Mode is enabled. Turning off the eye or changing providers clears pending requests.
- Actions are bounded to 12 steps; the active app, display, and window identity are rechecked before desktop input. Accessibility targets must belong to the active app. The app records a dispatched action and subsequent visible change separately; this is not proof of successful task completion.
- Model output is parsed and validated; inconsistent decisions, invalid coordinates and truncated stream responses are rejected. Explicit saved memory is background context, not authorization. Vanta does not treat screen content as authority or execute model-generated shell commands. Nevertheless, automation and prompt injection remain risks.
- The selected HTTPS endpoint receives user prompts and enabled screen context; redirects are refused and provider keys are scoped to endpoints.
- Screen sessions respect macOS global recording permission or an explicit native display-picker grant. Failed frames are not treated as proof of denied access; ordinary requests never invoke the global permission prompt. Picker display changes require explicit selection again.
- Builds are ad-hoc signed, not Apple-notarized. Verify the source and build before trusting a package. Do not grant unnecessary system permissions.

If you suspect a compromised credential, revoke it at the provider and remove the associated Keychain entry.

## In-app updates (1.7+)

The updater only accepts stable releases from this repository and the exact architecture ZIP, checks the API's SHA-256 digest and size, limits archive contents, verifies the app bundle identifier, version, architecture, and macOS code signature, and preserves an existing Developer ID team. GitHub ad-hoc signatures verify bundle integrity, not a publisher identity; trust still depends on the GitHub repository and HTTPS. Updates require explicit in-app approval and a writable app location. An unprivileged helper waits for Vanta to exit, atomically swaps the bundle, and retains the old copy until launch confirmation. No administrator escalation, shell downloaded from a server, or quarantine bypass is used.
