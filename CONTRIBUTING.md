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

## Release benchmarks

Record comparable initial interface, full layout and simulated replacement times. Report median, P95, sample counts and limitations. Speed changes are advisory and have no minimum improvement threshold.

1. Check out/materialize the previous public tag without modifying the working branch. Build both with the ordinary native `build-macos.sh` script and extract their executables from the resulting ZIPs.
2. Build the identical frozen dispatch fixture against each source tree:

   ```bash
   bash build-release-benchmark.sh /absolute/path/to/previous-source /absolute/path/to/previous-dispatch
   bash build-release-benchmark.sh "$PWD" /absolute/path/to/candidate-dispatch
   ```

3. Run the comparison on the same Mac without concurrent build work:

   ```bash
   python3 performance-gate.py --baseline-version PREVIOUS --baseline-commit PREVIOUS_COMMIT \
     --candidate-version NEXT --baseline-binary /absolute/path/to/previous-binary \
     --candidate-binary /absolute/path/to/candidate-binary \
     --baseline-dispatch /absolute/path/to/previous-dispatch \
     --candidate-dispatch /absolute/path/to/candidate-dispatch \
     --report PERFORMANCE-NEXT.json
   ```

4. Publish the measured changes, including regressions. CI verifies the version, sample counts, fixture and production source digest. Both packages and the functional tests must pass.

The fixture measures dispatch to an injected provider transport. Network latency, audio and screen capture require separate tests.

## Public release summary

Write plain-language bullet points in RELEASE-<version>.md. Explain visible changes, fixes, and any setup required. Run `python3 update-status.py` and commit the updated README with the release. The same bullets appear on the homepage and GitHub Releases. Keep past versions in the changelog. Review documentation links and remove stale version references.

Update ROADMAP.md as requests change. Add missing items under the relevant milestone, carry unfinished work forward, and move only verified results into the current release summary. Update the release heading and notes link before refreshing the homepage.
