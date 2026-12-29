# Vanta 2.0 engineering milestone

Public downloads stay on 1.9. The release job requires matching release notes. Add RELEASE-2.0.md only after live acceptance and refresh the installation links in the same commit.

## Run on macOS 14 or later

Use a test account with a disposable document. Quit other copies. The bundle ID is shared with 1.9. Ad-hoc rebuilds can require macOS authorization again.

1. Run `bash test-agent.sh` for the native fixture checks, then `bash build-macos.sh`. Extract the matching ZIP in dist and open Vanta.app. Leave Trusted Mode off.
2. Open the gear → Intelligence. Choose a vision model and test the connection. Optional Fast routing uses local comparison results for the same endpoint.
3. With the eye off, try “Open Notes”. Check focus. Under Vision, run Test screen capture. Try the display picker separately. Compare a unique disposable onscreen phrase with the model response. Repeat after relaunch with persistent permission and after switching displays.
4. Request a short edit in a blank document. Pause at approval, switch windows and resume. Expect fresh planning and approval. Switch focus during typing and check that input stops. Inspect the result before retrying any unverified action.
5. Queue a question, then say “Actually, open Notes” during planning. Check that the old reply and queue are discarded. Try “stop and open Safari” and test microphone noise and playback overlap separately. The Stop session button also shuts off sensors.
6. Ask a parallel text question under Agent. Cancel it while the foreground task proceeds. Check Memory with two projects and review Performance for timings, resource samples and stale events.
7. Repeat on native Apple Silicon and Intel. Measure cold and warm capture, first transcript, first provider response and action latency over repeated runs. Exercise long sessions, connection failures, revoked permissions and update rollback.

## Current boundaries

AgentSession retains a paused goal, step count, eight observations and a 60-event timeline in memory. Resume replans. One desktop task owns input. A separate text question can run concurrently. No recovery across relaunch. A changed image cannot confirm a click or prove the whole goal succeeded.

Capture remains request-driven. Identical frames can reuse OCR within a task. Continuous region tracking, full duplex speech, cloud speech providers, parallel GUI control and cross-provider routing are outside this milestone. Echo suppression can discard speech over playback. Project preferences do not isolate conversation history.

The compiled fixture uses a delayed test provider. It cannot validate real microphones, screen authorization, provider quality, actual desktop actions or sustained latency. Complete the live checks above before release.
