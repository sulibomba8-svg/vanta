# Vanta 1.7

A major quality-of-life beta update for macOS 14 and later.

- Install new versions directly inside Settings → Updates, without opening a browser or dragging ZIPs into Applications.
- The updater checks the official release metadata, SHA-256 checksum, download size, bundle identity, architecture, version and code signature before replacement.
- Vanta restarts automatically after approval. The original app is retained until startup is confirmed; the updater attempts rollback if the new app cannot launch.
- Release builds support explicit Intel and Apple Silicon targets to avoid stalled runner queues. Cross-compiled packages are signature-verified but still require native runtime testing.
- All 1.6 features are included, including hands-free “Vanta stop” interruption, memory, screen intelligence and the expanded command center.

**First installation:** upgrade from 1.6 or older by downloading this version once. Future compatible updates can be installed from within Vanta. A writable application folder is required, and macOS may still request app management or privacy permissions. Builds remain ad-hoc signed and unnotarized. Actual installed-app update and live voice behavior still require real-device verification.
