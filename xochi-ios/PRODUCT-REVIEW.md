# Xochi iOS build 8 product review

**Ship to local playtesting and a closed TestFlight beta when signing clears. Hold the broad release.** The first player decision is concrete. A marigold flag and boat name identify La Fiesta while she’s moving, and Xochi can jump before the delivery clock starts. The held thumb across Trenza’s two camera turns and the same sung recording through a miss are release criteria. [Gameplay recording](tests/captures/salta/Xochi-La-trenza-del-canal.mp4)

The iPhone 12 mini simulator showed the first playable HUD in 15.3–16.0 seconds on a fresh install and 2.6–3.3 seconds on relaunch. A real OS tap produced a visible jump and landing. The simulator then completed 18 races in ten minutes and kept the recording playing through all 36 misses. One race exceeded both proposed frame targets.

| Decision | Evidence required for broad release |
| --- | --- |
| Time to first jump | On a lower-end supported iPhone, time a signed first install from tapping the app icon to seeing movement in response to a thumb. Proposed targets are 5 seconds on first install and 3 seconds on relaunch. |
| Sustained play | On that phone, visit each delivery three times in ten minutes. Record settled and peak footprint, thermal state and active frame intervals at the start and end. Aim for p95 at or below 20 ms, p99 at or below 33.3 ms and zero intervals above 100 ms in active play. Watch both camera turns for a missed input and listen through at least one splash in each view. |
| An unaided first delivery | Observe five English- and Spanish-speaking newcomers. The proposed target is four reaching La Fiesta within 30 seconds of gaining control. Watch whether a player who misses starts again and whether a held thumb carries them through the first paper arch. |

For the first-session test, hand over the phone on its home screen. Use “Play Xochi for two minutes as you normally would” or “Juega Xochi durante dos minutos como lo harías normalmente.” Start the onboarding timer when movement first responds. Record the first landing, first retry and any request for help before asking what the player thought the delivery required.

The current binary requires iOS 26. The iPhone 12 mini was unavailable for an on-device test. Human onboarding and signed-device measurements are still open. Victor owns the release decision. [Build and test results](TEST-RESULTS.md) · [TestFlight status](ios/TESTFLIGHT-UPLOAD.md)
