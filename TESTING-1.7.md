# Vanta 1.7 verification

- Baseline: Vanta 1.6 public main, prior Intel build passed; native Apple Silicon workflow was cancelled while queued, blocking public release. Repaired release build script to explicitly target both architectures.
- Local Intel compilation, bundle signature, and self-tests passed, including numeric version comparison, expected download URL and architecture, digest requirements, archive path constraints, redirect host constraints, atomic swap and swap-back on test files.
- Updater checks GitHub SHA-256, size, ZIP paths, app identifier, Mach-O CPU type, version and code signature, preserves existing signing team, and waits for process exit before swapping.
- Apple Silicon cross-compilation can produce an architecture-correct package on Intel but cannot run native runtime tests on that machine.
- Real install/restart, app-management permission denial, missing/damaged asset, launch failure and rollback must be verified on installed applications on both architectures. No live GitHub update or installed-app replacement is claimed tested here.

- Local Apple Silicon cross-compilation, architecture check and code signing succeeded; native arm64 execution remains untested.
- Local Intel UI layout smoke test passed.
- A standalone verification harness ran the 1.7 updater's actual ZIP inspector, extraction, bundle identity, architecture, version and code-signature checks against the locally packaged Intel ZIP and passed.
- GitHub 1.6 repair workflow 52598636867 published both ZIPs; the 1.6 release was observed as Latest with both checksums.
