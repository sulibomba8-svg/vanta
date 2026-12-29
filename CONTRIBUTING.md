# Contributing to Vanta

Contributions to the native macOS assistant are welcome.

## Getting started

1. Fork and clone the repository.
2. Use macOS 14 or newer and Apple Xcode Command Line Tools.
3. Run `bash build-macos.sh` to compile, verify the signature and run self-tests.
4. On a graphical Mac, extract the result and run the application's `--layout-test` option to check the layout.
5. Test the change manually on a disposable task with a non-sensitive screen and your own API key.

Keep changes focused, document behavior and limitations, and include reproduction or test steps in your pull request. Use the GitHub issue tracker for bugs and feature proposals. Never include a real API key, private screenshot or credentials.

## Priorities

- Reliability and accessibility of the minimal native island.
- Low-latency, cost-conscious model requests.
- Voice and screen compatibility across Intel and Apple Silicon.
- Stronger cancellation, prompt-injection defenses and predictable desktop actions.
- No required third-party desktop runtime, and no silently persistent automation.

Be respectful of other contributors. Harassment, personal attacks, and sharing private data are not welcome. Contributions are subject to the repository's MIT license.
