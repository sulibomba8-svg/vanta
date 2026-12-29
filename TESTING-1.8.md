# Vanta 1.8 verification

- Intel native compilation, self-tests (including interruption token and echo filtering), signature and update ZIP verification.
- Apple Silicon architecture is cross-compiled and verified by the release workflow. Native Apple Silicon runtime testing is separate.
- Manual device checks still needed: speak over playback in quiet/noisy environments and with headphones; try a word matching playback, which may be suppressed; verify clean recognition after interruption; grant and revoke screen/microphone permissions, relaunch, and confirm explicit Stop prevents restoration.
- Queue checks on a live provider: submit five follow-ups while thinking; cancel current, clear queue, trigger a provider error, change provider, switch screen off, and confirm that queued model-planned desktop actions require review.
- Verify optional launch at login via macOS Login Items. Verify the full 1.7 → 1.8 upgrade with a real installed app and permission continuity. Ad-hoc signing cannot guarantee that macOS preserves privacy permissions across updates.
