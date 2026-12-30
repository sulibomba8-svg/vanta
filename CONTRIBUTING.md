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

## Mandatory speed gate for public releases

Every release must improve **all three** comparable medians by at least 2%: initial interface smoke, complete interface layout, and simulated instruction replacement dispatch. Keep the workloads and original assertions intact. Run both versions sequentially on the same graphical Mac; report P95, sample counts, raw latencies, and limitations.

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

4. A failed result blocks publication. Optimize the production implementation, rebuild and rerun without weakening the fixtures. Record the exact evidence and keep both architecture builds and integration tests passing. CI validates the evidence against the candidate source digest and current public version; it does not pretend to rerun graphical benchmarks on a headless release runner.

The fixture only measures local dispatch to an injected provider transport, not live network/audio/capture latency.

**One-time 2.4 exception:** the maintainer authorized publication despite the measured full-layout regression. The evidence still marks the gate failed. CI permits only the 2.3 → 2.4 exception; future releases must pass.
