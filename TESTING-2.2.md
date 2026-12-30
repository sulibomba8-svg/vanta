# Vanta 2.2 testing

Run bash test-agent.sh and bash build-macos.sh on macOS. The Intel build passed the integration, self-test, layout and update package checks. The Apple Silicon build was cross-compiled.

The layout test took 1.54 seconds locally versus a 2.38-second median for 2.1. It did not reach the 0.7-second goal. This test exercises more than startup. Network, capture, actual speech and desktop input latency were not measured.

Before relying on automation, test mouse takeover and resume, screen permission recovery, multi-display markers, microphone interruptions and early speech on a real Mac. Screenshot processing remains the fallback. The provider does not receive a continuous video stream.
