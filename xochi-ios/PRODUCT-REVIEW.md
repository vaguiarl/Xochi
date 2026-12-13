# Xochi iOS build 25

**Ready for a private iPhone playtest.** The [checks and signing verification](TEST-RESULTS.md) passed. Test a quick camera tap as soon as La Fiesta appears and again after relaunch. The simulator sometimes missed that first tap. The new route gives experienced players a reason to learn a second jump. A desktop play agent delivered on attempt three and still had both helmets to chase. The agent paused between gestures. Test the second arrow at full speed on an iPhone before drawing conclusions about difficulty.

The agent saw a prompt for the next gold flower while colliding with the second crow. La Crecida now holds the crow instruction until Xochi passes him. The next approach after a body hit points to the safer double jump. The [crossing test](tests/crecida_spec.gd) checks both messages and the [playtest plan](../design/soundtrack/JADE_AUTORUN.md#the-next-crossing) describes what to watch on the phone.

# Xochi iOS build 24

**Personal TestFlight after device-package and native control checks. Hold the public launch.** The short run now offers a reason to replay. A regular jump can catch a marigold that a double jump sails over. A pair of crow bounces can save about half a second. A test driver landing either route tells us that both work. It takes an unaided player choosing another run to tell us if the difference is fun.

The opening offers the same adventure in two ways. Tap Auto-run and Xochi takes the first boat, or steer her there. On the four timed deliveries the switch turns off after a fall, so a player who puts the phone down can pick it up again with the bouquet intact. The clock keeps running. Jade Run waits for the next start, and the song continues in both cases.

Before going public, keep the original physical-phone and newcomer checks below. For the first boat, record which control the player chose. For the second boat, look for a deliberate jump. In Jade Run, check whether a player who misses the gold understands that the dahlias can still reach the band. See the [replay test and evidence](../design/soundtrack/JADE_AUTORUN.md) and [App Store listing draft](ios/APP-STORE.md).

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
