# Vanta contributor instructions

- Work incrementally on `main`; preserve the native macOS stack and existing safety/privacy protections. Do not publish unless requested by the maintainer.
- Measure initial interface, complete layout and simulated replacement against the previous public version. Use at least nine interleaved UI pairs and three paired ten-instruction runs. Report medians, P95, failures and synthetic scope. Timing changes are advisory. Retain raw results, disclose regressions and preserve the workloads.
- Compile both versions' replacement harness with the same unchanged `Tests/ReleaseBenchmark.swift` fixture and compiler flags. Run production startup and complete layout tests on both optimized native executables. Run measurements serially without concurrent builds. Do not compare timings from unrelated hosts as proof.
- Run `bash test-agent.sh`, both architecture builds, package verification and relevant new tests. Record device limitations honestly. Preserve screenshot fallback, user consent, and cancellation.
- Save `PERFORMANCE-<version>.json` from `performance-gate.py`; the release workflow verifies the three medians and source digest. Update release notes, changelog, README, current public download links, and roadmap for every release.
