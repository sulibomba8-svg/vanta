# Vanta contributor instructions

- Work incrementally on `main`; preserve the native macOS stack and existing safety/privacy protections. Do not publish unless requested by the maintainer.
- Every public update must pass the three-metric performance gate against the immediately previous public version on the same graphical Mac: initial interface smoke, complete layout, and simulated latest-instruction replacement dispatch. Require at least 2% lower median latency on **each**, with at least 9 interleaved UI trials and 3 paired ten-instruction dispatch runs. Report P95, failures and actual vs synthetic scope. Never publish a failing candidate, alter benchmark assertions, remove visible functionality, omit real costs, or cherry-pick samples to pass the gate. Retain raw results.
- Compile both versions' replacement harness with the same unchanged `Tests/ReleaseBenchmark.swift` fixture and compiler flags. Run production startup and complete layout tests on both optimized native executables. Run measurements serially without concurrent builds. Do not compare timings from unrelated hosts as proof.
- Run `bash test-agent.sh`, both architecture builds, package verification and relevant new tests. Record device limitations honestly. Preserve screenshot fallback, user consent, and cancellation.
- Save `PERFORMANCE-<version>.json` from `performance-gate.py`; the release workflow verifies the three medians and source digest. Update release notes, changelog, README, current public download links, and roadmap for every release.

The maintainer explicitly approved a one-time 2.4 release exception for the slower full-layout result, recorded in PERFORMANCE-2.4.json. It does not apply to 2.5 or later.
