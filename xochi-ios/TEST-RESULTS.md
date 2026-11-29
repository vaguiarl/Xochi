# iOS build 0.1.0 (19) · Cross the canal in side view

From La Fiesta’s near deck, a diagonal one-thumb jump carries Xochi through the middle row onto El Sol’s far deck. Her body gets smaller through the arc, her shadow follows the landing underneath, and the exposed wooden deck and floral canopy show their actual widths. The canopy reveals her face and feet where she passes behind its painted arch. Flowers, musicians, foes and stop markers occupy their corresponding places across the water. [Watch the uninterrupted crossing](ios/build/rows-19/rules/La-Fiesta-to-El-Sol.mp4) · [Six frames from the jump](ios/build/rows-19/rules/flowers-three-rows.jpg)

The same input with a midair camera switch landed on the same tick. The two runs matched on all 70 physics ticks, including position, velocity, lane, jump budget and order. A runner who covered the same longitudinal distance while staying in the foreground missed El Sol and returned in 17 ticks with the bouquet and the same advancing vocal. Both screen widths passed. Lean proves the depth order, positive scales across the banks, height ordering of a jump and how a physical lane interval maps to a deck on screen. Its executable checks the drawing formula at five lanes and two heights in Godot and runs the crossing. [Lean rules](tests/physics/SideRows.lean) · [Release-pack crossing](ios/build/rows-19/final/side_rows_spec.log) · [Widescreen](ios/build/rows-19/final/side_rows_spec-wide.log)

The gamer’s full Jade Run took 25.35 s. Xochi landed on Amor’s raised roof, delivered the dahlias, and missed the first boat on replay. Her side view survived the miss, and the recorded audio stayed aligned with the original *Salta* vocal through the switches and splash. [Full run with sound](ios/build/rows-19/gamer/side-rows-race.mp4) · [The opening quay in builds 18 and 19](ios/build/rows-19/gamer/same-quay.jpg)

On an M1 Mac at 1152 × 648, the release pack averaged 59.92 fps across the 24.867 s route. Six camera switches took 16.59–17.41 ms. The p95 frame interval was 16.91 ms. One frame at 3.93 s in rear view took 49.90 ms. The median process footprint was 333.0 MiB on this run. A second full delivery averaged 59.91 fps with a 16.98 ms p95 and a 319.5 MiB median footprint. Its two frames over 25 ms fell in the first 0.11 s (51.43 and 32.86 ms). All six switch frames took 16.25–17.31 ms. The device game pack is 40,816,840 bytes, 7,900 bytes larger than build 18. [Frame timings and footprint](ios/build/rows-19/perf/19-full-summary.json) · [Repeat run](ios/build/rows-19/perf/19-repeat-full-summary.json) · [Switch timings](ios/build/rows-19/perf/cut-frames.txt)

Native touches on the iPhone 12 mini simulator steered Xochi onto La Fiesta in side view. She collected the marigolds, splashed, and still held the same order after switching to canal view. In a separate Jade Run she carried the dahlias through Mercado, finished in 25.72 s and started the next race with one tap. Both XCTest cases passed on iOS 26.5. The paired physical iPhone was offline. [Marigold pickup](ios/build/rows-19/final/native/boarding.jpg) · [Native delivery](ios/build/rows-19/final/native/fiesta.jpg) · [Native touch results](ios/build/rows-19/final/native/xctest.log)

# iOS build 0.1.0 (18) · One race in two views

The player can tap the camera button before starting, on a moving deck or during either jump on Salta and the five delivery courses. A second finger can turn the camera while the first keeps steering. The first manual choice takes priority over Trenza’s paper-arch camera cues for the rest of that stage, including a miss or replay. The side-view band shows the landing width and Xochi’s position across the water. For a roof pickup or basket, it shows that target’s narrower reach. [Player controls](README.md) · [Two-view playthrough with the original vocal](ios/build/views-18/gamer/jade-two-views.mp4)

Lean proves that a valid release emits one switch, two switches restore the angle, and adding camera events preserves the world for any sequence of game-coordinate physics steps. Godot checks the phase table against the model and separately exercises actual finger input, collisions and audio. On Jade Run at both tested widths, rear-only, side-only and five-switch runs with the same gestures matched on every one of 1,459 measured physics ticks. All three stomped both helmets and delivered in 24.333 s. An actual water miss took 17 ticks to return with the same playback. [Lean rules](tests/physics/Perspective.lean) · [Release-pack replay](ios/build/views-18/final/camera_switch_spec.log) · [Wide replay](ios/build/views-18/final/camera_switch_spec-wide.log)

The gamer finished a six-switch delivery in 25.35 s, matching their previous run with the same movement. Another run switched to canal view while descending onto a helmet, spent the restored air jump, picked up the flowers and finished in side view at 24.93 s. The hidden cross-canal distance was initially hard to read. The updated HUD teaches the gold dot and jade band on the first side-view visit. The reviewer also caught missing landmarks in Mercado and Faroles. The final side view shows the flower buoy ahead of La Fiesta and the lamps on Amor and the terrace. Overshooting Trenza’s bridge now sends the runner back to the arch in both manual views. [Gamer notes](ios/build/views-18/gamer/notes.md) · [Market buoy](ios/build/views-18/rules/market_canal-side-review.jpg) · [Lantern terrace](ios/build/views-18/rules/lantern_canal-side-review.jpg) · [Side-view handoff](ios/build/views-18/gamer/c1/helmetfinishend.png)

On an M1 Mac at 1152 × 648 with a warm Metal shader cache, the first side-view switch originally occupied a 146.60 ms frame. The delivery scene now loads the three hull paintings with its other resources and draws the side scene behind the canal at the starting quay. On the repeated six-switch route, the cut frames took 16.25–17.17 ms, including 16.70 ms for the first. The full delivery averaged 59.99 fps, with a 17.08 ms p95, a 19.76 ms maximum and a median process footprint of 313.1 MiB. Two intervening attempts stayed at the starting quay and were excluded from this comparison. A separate first-present test tapped the button as soon as it appeared on Jade Run and Trenza. The selected view and the waiting clock survived the warmup. Desktop frame times and memory describe this Mac. [Switch measurements](ios/build/views-18/perf/first-cut.txt) · [Full run](ios/build/views-18/perf/18final-c-full-summary.json) · [First-frame touch](ios/build/views-18/rules/early-trenza.log)

On the iPhone 12 mini simulator, native touches switched the view at the florist without starting the clock, jumped and collected marigolds in Flower Run, and switched during a Jade Run delivery. Xochi brought the dahlias through Mercado and finished in 25.67 s before starting the next run with one tap. Both XCTest cases passed. The final 40,808,940-byte device game pack grew by 11,448 bytes from build 17. It matched the archive and distribution-signed IPA. The paired physical iPhone was offline. [Native side view](ios/build/views-18/final/native/mercado-side.jpg) · [Native delivery](ios/build/views-18/final/native/fiesta.jpg) · [XCTest log](ios/build/views-18/final/native/xctest.log) · [Signed package](ios/build/views-18/final/verified-package.txt)

# iOS build 0.1.0 (17) · A full chorus on the canal

A fresh tap starts the race and Victor’s original sung *Salta* at 0:34. Xochi collects the dahlias on Amor around the first hook, carries them onto the chinampa and takes either La Luna on the left or a second jade helmet over open water on the right. After Lucero the route bends back toward Azucena. The final jump crosses open water to the family, flower basket and band. The seven added boats have distinct named arches and roof colors. The three papel picado lines, musicians and family follow the live music. [Soundtrack cues](../design/soundtrack/README.md) · [Final jump in six frames](ios/build/chorus-17/gamer/last-jump.jpg)

The matched ordinary route handed over the dahlias on landing at 24.867 s of play, 0.037 s after the measured 58.83 s return of the band in the source performance. The two-helmet line delivered in 24.333 s. The player can brake or land early, and later attempts play through whichever phrase is underway. The two lines passed at both tested widths. The final jump can miss. A splash reset in 17 physics ticks and the existing music playback kept advancing. A complete run uses its own local record, leaving the five-second course's previous best intact. All four objective cues and the result panel fit in English and Spanish at both widths. [Routes and replay](ios/build/chorus-17/ship/jade_route_spec.log) · [Wide route](ios/build/chorus-17/ship/jade_route_spec-wide.log) · [One-thumb controls](ios/build/chorus-17/ship/jade_run_input_spec.log) · [Bilingual HUD](ios/build/chorus-17/ship/layout.log)

After a long final double jump, the camera holds on the receiving family while Xochi finishes farther along the quay. Xochi, the baby, the receiving dancer and basket all projected inside the visible screen and below the result panel at nine landing positions on both tested widths. [Narrow framing and opening jump](ios/build/chorus-17/ship/jade_roof_flow_spec.log) · [Wide framing and opening jump](ios/build/chorus-17/ship/jade_roof_flow_spec-wide.log)

The independent gamer entered the standard game with an isolated save and supplied a single simulated thumb on the desktop Metal renderer. The first miss came from holding the left line as the boats turned right. On the next attempt the gamer corrected earlier, then spent the second jump at Azucena. The full crossing ran in one take with stereo game audio. The middle crow also delivered a genuine side hit and a helmet hint on a separate attempt. [Watch the full race](ios/build/chorus-17/gamer/full-chorus-jade-run.mp4)

The iPhone 12 mini simulator on iOS 26.5 took native touch events through the stage picker, across the boats to Amor, around the chinampa, and off Azucena using a final air jump. The simulator recorded a 25.68 s delivery and the subsequent one-tap replay. The first Flower Run also passed its native jump, steering and marigold pickup check. The recorded jump rose 23.8% of the screen height. [Native jump frames](ios/build/chorus-17/ship/native/native-jump.jpg) One earlier camera revision let a 25.73 s landing outrun the family. The revised native shot keeps the basket, baby and musicians in view. Xochi partly overlaps a musician after this deep landing. The ordinary gamer finish shows her beside the receiver. The paired physical iPhone was offline. The gamer and independent product reviewer recommended personal TestFlight. [Native delivery](ios/build/chorus-17/ship/native/fiesta.jpg) · [Native test receipts](ios/build/chorus-17/ship/native/xctest.log) · [Gamer notes](ios/build/chorus-17/gamer/notes.md) · [Product review](ios/build/chorus-17/pm/review.md)

The distribution-signed IPA and device archive matched the tested release pack, 40,797,492 bytes. The chorus added 4,176 bytes to the build 16 game pack. All seven song streams and eight effect streams retained their previous hashes. [Signed package verification](ios/build/chorus-17/ship/verified-package.txt) · [Audio hashes](ios/build/chorus-17/ship/songs.log)

An Apple M1 Mac ran the shipping pack through an uninterrupted 24.867 s delivery at 1152 × 648 on Godot’s mobile Metal renderer, capped at 60 fps. Across 1,492 frames it averaged 60.01 fps, with p95 17.43 ms, p99 17.93 ms and a maximum interval of 23.88 ms. Peak process footprint was 298.9 MiB. The matched opening used about 12 MiB more median process memory than build 16. These timings concern desktop Metal. [Matched benchmark](ios/build/chorus-17/perf/README.md)

# iOS build 0.1.0 (16) · Keeping momentum onto Amor

The gamer’s early left/up flick took off at about 2.8 s in Jade Run. On the build 15 release pack it landed on the deck beneath the flowers. Xochi ran under the roof and the HUD asked her to reverse at 5.9 s. In build 16, Amor approaches El Sol with a lower, longer flower canopy. Its painted stripes, poles and one-way platform follow the same dimensions. The identical uninterrupted gesture carried Xochi onto the roof at 3.733 s and the dahlias to the fiesta at 5.183 s. The four tested flick times from 2.82 to 3.38 s reached the roof at both screen widths. A deliberately earlier jump reached the lower deck with the order open. On the matched race lines, the boat route took 5.067 s and the helmet shortcut 4.717 s. [Same gesture side by side](ios/build/flow-16/gamer/same-flick-side-by-side.mp4) · [Build 16 delivery](ios/build/flow-16/gamer/final-same-flick.mp4) · [Four roof approaches](ios/build/flow-16/release/jade_roof_flow_spec.log) · [Wide-layout checks](ios/build/flow-16/release/jade_roof_flow_spec-wide.log)

In Jade Run, one planted thumb can flick up, steer immediately from the tip of the stroke, slide down a little and flick again for the air jump. A 70-pixel rightward correction following a vertical flick reached 235 lateral units/s compared with 169 in build 15. A 50-pixel downward pull braked on the next physics tick. Continuing the original upstroke fired a single jump, and lift-and-flick still worked. The normal Flower Run, mixed camera turn and canal foe checks also passed. [One-thumb input](ios/build/flow-16/release/jade_run_input_spec.log) · [Flower Run](ios/build/flow-16/release/one_hand_delivery_spec.log) · [Crow and moth contacts](ios/build/flow-16/release/canal_foe_contact_spec.log)

The result strip leaves the fiesta visible. The camera lifts and turns past Amor’s arch over 0.52 s, while the finish time and replay controls are immediately available. A single press on **Race again** starts the stride at the florist on the same playing recording. After a splash the game still waits for the player’s start tap. The strip fit both tested widths in English and Spanish. The independent player used the rendered Mac game with one simulated thumb and each six-second crossing played continuously. They chose another run and delivered in 5.05 s with a later flick. Both the gamer and the product reviewer recommended personal TestFlight. The arch briefly crosses Xochi on the way in and the reveal clears it by the handoff. [Handoff in the final camera](ios/build/flow-16/gamer/final/approachend.png) · [Result strip bounds](ios/build/flow-16/layout.log) · [Replay and score checks](ios/build/flow-16/release/jade_route_spec.log)

On the iPhone 12 mini simulator, native touch events took Jade Run from the stage picker through the moving boats and onto Amor. Xochi delivered the dahlias in 5.08 s, and the timer advanced on the next race after one tap on **Race again**. The Flower Run test collected marigolds and recorded a jump rising 23.8% of the screen height. Both native tests passed. The simulator and rendered playtest establish the route and touch behavior. The paired physical iPhone was offline. [Native finish](ios/build/flow-16/release/native/native-jade-finish.jpg) · [One-tap replay](ios/build/flow-16/release/native/native-jade-replay.jpg) · [Native test results](ios/build/flow-16/release/native/xctest.log) · [Gamer’s 4.72 s helmet clear](ios/build/flow-16/gamer/final-jade-helmet.mp4)

The route-tested release pack, device archive and distribution-signed IPA contain the same 40,793,316-byte game pack, 1,024 bytes larger than build 15. The seven music tracks and eight effects retain their build 15 hashes. [Verified signed package](ios/build/flow-16/release/verified-package.txt)

# iOS build 0.1.0 (15) · Boarding the passing trajineras

Flower Run and Jade Run check for a nearby moving deck as Xochi runs off the front of a quay or boat. A steady up-left drag on the opening Flower Run produced a short physical jump and landed Xochi on La Fiesta with the marigolds at 1.183 s. The same gesture boarded at eight different starting phases. The same thumb can flick to jump higher before the edge or make an air jump after the hop. Braking, reversing, choosing a different lane, and trying to run across wide water all preserved player control. The landing check uses the moving hull and its future lane. The assist applies no steering or positional correction. [Opening pickup](ios/build/trajinera-15/release/flower_auto_board_spec.log) · [Eight start phases](ios/build/trajinera-15/flower-start-times.csv) · [Jade input checks](ios/build/trajinera-15/release/jade_auto_hop_spec.log)

In Jade Run, La Fiesta and El Sol drift across the canal on different counts and carry a grounded rider sideways. Six rightward drags between 0.30 and 0.60 seconds boarded both boats with the thumb lifted. The shortest and longest inputs each carried Xochi over 40 lateral units on the first boat. The matched deck run needed one deliberate flick for Amor’s roof, delivered in 5.233 s and left the jade helmet open for a 4.883 s shortcut. A deliberate miss reset in 17 physics ticks while *Salta* continued on the same playback. The arch on the first boat and its display name both read **La Fiesta**. [Tested gesture durations](ios/build/trajinera-15/deck-steering.csv) · [Wide route and retry](ios/build/trajinera-15/release/jade_route_spec-wide.log) · [Recorded boat route with music](ios/build/trajinera-15/jade-auto-decks.mp4)

The independent gamer tried the same opening gesture on the released build 14 and on the revised crossing. At 1.6 seconds the old route had dropped Xochi beside the near deck. The revised route put her aboard, and after one right nudge she could lift her thumb through the first two transfers. She then flicked for Amor and delivered in 5.17 s. The tester played the rendered Mac game with one touch and a pause between the boat and roof decisions. A shallow approach outside the deck could still look very close from behind. The product review recommended personal TestFlight after the native and signed-package checks. [Gamer’s delivery](ios/build/trajinera-15/gamer/two-boat-run.mp4) · [Same gesture at phone size](ios/build/trajinera-15/gamer/same-steer-phone.jpg) · [Gamer notes](ios/build/trajinera-15/gamer/gamer-notes.md)

On the iPhone 12 mini simulator running iOS 26.5, XCTest collected the marigolds using one slow diagonal drag in Flower Run. In Jade Run, a single horizontal nudge held for 0.40 s left Xochi on the moving deck at race time 2.0 s. A separate upward flick still produced a 23.7% screen-height jump and landing. Both native tests passed. The paired physical iPhone was unavailable. The signed release game pack matched the route-test pack and measured 40,792,292 bytes, 2,448 bytes more than build 14. The seven music tracks and eight effects retain their build 14 hashes. [Native deck screenshot](ios/build/trajinera-15/release/native/native-boat.jpg) · [Marigolds in hand](ios/build/trajinera-15/release/native/native-marigolds.jpg) · [Native input tests](ios/build/trajinera-15/release/native/xctest.log) · [Signed package](ios/build/trajinera-15/release/verified-package.txt)

# iOS build 0.1.0 (14) · Jade Run

Open **Pause → Canal stages → Jade Run · Auto-run** from Flower Run. A fresh tap starts the race. On both 1280 × 720 and 1560 × 720 the decks and jade helmet routes entered at 340 units per second. A downward stomp raised the speed to 493, restored the air jump, and sent a short trail of cempasúchil petals behind Xochi. The burst eases off over 0.70 seconds. A downward brake cancels it in one physics tick. The decks reached the flower pickup at 4.633 s and the fiesta at 5.333 s. The helmet route reached the pickup at 4.067 s and delivered at 4.883 s. These are matched touch sequences. At both widths Xochi’s crown had 16.6% of the screen above it at the apex and Amor and the landing ring were visible. [Recorded helmet run with the Salta vocal](ios/build/jade-run/qa/jade-helmet-to-amor.mp4) · [Wide apex comparison](ios/build/jade-run/art/framing/apex-wide-comparison.jpg) · [Wide approach behind Amor](ios/build/jade-run/art/framing/under-roof-wide-comparison.jpg)

A deliberate water miss returned control in 17 physics ticks. The boats stayed at the same starting positions until the next tap, and the existing Salta playback continued. Five overlapping windows of the recorded retry tracked the original sung master continuously. A best time survived a fresh process and recovery from a damaged primary record. Personal bests for Jade Run have their own save file. [Route and retry test](ios/build/jade-run/fast-14/jade_route_spec.log) · [Wide layout](ios/build/jade-run/fast-14/jade_route_spec-wide.log) · [Input checks](ios/build/jade-run/fast-14/jade_run_input_spec.log) · [Recorded Salta match](ios/build/jade-run/qa/retry-music.csv)

The independent gamer chose to replay after trying the deck route. In the faster revision it stomped the helmet, saw the petals and the right deck sweep away, and braked too late for Amor’s roof. It spotted Xochi on the lower deck, jumped back up and delivered in 7.47 seconds. It wanted another run to land cleanly the first time. This was rendered desktop play with one-finger input and pauses between gesture decisions. The product reviewer recommended personal TestFlight once native input passed and the signed pack matched. Identifying the small gold plume at speed on a physical phone is still an open playtest question. [Gamer’s recovery with audio](ios/build/jade-run/gamer/fast/jade-helmet-and-recovery.mp4) · [Gamer notes](ios/build/jade-run/gamer/fast/follow-up.md)

XCTest on the iPhone 12 mini simulator (iOS 26.5) opened Jade Run through the regular stage picker, read a stopped clock, tapped the world, flicked up and read a running clock. On the ordinary starting quay, a native one-thumb flick produced a 23.9% screen-height rise followed by a landing. The paired physical iPhone was offline. The release game pack measured 40,789,844 bytes, an increase of 119,900 bytes over build 13. Its SHA-256 matched the archive and distribution-signed IPA. All seven music tracks and eight sound effects match the previous build. [Native touch tests](ios/build/jade-run/fast-14/native/xctest.log) · [Measured first jump](ios/build/jade-run/fast-14/native/jump-result.json) · [Distribution package](ios/build/jade-run/fast-14/verified-package.txt)

# iOS build 0.1.0 (13) · one-hand canal playtest

A fresh save opens in one-hand mode. The release-pack input test completed both Flower Run deliveries in 19.48 seconds, including a deliberate water miss and a 17-tick recovery on the same playback. On La trenza del canal the same thumb kept Xochi moving through the first camera turn and performed a double jump. The button layout also completed the opening delivery. [One-hand run](ios/build/canal-stomps-13/final/one_hand_delivery_spec.log) · [Route checks](ios/build/canal-stomps-13/routes/)

The independent gamer used the rendered Mac game and one-finger touch events. It reached the florist, jumped into the underside of a Crowquistador on the approach to Amor, and respawned with the first bouquet delivered. On its next attempt a double jump overshot Amor. A single jump from the edge of the quay picked up the dahlias. The completed run took 16.23 seconds against the boatman’s 15.00. The tester paused between decisions and played the recorded approaches continuously. The direct audio mix matches the progression of the Salta master through the crow retry. [Crow contact with sound](ios/build/canal-stomps-13/gamer/first-amor-attempt.mp4) · [Double-jump overshoot](ios/build/canal-stomps-13/gamer/amor-overshoot.mp4) · [Single-jump pickup](ios/build/canal-stomps-13/gamer/amor-retry-single-jump.mp4) · [Recorded music match](ios/build/canal-stomps-13/crow-retry-music.txt)

Both the crow and the moth take a stomp from above, bounce Xochi, and return her air jump. Contact from the side, descending side or underneath triggers one checkpoint retry. A nearby lane and a grounded trajinera deck are safe. The test covered replay, the original playback and English and Spanish hit cues. Both stomps were also performed from normal course entry with one-thumb gestures. Farolilla’s old black card reproduced using the earlier iOS resource pack on desktop OpenGL. The revised pack shows her painted body on both desktop OpenGL and Metal. [Collision checks](ios/build/canal-stomps-13/final/canal_foe_contact_spec.log) · [Two in-course stomps](ios/build/canal-stomps-13/routes/playable.log) · [Rendered moth comparison](ios/build/foe-rules-14/art/moth-render-comparison.png)

The gamer’s hardest judgment was whether Xochi was over Amor or still over water. The revised marker uses a solid marigold ring over a landable surface and a broken turquoise ring over water. On the replay the tester called the transition with 9.1 to 9.0 seconds left, then collected the dahlias with 8.6 seconds left and finished both deliveries in 27.33 seconds. On another attempt a late second jump carried Xochi beyond the deck. The ring shows what is under her feet at that instant. The independent gamer and product reviewer recommended build 13 for personal TestFlight. [Replayed Amor crossing with audio](ios/build/canal-stomps-13/gamer/revised/amor-revised-single-jump.mp4) · [Three frames from the gamer’s jump](ios/build/canal-stomps-13/gamer/revised/amor-water-to-deck.jpg) · [Matched ring images](ios/build/canal-stomps-13/landing/amor-landing-comparison.png) · [Gamer notes](ios/build/canal-stomps-13/gamer/PLAY-NOTES.md)

On the iPhone 12 mini simulator running iOS 26.5, XCTest flicked up on open water and the video measured Xochi rising 23.7% of the screen height before landing. A slow drag started the race clock. The distribution-signed IPA passed strict signature verification. Its 40,669,944-byte game pack matched the final route and collision test pack, SHA-256 `ee875133180769b5077e44b5cc777c0ae9378ce5ab0a9c3865f60ebb6128b561`. All packaged audio hashes match build 12. The paired physical iPhone was unavailable. [Native flick](ios/build/canal-stomps-13/final/native/jump-result.json) · [Touch and race clock](ios/build/canal-stomps-13/final/native/xctest.log) · [Signed IPA](ios/build/canal-stomps-13/final/verified-package.txt)

# iOS build 0.1.0 (12) · first canal splash

The first rear-view miss in La trenza del canal exposed a material change from build 10. The nine spray droplets used to draw in the alpha pass with a fully opaque tint. Returning them to that pass keeps the nine droplets in a single draw. The soak now records the worst frame interval during each view’s water recovery.

On the iPhone 12 mini simulator, the ordinary build 11 endurance run recorded a 434.5 ms interval in the first rear-view miss. A separate traced run caught 467.5 ms between the first water contact and the following callback. In a fresh install with only the droplet blend mode changed, the worst interval across that first splash was 49.5 ms. The three full races peaked at 82.7, 44.4 and 43.1 ms. Each completed both misses and both flower handoffs on the original playback. The trace includes ANGLE and Metal rendering work. The comparison isolates the material setting, while the particular operation inside the driver remains undetermined. [Cold comparison](ios/build/product-review/routing-11/stall-alpha/comparison.json)

At 0.120 s into the real walk-off from Mooring2, the original and restored materials produced identical 1560×720 RGB frames on desktop Metal. Hiding the droplets changed 242 pixels in the same frame. [Splash and deck comparison](ios/build/product-review/routing-11/splash-art/splash-and-deck.png)

The unsigned arm64 iPhone app contains 82,943,196 bytes, including a 40,718,020-byte game pack. Both sizes increased by 16 bytes from build 11. SHA-256 matched for all seven packaged recordings. [Archive sizes](ios/build/splash-smoothing/sizes.json) · [Packaged audio hashes](ios/build/splash-smoothing/songs-12.log)

The rebuilt simulator candidate completed five full races in 183.6 s. Ten water recoveries, ten camera turns and ten handoffs preserved the sung Fiesta playback. Every race met p95 ≤20 ms and p99 ≤33.3 ms. The first rear-view splash peaked at 66.6 ms, and the next four peaked at 18.0–22.1 ms. The longest active interval anywhere was 82.5 ms. The Mac was also linking the separate unsigned iPhone archive during part of the first race. [Build 12 race and recovery timings](ios/build/splash-smoothing/soak-12/result.json)

XCTest tapped the jump button in the ordinary simulator app and recorded Xochi rising 23.9% of screen height. The paired physical iPhone 12 mini was unavailable. [Native first jump](ios/build/splash-smoothing/first-jump-12/jump-result.json)

The separate clean race after three visits to each of the four quays measured 19.30 ms p95, 34.03 ms p99 and 74.09 ms worst, with zero active frames over 100 ms. Its p99 was slightly above the 33.3 ms target. Build 12 is installed on the local iPhone 12 mini simulator. [Clean race](ios/build/splash-smoothing/clean-12/result.json)

# iOS build 0.1.0 (11) · custom Godot engine

Both the arm64 simulator and unsigned iPhone Release templates compile two C++ patches against Godot 4.7 revision `5b4e0cb0fd279832bbdd69fed5354d4e5ad26f88`. The PNG/WebP texture loader reuses the first decoded level, reserves the mip chain once, and releases each smaller decoded image before reading the next. GodotPhysics2D omits the redundant same-mode broad-phase setter immediately after shape insertion. Initial pairing, the first bounds update, later moves and real mode changes still run. [Texture loader patch](ios/patches/stream-texture-mips.patch) · [Physics patch](ios/patches/physics-shape-registration.patch)

| Identical benchmark pack, iPhone 12 mini simulator on iOS 26.5 | Previous engine | Patched engine |
| --- | ---: | ---: |
| Peak process footprint during the texture-loading phase | 78.27 MiB | 68.68 MiB |
| Median load of the quay’s WebP mip chain | 299.71 ms | 292.80 ms |
| Median time to insert 2,400 shapes | 8.41 ms | 8.24 ms |
| Texture levels matching the reference decoder on GPU readback | 34 / 34 | 34 / 34 |
| Expected first-contact query hits | 168 / 168 | 168 / 168 |

These are two fresh simulator processes using one benchmark PCK. Single-image controls also ran faster in the second process. The timings do not establish a general speedup. Both engines passed the one-way deck, disable, re-enable, first contact, movement and mode-change scenarios. [Matched engine measurements](ios/build/product-review/routing-11/engine-ab/comparison.json) · [Physics regression](tests/physics/shape_registration.gd)

The Lean 4.35.0 registration model proves that omitting the immediate same-mode setter preserves the modeled tree, mask, pair checks and subsequent move. Its static-to-kinematic witness exercises the separate, necessary setter. The player model covers jump eligibility. All sixteen decision and next-state cases agree with both Godot player versions. Ground and coyote takeoffs preserve the air kick. The moving-boat tests still land 387 and 601 px from the respective early and on-stroke takeoffs. [Registration proof](tests/physics/ShapeRegistration.lean) · [Jump proof and conformance check](tests/physics/Jump.lean)

Reparto, Mercado and Faroles load a 288 KiB sheet with the original stern and canopy details. Trenza and the side routes load the full paintings. Roof sizes, collider positions and arch identities agree on all five checked courses. On M1 Metal, Reparto’s texture allocation fell from 75,446,912 to 66,632,320 bytes. Four fixed 1280×720 views differed at 19–59 pixels each. In five fresh processes per variant, host-side scene construction measured 84.1 → 66.3 ms and first rendered frame after requesting the scene measured 240.6 → 232.7 ms. Rear-only routes also omit the moth’s 2D wing rig. The three hidden side paintings and that rig are checked on fresh route entry. [Matched first-boat view](ios/build/product-review/routing-11/comparison-fiesta.png) · [Atlas verification](tests/texture_policy/boat_motifs.gd)

The unthinned arm64 iPhone archive contains 82,943,180 bytes, versus 82,646,524 in build 10. The seven packaged Suno recordings match build 10 byte for byte. The archive is local and unsigned. [Archive size and hashes](ios/build/product-review/routing-11/sizes.json)

On the iPhone 12 mini simulator (iOS 26.5), the ordinary app responded to a native tap with a jump of 23.9% of screen height. The four-route clean-race fixture measured build 10 → 11 at 18.79 → 19.23 ms p95, 27.52 → 42.50 ms p99 and 80.77 → 82.85 ms worst, with zero active intervals above 100 ms. The first two Flower Run scene frames took 8.92 → 8.78 s. Its texture allocation fell 94.46 → 85.90 MiB. Process peak measured 156.0 → 143.6 MiB and third-visit Trenza settled at 128.0 → 86.5 MiB. Process footprint varied across launches of earlier builds. Build 11 exceeded the 33.3 ms p99 target in this clean race. [Clean race and route visits](ios/build/product-review/matched-build-11/result.json) · [Native tap](ios/build/product-review/native-jump-build-11/native-jump.jpg)

The 206.97-second endurance test completed six races with twelve same-song recoveries. All six met p95 ≤20 ms and p99 ≤33.3 ms. A 434.5 ms frame gap at 16.57 s in the first race’s final rear-view leg recurred near build 10’s 401.5 ms gap at 16.55 s. The candidate warrants local playtesting. This first-race stall and the lack of signed physical-iPhone measurements keep broad release on hold. Peak simulator process footprint during the soak was 168.8 MiB. The separate private mip-size limits were exercised in 52 host cases using the patched loader branch with native codecs and lightweight adapters. [Endurance results](ios/build/product-review/soak-build-11/result.json) · [Size-limit receipt](ios/build/product-review/routing-11/mip-limits-host.log)

An isolated three-race test replaced just the nine batched spray beads with individual mesh instances. The first race still had a 401.1 ms gap at 16.58 s. Later race maxima were 43.0 and 40.8 ms. The regular build retains batching. The cause of the first-race gap remains open. [Splash comparison](ios/build/product-review/routing-11/splash-ab/result.json)

# iOS build 0.1.0 (10) · canal renderer

| Measurement | Build 9 | Build 10 |
| --- | ---: | ---: |
| Unsigned unthinned iPhone app, all files | 81,730,875 bytes | 82,646,524 bytes |
| iPhone game pack | 39,505,700 bytes | 40,421,348 bytes |
| GPU data for 11 painted cutouts with all mip levels | 24.30 MiB | 6.08 MiB |
| Trenza texture allocation, M1 Metal mobile renderer | 91.51 MiB | 72.33 MiB |
| Trenza boat and quay geometry buffers | 384,384 bytes | 228,072 bytes |
| Trenza boat and quay mesh instances | 48 | 22 |
| Water-miss frame, desktop ANGLE draw calls | 93 | 85 |

The iOS exporter uses ASTC 4×4 for Xochi, flying foes, flowers, performers and other aligned cutouts. Their original atlas dimensions and mip chains are preserved. Across the eleven artworks, 0.04–0.34% of visible pixels changed sides of the canal’s 0.31 alpha threshold relative to build 9. Matched 1280×720 Trenza views on macOS Metal gave mean absolute RGB differences of 0.154/255 at the dock and 0.125/255 on the boat. The GPU allocation readings used an iOS pack on the M1. [Dock comparison](ios/build/product-review/renderer-10/comparison-dock.png) · [First-boat comparison](ios/build/product-review/renderer-10/comparison-boat.png)

Godot now indexes vertices, stores UVs on materials that sample textures, and combines surfaces that move together. Trenza retains 4,316 craft triangles, 48 material surfaces and eight material styles. Expanded triangle digests matched on all four deliveries. Craft-only captures at the start and on a roof matched pixel for pixel at 1560×720 on ANGLE. Constructing the ten Trenza craft took 7.18 ms at the median, up from 6.15 ms across 35 warm M1 trials. The cost occurs at scene construction. [Geometry before](ios/build/product-review/renderer-10/craft-before.log) · [Geometry after](ios/build/product-review/renderer-10/craft-after.log) · [Godot indexed geometry](https://docs.godotengine.org/en/stable/classes/class_surfacetool.html)

The water glints animate in the vertex shader. The nine splash drops share a draw call and each landing or splash ring uses 88 triangles, down from 440. Across five matched 1280×720 views, the effects pass changed at most 46 pixels in a frame. The water shader skips ripple calculations above the water and keeps the texture sample outside the branches. In three matched 1280×720 poses its largest RGB channel difference was 1/255. Side-view quays retain their drawing commands, and stationary quays sleep between resets. [Water shader comparison](ios/build/product-review/renderer-10/water.log)

The custom `xochi_simulator` Godot export feature chooses the existing WebP cutout imports for ANGLE, which otherwise decodes those ASTC textures on the CPU and uploads RGBA. The simulator and its profiler use the same tag. A standalone probe opened both final packs and checked their resource types. The retained nine opaque backgrounds use ASTC 8×8 on both targets. Seven packaged Suno recording hashes matched build 9 on both targets. [Device pack check](ios/build/product-review/renderer-10/pack-final-device.log) · [Simulator pack check](ios/build/product-review/renderer-10/pack-final-simulator.log) · [Unsigned archive sizes](ios/build/product-review/renderer-10/sizes.json)

On the iPhone 12 mini simulator (iOS 26.5), a native XCTest tap raised Xochi 23.9% of screen height and a thumb drag started the clock. A matched four-route test compared the final pack with an unmodified build 9 checkout using the same simulator executable. Build 9 → 10 measured 19.21 → 18.79 ms at p95, 36.40 → 27.52 ms at p99 and 72.52 → 80.77 ms for the longest active interval. Both completed with zero intervals over 100 ms and zero orphan nodes. First two Flower Run scene frames took 8.60 → 8.92 s. Third-visit Trenza process footprint was 104.2 → 128.0 MiB, with peaks of 141.3 → 156.0 MiB. The simulator working set remains higher and a physical iPhone was unavailable for this comparison. [Matched build 9 replay](ios/build/product-review/matched-build-9-replay/result.json) · [Matched final build 10](ios/build/product-review/matched-final-build-10/result.json) · [Native tap sequence](ios/build/product-review/native-jump-final-10/native-jump.jpg)

The first endurance run stopped at a compound retry assertion. Its stopwatch counted render observations across a fixed-step physics countdown. In a controlled 0.27-second splash at a 30 fps render cap, it counted six observations across eighteen physics ticks. The test now measures the physics countdown and checks the actual quay, camera, order, playback and clock separately. [First run](ios/build/product-review/soak-final-build-10/result.json) · [Wide-view two-miss route](ios/build/product-review/renderer-10/trenza-wide-physics.log)

The corrected 208.75-second simulator endurance run completed six Trenza deliveries and twelve intentional water recoveries on the original playback. Every race met p95 ≤20 ms and p99 ≤33.3 ms. There was one 401.5 ms active interval in the first race’s final rear-view leg, outside the camera turns. Peak process footprint was 176.3 MiB. Independent product review passed build 10 for local playtesting and held broad release pending signed lower-end iPhone and unaided first-session evidence. [Endurance results](ios/build/product-review/soak-final-physics-10/result.json)

An optional offline contextual-bandit experiment compares native ASTC 4×4 and 8×8 on painted scenery. It rewards low RGB error at the projected scale and charges for bytes per texel. Six artworks train the network. Three entire artworks are held out at five scales and five byte prices each. The network matched the lower-cost measured encoding in 73 of 75 settings, compared with 66 for a table calibrated by scale and price. For two candidate encodings, measuring both gives the exact minimum at export. The shipped exporter uses explicit formats for painted scenery and cutouts. The pilot covers opaque art and the stated metric. [Reproduce the experiment](tests/texture_policy/audition.py) · [Experiment results](ios/build/product-review/renderer-10/policy-result.json)

# iOS build 0.1.0 (9) · compact iPhone build

| Unsigned arm64 iPhone archive, bytes | Build 8 | Build 9 | Reduction |
| --- | ---: | ---: | ---: |
| All app files | 143,850,447 | 81,730,875 | 43.2% |
| Native executable | 62,495,264 | 34,630,424 | 44.6% |
| Game pack | 69,625,392 | 39,505,700 | 43.3% |
| Apple asset catalog | 11,607,976 | 7,472,936 | 35.6% |

Both measurements sum the app files from unsigned arm64 Release archives before Apple thinning. Build 9 compiles the device engine for size with ThinLTO and omits unused modules. The iPhone target also drops the unused MoltenVK static library. Its final executable still links OpenGLES, Speech and Foundation Models. [Local unsigned archive](ios/build/compact-9/Xochi-0.1.0-9.xcarchive) · [Godot engine build options](https://docs.godotengine.org/en/stable/engine_details/development/compiling/optimizing_for_size.html)

The ordinary simulator app and the unsigned device archive carry the same 39,505,700-byte game pack. Seven distinct Suno recordings match build 8 byte for byte. The classic ending now uses the same higher-quality Fiesta file as the canal. The removed file was a second encode of that 145.76-second performance.

Nine opaque paintings and surfaces use native ASTC 8×8 with their original dimensions and mipmaps. The 23 other optimized textures retain every source alpha value. Together these 32 assets occupy 10,992,090 bytes, down from 32,096,898. The more compact painting format slightly softens distant fine detail. In the exported Trenza scene, the decorated boat, orange flowers and mariachi remain distinct. All 16 native icon renditions matched their earlier pixels. [Trenza at 1280 × 720](ios/build/product-review/build9-measurements/trenza-desktop.png)

The menu loads the selected stage’s painting and recording with Godot’s threaded resource API. In three fresh desktop runs per build, the median Flower Run → Trenza button callback took 0.14 ms, down from 96.45 ms. Time until the new scene was playable was 229 ms versus 298 ms. The previous song kept playing while the next route loaded. Double-taps and abandoned requests passed. At Trenza’s ten boats and quays, 48 mesh surfaces now share eight materials including all three distinct painted boat motifs. The same surfaces previously used 36. Geometry, texture assignments and shading matched. The crow and kite now reuse one batch of 25 quad instances in Salta. Their two warning renders matched the originals pixel for pixel. All four deliveries, both held-thumb camera turns, the intentional miss and retry, the five-stage campaign and the older garden finale passed their gameplay checks.

On the iPhone 12 mini simulator running iOS 26.5, the fresh Flower Run HUD appeared in 15.81–16.51 seconds. Relaunch took 2.78–3.57 seconds. A native tap produced a visible jump of 23.8% of screen height, and a native thumb drag started the 32-second timer. During a first run under concurrent Xcode linker load, the automated drag left the timer at 32.0 seconds. The quiet rerun used identical game and executable hashes. [Native jump frames](ios/build/product-review/native-jump-quiet-9/native-jump.jpg)

On the matched four-quay benchmark and clean Trenza race, build 9 measured 18.25 ms at p95 and 28.15 ms at p99, versus 17.48 and 28.80 ms on build 8. Both completed without an active frame interval over 100 ms. Third-visit Trenza process footprint was 82.2 MiB versus 78.8 MiB, with the same reported texture allocation. ANGLE decodes the pack’s ASTC textures on this simulator. Native GPU compression and the slimmer device executable need physical-iPhone memory measurements.

In the 604.4-second simulator endurance test, the driver used the route picker to revisit all four quays 18 times and finished 18 mixed-view Trenza races. All 36 deliberate falls kept the original playback. All 18 races met p95 ≤20 ms and p99 ≤33.3 ms, with zero active intervals over 100 ms. The worst single interval was 82.6 ms, and the slowest race’s p95 was 19.7 ms. The process peaked at 170.6 MiB. Settled Trenza footprint reached 140.2 MiB on the last visit versus 132.3 MiB at the end of build 8’s earlier direct-load endurance run. Every measured quay reported zero orphan nodes. [Ten-minute run](ios/build/product-review/soak-build-9/result.json) · [Matched clean race](ios/build/product-review/matched-build-9/result.json)

The independent product review passed build 9 for local playtesting. Broad release still needs a signed lower-end iPhone run through both perspectives with audio, memory, launch timing and touch measured on the device. The first-boat test also needs unaided English- and Spanish-speaking players. The paired iPhone was unavailable to this Mac. The compact archive is local and unsigned. Apple’s per-device App Thinning report or App Store Connect will report download size. [Apple app-size measurement](https://developer.apple.com/documentation/xcode/reducing-your-app-s-size)

# iOS build 0.1.0 (8) · launch qualification

The iPhone archive and the ordinary installed simulator app contain the same 69,625,392-byte game pack (previously 82,520,488 bytes). Nine opaque paintings and surfaces use native ASTC on iPhone. Fifteen textures with cutouts or irregular dimensions use high-quality WebP, including Xochi, the flying cast and the decorated boats. An authoring comparison found zero changed alpha values across these fifteen images at original resolution. The eight packaged recordings matched the earlier iOS pack byte for byte. The jump physics and painting dimensions are unchanged. The tools report game-pack bytes before App Store processing.

A fresh English or Spanish save shows a nameboard on the actual marigold boat. It follows the mast as La Fiesta moves, stays through an early fall and retires after pickup. The Spanish and English game routes passed. The wide test missed on purpose and recovered on the same song. Completing the intro, reopening a saved clear and revisiting the route skipped the guide as intended. The Mercado and Noche deliveries, held thumb through both Trenza camera turns, crow attacks and five-stage campaign passed their route tests.

The simulator’s ANGLE renderer crashed during a compressed texture upload in an early candidate. The simulator wrapper now decodes ASTC before upload, including every level of odd-sized mip chains, and rebuilds a stale engine. A fresh native texture test loaded and released all 24 original compressed assets eight times without a crash. The physical build uses the stock device engine and native texture formats. The simulator’s process footprint includes its decoded textures.

**Opening and real input.** In the final iPhone 12 mini simulator app, the Flower Run HUD became visible between 15.33 and 15.98 seconds on a fresh install and between 2.59 and 3.31 seconds on relaunch. In a separate instrumented experiment, even an empty two-dimensional scene took 10.19 seconds to draw on its first launch. Sampling showed the simulator’s ANGLE library compiling Metal shaders before the game scene loaded. The five-second first-launch target remains open. On a clean save in the ordinary exported game, XCTest read the in-world La Fiesta name, tapped Salta and recorded Xochi rising by 23.8% of screen height before landing back on the quay. A native thumb drag started the race clock. The visible-HUD time and the gesture test measure different events. [Jump frames](ios/build/product-review/native-jump-build-8/native-jump.jpg)

**Sustained native play.** In 606.7 seconds on an iPhone 12 mini simulator (iOS 26.5), the touch driver visited each of the four quays 18 times. It completed 18 Trenza races and both handoffs in each. Each race included one fall in each view. All 36 recoveries preserved the live song. Across the races, the longest active frame interval was 82.9 ms. Seventeen races met both PM targets. Race seven measured 22.1 ms at p95 and 36.9 ms at p99. The process peaked at 170.5 MiB. After the first full race, settled Trenza footprint ranged from 123.3 to 132.9 MiB across the subsequent visits and ended at 132.3 MiB. The renderer’s texture counter held at 106.1 MiB for those visits. These simulator process figures do not establish a physical iPhone’s thermal state, footprint or display pacing.

On the shorter reference itinerary (three visits to each quay and one clean Trenza run), the third Trenza visit settled at 78.8 MiB versus 79.5 MiB in the previous build. The peaks were 113.9 MiB and 110.5 MiB, respectively. The candidate’s p95 and p99 were 17.5 and 28.8 ms, with no active interval above 100 ms. Process memory varies between runs. On a real iPhone the nine opaque textures stay GPU-compressed.

To repeat on a booted simulator, run from `xochi-ios` with fresh output directories.

```sh
python3 tests/profile_deliveries_ios.py "$UDID" ios/build/soak-8 --soak-seconds 600
python3 tests/ios_first_jump/run.py "$UDID" \
  ios/build/SimulatorDerivedData/Build/Products/Debug-iphonesimulator/Xochi.app \
  ios/build/first-jump-8
```

# Product review · iPhone memory, pacing and launch (28 November 2026)

The reference was commit `eb20cd4`. Fresh fixture installs on an iPhone 12 mini simulator running iOS 26.5 visited all four deliveries three times and then completed both Trenza handoffs with the same touch driver. The profile measures intervals between game frames. Display presentation, thermal behavior and play on a physical iPhone remain unmeasured.

| Same simulator itinerary | Reference | Optimized |
| --- | ---: | ---: |
| Trenza settled process footprint, third visit | 131.4 MiB | 79.5 MiB |
| Process peak across the itinerary and race | 181.7 MiB | 110.5 MiB |
| Godot texture allocation at the intro quay | 117.6 MiB | 103.6 MiB |
| Godot texture allocation at Mercado / Noche | 123.6 MiB each | 95.6 MiB each |
| Godot texture allocation at Trenza | 123.6 MiB | 101.6 MiB |
| Draw calls at Trenza’s quay, third visit | 155 | 138 |
| Active Trenza frame interval, p95 / p99 | 19.5 / 35.0 ms | 17.9 / 28.7 ms |
| Longest interval during the race | 337.9 ms | 83.1 ms |
| In-race intervals over 100 ms | 2 | 0 |
| Exported game data pack | 85,768,964 bytes | 82,520,488 bytes |

The host sampled the simulator process every 100 ms and took the median just before leaving each quay. The peak comes from the OS lifetime peak counter. Process footprint varies across launches. Godot’s texture counter measures the allocated texture resources independently. The installed simulator game pack matched the unsigned arm64 iPhone release byte for byte. A packed-resource smoke test loaded 12 scenes and eight current recordings and confirmed the older unused instrumental and the QA entry were excluded.

**First camera turn.** A matched pair of fresh installs started immediately in Trenza. With the same font and assets, drawing the side view behind the starting quay once cut the worst interval across the first dissolve from 287 to 90 ms. After the three tours, the matched result was 337 to 43 ms. The extra draw cost about 0.28 s on first opening Trenza, before the run. The wide and standard touch routes, held direction through each turn, double jump, misses and continuous music passed. A desktop comparison of the rear-view rendering changes matched 77 frames. The lowest structural similarity score was 0.999 rounded to three places. The game still uses the original paintings and vocal masters.

**Time to the first playable screen.** A separate fresh simulator app with the unmodified production game pack reached the visible Flower Run HUD 16.68–17.34 s after issuing the normal launch command. Relaunch took 3.56–4.23 s. These bounds come from the last screenshot without the HUD and the first with it. Input latency requires a separate touch measurement. This wait is the first question for a signed build on a physical phone. [PM decision and acceptance tests](PRODUCT-REVIEW.md)

To repeat the delivery profile, build with `ios/export_simulator.sh` and run these commands from `xochi-ios` with the identifier of a booted simulator and new output directories. Each run creates a temporary QA app with an isolated save and writes `result.json` and `foot.csv`.

```sh
python3 tests/profile_deliveries_ios.py "$UDID" ios/build/product-review/run-1
python3 tests/profile_deliveries_ios.py "$UDID" ios/build/product-review/first-1 --first-race
```

# La trenza del canal (local iOS build, 2026-11-28)

The [19-second gameplay recording](tests/captures/salta/Xochi-La-trenza-del-canal.mp4) follows the full delivery. The camera turns sideways at the florist about five seconds in, then returns behind Xochi at the second paper arch around 11.4 seconds. Both turns take place with her feet on stone. The clean run used 11 ordinary jump presses, scored 16.583 seconds against a 20-second express target and delivered both bouquets. Eight samples of its stereo audio aligned to the sung *Fiesta de Xochi* master at the same 29.999-second offset across both turns.

- A held thumb kept Xochi running through each 0.26-second dissolve. The jump button stayed under the second thumb, which could still press it twice during the turn. Releasing or pausing cleared the input. Replaying from the sideways section restored the launch camera, both orders and a fresh clock on the same playing song.
- At 1560 × 720 the runner deliberately took a single jump from El Sol. It splashed 29 px short of Amor’s stern. After the second paper arch a sideways fall tested the other camera. Both returns took 17 physics ticks (0.28 s). Xochi finished in 23.533 seconds of the available 36, with the dahlias still in hand after the second fall.
- Completing the introductory delivery opened La trenza. Its results button continued into Mercado. Reopening an existing save retained the original three times alongside the new record. The earlier manual-view Salta crossing and five-stage campaign also passed.

On an iPhone 12 mini simulator running iOS 26.5, a separate instrumented test app drove the same gameplay scripts at native landscape resolution. It finished both orders in 17.150 s with zero misses and the original playback object. [Three simulator frames](tests/captures/salta/Trenza-cameras-iPhone.jpg) show departure, the side-view quay and the return through the flags. UIKit taps and a drag also opened the route, started the clock and replayed it in the regular exported app. The unsigned arm64 iPhone release compiled with the same game pack as the installed simulator build. Physical-device feel remains unmeasured.

# Mercado flotante and Noche de faroles (local iOS build, 2026-11-28)

| Route | Check | Result |
| --- | --- | --- |
| Mercado flotante | Jump from La Fiesta’s canopy immediately on boarding, then retry as the bow reaches the marigold buoy. | The early double jump traveled 660 px and fell short. The timed double jump traveled 957 px and landed on El Sol. A clean route took 12.733 s against a 17 s express target. |
| Mercado flotante | Recover with dahlias, or let a whole pole stroke pass on the lower deck. | Both routes reached the dancers. One early miss finished in 17.433 s. The wider-screen run included a missed jump and a skipped stroke and finished in 20.833 s of the available 37 s. |
| Noche de faroles | Climb from Amor’s deck to the dahlias and take them to the lantern terrace. | One jump fell short of the 241 px canopy. The second jump reached it. A single jump from the approaching canopy then reached the terrace. The filmed run earned express in 11.850 s against a 13 s target. |
| Noche de faroles | Try the terrace jump as the boat recedes. | The jump fell short. Xochi returned to the checkpoint in 17 physics ticks, carrying the dahlias. The wide-screen run recovered and finished in 22.317 s of the available 30 s. |
| Progress and replay | Read a legacy flower record, set three personal bests, finish a classic stage and reopen the save. | The original time survived migration. Only faster finishes changed the individual records. The five-stage campaign and its unlocks also passed a separate touch playthrough. |

The [32-second gameplay recording](tests/captures/salta/Xochi-market-and-lanterns.mp4) shows both routes from their playing cameras, including the market splash and the lantern handoff. Four audio samples from each route matched its original sung recording at a constant offset. The market song kept its place through the splash.

On the iPhone 12 mini simulator (iOS 26.5), UIKit touches opened [Mercado](tests/captures/salta/Mercado-flotante-iPhone.png) and [Noche](tests/captures/salta/Noche-de-faroles-iPhone.png) through the stage picker and steered Xochi in both. Xcode built the unsigned arm64 iPhone release. Its game pack matched the one installed on the simulator. End-to-end timed runs used Godot’s touch events at two landscape widths. Physical-phone thumb comfort and frame rate still need a device playthrough.

# Flower Run · Reparto de flores (local iOS build, 2026-11-28)

The app opens at the start of the 32-second delivery. Two-thumb runs at 1280 × 720 and 1560 × 720 picked up the marigolds on La Fiesta, filled the florist’s basket, boarded Amor for dahlias, and handed them over at the fiesta. The 14.883-second clean run earned Express. The wide run took 16.017 seconds with a detour and a fall. All seven jumps in each route were ordinary jumps, including double jumps.

- Steering past a basket outside its lane left the flowers on Xochi. Skipping La Fiesta and reaching the far quay empty-handed let the clock expire. The failed attempt left Corrientes locked.
- A splash cost 17 physics ticks (0.28 seconds) on the clock and preserved the bouquet order. Pausing held the countdown. Replay reset both pickups and the checkpoint while the song kept advancing.
- A slower 21.050-second finish preserved the 14.883-second best across a relaunch. A previously cleared five-stage save picked up its first timed result and kept every stage unlocked.

The [16-second gameplay clip](tests/captures/salta/Xochi-flower-run.mp4) shows both handoffs and a recovered fall on a 14.00-second express run. Its stereo audio matches the Salta master at the same 34.099-second offset on both sides of the splash.

The [iPhone 12 mini simulator](tests/captures/salta/Xochi-flower-run-iPhone.png) opened directly on the launch quay. Native UIKit gestures started the clock, paused and resumed play, and tapped **Race again** at timeout. The returned clock held at 32.0 seconds. The simulator presented 432 changing frames in an eight-second sample at the launch quay. The unsigned arm64 iPhone release and installed simulator app contained identical game packs. Physical iPhone play remains unmeasured.

# Salta from behind Xochi (local iOS build, 2026-11-28)

- Two-finger touch runs at 1280 × 720 and 1560 × 720 switched cameras during a jump and aboard La Fiesta. Both runs crossed all four trajineras, reached the reunion and entered Las corrientes. The camera switches preserved position, velocity, flowers, checkpoint and the same audio playback.
- At the middle mooring the runner steered sideways into the canal at the same forward position. Xochi returned to the mooring’s lane in 17 physics ticks (0.28 s at 60 Hz) while Salta kept playing. At El Sol a second touch route reached the flower on the canopy, then stepped off its narrow side and landed on the wider moving deck.
- A Spanish-language run used **Vista del canal**, paused, resumed on the stick and replayed from the first mooring. In the recording, samples before and after the fall matched the original Salta master at the same 34.00-second offset.
- In the installed iPhone 12 mini simulator app (iOS 26.5), UIKit taps changed cameras both ways. A diagonal thumb drag moved Xochi from 50.0% to 57.0% of the screen width. Built from a clean engine cache, the GPU-backed simulator presented 463 changing frames in eight seconds after warm-up (57.9 fps), with a median interval of 16.7 ms and a 95th percentile of 18.3 ms. The first camera switch compiled shaders and briefly hitched.
- Xcode compiled an unsigned arm64 release for a generic iPhone. The game pack in the compiled app matched the exported pack. Physical iPhone frame rate and thumb comfort still need a device playthrough.

The [17-second local gameplay recording](tests/captures/salta/Xochi-canal-view.mp4) follows the first boat, a missed landing at the checkpoint and the double jump from Amor to Luna with the sung recording playing.

# Harder crossings and the mariachi (local iOS build, 2026-11-28)

| Encounter | Touch-play result |
| --- | --- |
| Corrientes, flower buoy | Launching from the westbound ferry with the old two presses fell over 260 px short. The same presses on the outward pass caught El Sol. Successful launches 0.72 s apart on the approach showed that the buoy affords a readable window. |
| Faroles, high lantern gallery | A direct double jump peaked at y=175, beneath the y=145 gallery. A descending landing on Papalote followed by the restored jump reached the upper stone. Both stages completed with the flyers active and zero hyper jumps. Deliberate misses restored the previous berth and advancing song. |
| El espejo, third flower | Staying on the first contact point missed the returning flower by 124 px. Two-thumb routes followed the petal trail through both directions and completed the encounter at 1280 × 720 and 1560 × 720. A failed return preserved both earlier knots. |
| Canal life | All five levels loaded their cast through the shared game entry point. Real touch runs checked the moving-boat passenger and a checkpoint salute on the original running song. Two claps follow the beat. The final flower cues the ensemble, and replay resets the celebration. |
| Audible performance | The two original three-note trumpet responses sound in Fiesta at 0:10.29 and 0:36.74. Waveform comparison against the recorded game mix located them at 10.295 and 36.737 s. The trumpeter stays silent with music muted or the menu open. |
| iOS simulator | The updated unsigned build ran on the iPhone 12 mini simulator with iOS 26.5. All five scenes and their recordings loaded from the exported pack. The installed app matched that pack. |

The local 41-second reel is in `tests/captures/campaign/Xochi-mariachis-and-the-flower-buoy.mp4`. These touch routes establish that the harder moves are possible and that a stale attempt fails. Thumb comfort and perceived difficulty still need human play on an iPhone.

# Local five-stage canal campaign (2026-11-28)

| Check | Observed result |
| --- | --- |
| Campaign progression | Dispatched screen touches cleared Salta, Las corrientes, Los faroles altos, El espejo and Fiesta de Xochi in order. Each far-quay button entered the next scene with its matching vocal master. Locked picks stayed locked. A separate Godot process reopened earned stages and the saved victory. English and Spanish runs passed across two landscape viewport widths. |
| Las corrientes | A full-speed single jump using nine airborne grace ticks reached x=2020 at deck height. Bugambilia’s bow comes no closer than x=2091. The ordinary double jump caught the moving boat and cleared the remainder with the flyers active. |
| Los faroles altos | A single jump peaked at y=338.4, leaving Xochi 63.4 px below the y=275 mirador. A delayed second tap reached the high ledge. A clean run cleared the whole stage without spending a hyper jump. |
| El espejo | Touch inputs brought back all three marigolds, including the last double jump with a 200 ms reaction delay. A real shadow collision and a fall returned Xochi to shelter while Guerrera continued. The earlier knot stayed untied. A deliberate stage replay restored all three. |
| Recovery and finale | A fall in each of the two crossing stages returned control in 17 ticks at 60 Hz with the same advancing audio playback. Fiesta’s finish button and its natural end both reached the victory card. The full-song run listened through the real 145.76 s recording. |
| Existing adventures | The original deck, pole, crow and kite touch routes and navigation from Salta to Rescue and Moonwake still passed. |
| Native export | Xcode built the unsigned arm64 simulator app. The app launched in landscape on the iPhone 12 mini simulator running iOS 26.5. The installed pack matched the exported game pack. All five scenes and their recordings loaded from the pack with the loose project files unavailable. |

The routes use Godot’s actual on-screen controls and physics. The native launch check covered the intro. Difficulty and comfort on a physical iPhone still need human play. The 44-second gameplay reel is saved locally in `tests/captures/campaign/Xochi-the-canal-campaign.mp4`.

# Local Salta prototype after build 7 (2026-11-28)

Five flyers were active in the local touch regressions. `salta_crow_spec.gd` exercised a committed dive over water, a safe wait across a full pass on both deck and canopy, a double-jump escape and uninterrupted playback during the retry. `salta_flyer_spec.gd` reached Farolilla’s pollen ring through normal play, recovered to the mooring, caught Papalote’s side ribbon on a later jump, and returned to bounce off his top onto the last trajinera. The original deck, flower and pole routes still complete. The local 20-second capture shows the pollen nudge, spar bounce, and arrival at the reunion in one continuous run.

The pole regression drives two runs with the same touch inputs and changes only the wait aboard La Fiesta. Both jumps began 25 px left of deck center. An immediate jump traveled 387 px and landed on El Sol. Waiting 36 physics ticks traveled 601 px and reached the middle mooring with one ordinary jump. In separate exploratory runs early and late launches could both recover with the second tap. The full deck and flower routes, continuous-song retry, reunion, replay and chapter navigation passed locally. The gameplay capture shows a complete shortcut run from launch to the dancing friends.

# Build 7 — Salta (2026-11-28)

- The two-finger route passed at 1280 × 720 and 1560 × 720. Ordinary jumps reached all four moving decks. A second tap in flight carried Xochi from the launch directly to El Sol’s roof. The upper route collected both canopy flowers and finished with zero hyper jumps.
- An intentional fall after the middle mooring returned control in 17 physics ticks (0.28 seconds). The test checked the recording ID, the same running Vorbis playback object and an advancing playhead during the splash. Replay reset the flowers. Pause and resume released the held movement button.
- The chapter navigation test used touch to reach Rescue, enter Moonwake, return to Rescue and launch Salta again. The existing player suite also passed.
- The native simulator build installed and launched on an iPhone 12 mini running iOS 26.5. I inspected the landscape controls, launch dock and first two boats. The final simulator and release exports contain identical game packs. The route runs above used Godot touch events. Physical-device thumb comfort and speaker balance still need a play session.

# Build 6 — Moonwake chapter (2026-09-12)

- PASS MoonwakeRouteSpec: real touch events from title/tutorial through three color puzzles, elevated landings, two ferries and departure; 2,390 fixed-60-Hz frames, zero retries, hyper stock retained.
- PASS MoonwakeManualSpec: full direct-swipe movement/double-jump route plus real color/distraction button taps; no automatic steering or player-position writes.
- PASS MoonwakeCommandSpec: production exact Spanish/English parser completes the same physical route. This exercises typed command routing, not microphone accuracy.
- PASS MoonwakeStateSpec: wrong guesses do not earn independent-choice evidence; real boundary retry retains light/song; save reload; rescue sidecar untouched; remote lighting rejected; unlit exit blocked and missing garden selected; stale spoken context rejected.
- PASS chapter-one RescueRouteSpec, CompanionControllerSpec, CompanionVoiceSpec and LearningProgressSpec. Shared controller correction allows an upward jump to leave the ground before applying missed-landing detection.
- New moonlit background inspected; opening and upper-garden rendering fixtures generated. Native plugin rebuilt for device/simulator, debug/release.
- Native iPhone 12 mini simulator build succeeded (`ios/build/simulator-build-6.log`). Through Simulator UI input, opened Chapter 2 from the title, read its tutorial, tried an incorrect blue answer, then lit the yellow lantern. The native counter advanced from 0/3 to 1/3 with La Luna selected next.
- The user-requested song was played locally once with ffplay and finished successfully.
- Upload receipt is recorded separately in `ios/TESTFLIGHT-UPLOAD.md`; simulator/archive completion is not proof of upload. Existing headless Ogg teardown diagnostics remain as documented for build 5.

# Build 5 — Trajinera Rescue (2026-09-12)

- PASS `rescue_route_spec.gd`: actual InputEventScreenTouch dispatch through title, tutorial, destination/Guide/distraction buttons, moving boats, all three rescues and departure. No direct Button.pressed emission. 2,282 fixed-60-Hz frames, zero retries, hyper stock intact.
- PASS `rescue_manual_spec.gd`: full direct-touch movement route with upward swipes/double-jumps and bell buttons. No controller guidance, teleport or forced completion. Manual first rescue records no lesson evidence.
- PASS `rescue_command_spec.gd`: exact Spanish/English command delivery through the production voice parser, same full physical route, without a microphone/model. This proves command routing, not speech recognition accuracy.
- PASS `rescue_state_spec.gd`: real boundary retry retains rescue/song; destination tap consumption; manual cancellation; pause; isolated perception warning/chase/search/cover fixtures; distraction duration; planning-clock freeze/resume; pursuit contact regroup.
- PASS existing PlayerSpec, CompanionControllerSpec, CompanionVoiceSpec and LearningProgressSpec. Native Swift plugin rebuild and iPhone Simulator build succeed.
- Native iPhone 12 mini simulator: inspected landscape tutorial/HUD and activated Guide through the Simulator UI. Xochi reached the first baby and the native counter changed from 0/3 to 1/3, with La Lupita selected next.
- Rendered opening/garden fixtures inspected under `tests/captures/rescue-*.png` (ignored generated files).
- Godot headless shutdown reports four leaked Ogg playback/packet resources after continuous-music tests. Verbose inspection identifies audio teardown resources, not live gameplay nodes; no runtime script errors were reported. This remains an engine/audio-exit diagnostic.
- Earlier eight-lesson route/scene/crow tests below describe retired build-4 semantics; build-5 rescue tests above are the current encounter acceptance tests. Legacy traversal/player and voice component tests remain applicable.
- Upload status is recorded separately in `ios/TESTFLIGHT-UPLOAD.md`; an archive or simulator success alone is not upload evidence.

The automated route is an expert route, not evidence for a four-to-six-minute novice session, learning retention or enjoyment. Physical-device speech, model latency and challenge tuning remain human TestFlight checks.

---

# MVP verification — 11 September 2026

Project: Xochi: The Song Home 0.1.0, build 4. Godot 4.7 stable; native plugin and iPhone archive built with Xcode 26.6 / iOS 26.5 SDK. The minimum supported OS is iOS 26.

## Build 4 Apple Intelligence guidance — 11 September 2026

- Exact phrase parsing remains immediate. Optional Foundation Models interpretation returns constrained directions, while the existing scene decides whether they match the current lesson and the controller handles physical movement.
- CompanionVoiceSpec passes with a fake native bridge: typed and finalized spoken interpretation, exact fast path, unsupported states, independent typed/microphone availability, unknown-language provenance, invalid outputs, duplicate/stale results, background/locale/new-context cancellation and the six-second watchdog.
- CompanionSceneVoiceSpec passes through the real scene/controller: a natural Spanish transcript enters interpretation without movement, preserves the real crow opening across an old microphone terminal callback and inference delay, then performs a jump to the actual bank. Model-inferred practice stays separate from exact phrases. The real typed form routes through the shared adapter; wrong AI meanings and stale paused requests cannot advance the lesson. Saves are isolated and the real save bytes remain unchanged.
- CompanionRouteSpec still completes the eight displayed steps using real physics, with wrong-choice, retry, pause, touch takeover and continuous-song checks. Latest route duration: 20.72 simulated seconds. This is route validation, not human learning evidence.
- LearningProgressSpec and legacy VoiceSpec pass. The learning save accepts optional separate interpreted spoken/typed counters without discarding existing version-1 progress.
- The compact typed form keeps Send and Back beside the field and reserves space above the native keyboard. Spanish Pause and typed layouts were visually inspected. Capture fixtures now use their own temporary save and render nine screens.
- All four final native variants compile cleanly (device/Simulator × debug/release). Complete Simulator build 4 succeeds, installs and launches. Title, guidance, capability status and compact typed layout were inspected. The form stayed above the landscape keyboard's introduction panel; interaction with the completed keyboard was interrupted by simulator computer-use errors and remains unverified.
- Native request-shape guard: **15/15 PASS** using extracted production logic. It rejects praise, quoted stories, explanation requests, negation and sequences before inference, and admits the intended polite English/Spanish requests.
- Final real host-model probe: **9/15 PASS, 6 timeouts**. This was one process, a fresh single-use model session per request, five seconds of preparation and the app's five-second inference limit. All nine deterministic negative cases rejected; all six inference-backed cases timed out, including all five positive directions. Natural guidance is experimental. Successful build and fallback checks do not establish model usability; a compatible physical iPhone still needs semantic and latency evaluation. Reproducer: `tests/native_companion_model_probe.py`; log: `ios/build/companion-model-prewarmed-probe.log`.
- The final archive signed successfully after macOS approval. Version **0.1.0 (4) uploaded successfully on 11 September 2026 at 16:39:29 local time (America/Vancouver)**. Apple reported that the package was processing. `ios/build/testflight-build-upload-4-final.log` confirms ARCHIVE SUCCEEDED, Upload succeeded and EXPORT SUCCEEDED. Processing completion and tester-group availability remain unverified; see the upload receipt.

- Post-upload tooling correction: `upload_testflight.sh` now resolves version/build from Xcode build settings rather than the templated Info.plist. The actual build settings produce `0.1.0 4`, a placeholder build number is rejected, and `bash -n` passes. The successfully uploaded archive was preserved under its correct versioned filename; no rebuild or duplicate upload was needed.

## Build 3 companion encounter — 11 September 2026

- The default scene is now `companion.tscn`: eight Spanish-guided steps from the introduction to a reunion at the Crowquistador crossing. The original traversal chapter remains at `main.tscn`.
- CompanionRouteSpec passes cleanly through displayed UI buttons and real controller/physics: all eight steps, safe wrong choice, actual boat/bank landings, deferred learning credit, touch takeover, pause/Rejoin, a pause during the retry timer, returning missed crow openings, and one continuously advancing music stream. A 1420×720 viewport tests translated world coordinates. Latest route duration: 20.70 simulated seconds, including intentional waits; this is not a novice play-duration or learning-effectiveness measurement.
- CompanionControllerSpec passes for safe walks, the authored crossing, a genuine ordinary double jump, unchanged hyper stock, real input takeover and interrupted/unsafe plans. The existing PlayerSpec also passes.
- CompanionVoiceSpec and the existing VoiceSpec pass. CompanionSceneVoiceSpec additionally uses the real encounter/controller with a fake native service: it freezes an actual guard opening, accepts finalized “Ahora, salta.”, reaches the bank physically, rejects stale results after a swipe, protects active guided jumps, separates typed evidence, and checks microphone pause/resume. Its explicit stage fixture is not full-route evidence, and its fake microphone is not physical-device evidence.
- CrowGuardSpec passes for committed notice/investigation/return, nonlethal crossing observation, finite repeated-trick adaptation and resets. LearningProgressSpec passes for evidence separation, save round trip and invalid-data rejection.
- The earlier full traversal route still passes: 3/3 friends, zero deaths and three boss openings in 33.63 simulated seconds. Its longstanding audio/resource teardown warnings remain; the new companion route exits cleanly.
- All four native voice-plugin variants compile (iPhone/Simulator, debug/release). The final complete Simulator app builds, installs and launches on the iPhone 12 mini simulator with iOS 26.5. The native title, introduction, lesson choice and autonomous movement were inspected. The status strip was moved above the playfield so it cannot cover Xochi's landing.
- Seven rendered companion fixtures cover title, Spanish introduction, first lesson, boat choice, guard opening, pause and ending. These are layout fixtures, not route-completion evidence. Original Calabrija art and new crow/bridge assets were inspected; the new assets have verified real transparency.
- The final signed archive completed successfully at `ios/build/Xochi-0.1.0-3.xcarchive`; `testflight-archive-3-final.log` ends with ARCHIVE SUCCEEDED. Build 3 was not uploaded and is superseded by uploaded build 4.
- Logs: `ios/build/simulator-build-3-final.log`, `ios/build/testflight-export-3-final.log`, `ios/build/testflight-archive-3-final.log`. Captures: `tests/captures/companion/`. Generated logs/captures/build products are excluded from Git.

The physical-device checks listed below still apply, especially recognizer availability, microphone/music feedback, Spanish speech examples and varied accents. No human learning or enjoyment claim is made from these automated checks.

## Build 2 feedback iteration

- Restored one ordinary airborne jump after takeoff, recharged on landing or retry. It spends no hyper-jump charge. Coyote takeoffs preserve it; hyper jumps, pause and input clearing cannot refill a spent air jump.
- Replaced scaled radius-one enemy circles with ellipses drawn at their final size, keeping a narrow antialiased edge. Enemy targeting, collision and attack timing are unchanged.
- Expanded PlayerSpec passes at normal timing and fixed 60 fps: keyboard and repeated upward swipes, simultaneous movement touch, third-jump rejection, actual landing/retry recharge, hyper/reserve interleaving, coyote grace and landing buffers. EnemySpec also passes.
- Full real-touch input route passes: 3/3 friends, zero deaths, ten normal jumps, two hyper jumps, three boss openings and reunion in 33.45 simulated gameplay seconds. This remains route-completion evidence, not a human difficulty rating.
- Integration smoke passes; retry measured 0.48 seconds, with music continuity, pause, checkpoint/Courage persistence and ending assertions intact.
- The complete iPhone Simulator build and signed Release archive both succeed. Archive: `ios/build/Xochi-0.1.0-2.xcarchive`; its app Info.plist confirms build 2.
- Native iPhone 12 mini simulator inspection confirms the sharper crow, safe-area layout and updated opening instructions fit. Six visual fixtures also render successfully. Physical-device limitations below still apply.
- Build logs: `ios/build/simulator-build-2.log` and `ios/build/testflight-archive-2.log`. The latest upload status is recorded in `ios/TESTFLIGHT-UPLOAD.md`.

## Gameplay and state

| Check | Result and scope |
| --- | --- |
| PlayerSpec | PASS. Real collision, coyote time, buffered jumps, finite inertia, ordinary/reserve hyper-jump order, simultaneous touch ownership, cancelled touches and input clearing. |
| EnemySpec | PASS. Committed targeting, readable tells, dodges, recovery, Ripple and stomp responses, coordinated nearby attacks and deterministic resets. |
| ProgressSpec | PASS. Save round trip, backup recovery after interruption, rejected invalid shapes/types/versions/ranges. Repeated after adding a free-space check before saving. |
| LifecycleSpec | PASS. Actual Escape pause/resume, intentional retry during spawn protection, boss activation latch, stale ending cancellation, replay, exact earned-flower restoration and title camera reset. |
| VoiceSpec | PASS with a fake native service. Permission-request versus listening state, stale session/checkpoint/attempt rejection, duplicate rewards, both award callback orders, stop, cancellation, EN/ES unavailability and focus loss. No microphone access in this test. |
| Integration smoke | PASS. In-place retry, uninterrupted music stream and playback position, frozen paused physics, checkpoint/Courage persistence and ending. Latest measured retry: 0.477 seconds. |
| Full input route | PASS. Menu → intro → all checkpoints → three actual boss openings → reunion. 3/3 friends, zero deaths, ten normal jumps, two finite hyper-jumps; 33.63 seconds of expert gameplay. See `tests/full-route.log`. |
| Visual fixtures | Six rendered screens inspected: title, Spanish story, garden, pause, reflection and ending. Fixtures use explicit scene setup and are separate from gameplay completion evidence. |

The full route drives real touch events. It does not teleport, refill powers, override immunity, call checkpoint shortcuts or directly trigger victory. Its completion time establishes that the route works; it does not establish a typical first-time play duration or human difficulty rating.

## Native build

- The corrected Swift/Objective-C++ voice bridge compiles in debug and release for both iPhone arm64 and Simulator arm64.
- The complete iPhone Debug application builds and links successfully.
- The final signed Release archive builds successfully with team `PG9XGM4JLG` and bundle ID `com.vaguiarl.xochi.songhome`.
- Final export includes English/Spanish permission descriptions, the opaque app icon, and a privacy manifest limited to local file metadata (`C617.1`), elapsed-time measurement (`35F9.1`) and storage checks before saving (`E174.1`). No tracking is declared or implemented.
- The official Godot 4.7 simulator archive lacks the arm64 slice advertised in its metadata. A matching-source arm64 simulator engine built successfully, and the complete Simulator app compiled, installed and launched on an iPhone 12 mini simulator running iOS 26.5. The device archive uses the official device engine.
- Native title, opening story, landscape safe-area layout, quiet Courage reward and reunion screen were visually verified. The native integration smoke reached its ending and restored the pre-test save, confirming completion through its final assertions. No microphone was enabled during this verification.
- Apple's complete validation checks passed for the signed 0.1.0 (1) candidate. The final startup-art polish was then rebuilt into `Xochi-TestFlight.xcarchive` and launched successfully in the simulator.

## Remaining physical-device checks

Microphone recognition quality, Apple Intelligence availability and response quality, speaker feedback, headset routing, interruption continuity, battery/thermal behavior and player comfort require testing on real iPhones. A simulator and fake-native tests cannot establish these properties. Courage remains available without voice or Apple Intelligence.

The paired iPhone is currently unavailable to this Mac. TestFlight upload succeeded on 8 September 2026 at 11:34:38 local time; Apple reported that the package was processing. See `ios/TESTFLIGHT-UPLOAD.md`. Processing completion and tester-group availability have not been verified.

## Evidence locations

Generated files under `ios/build/` and `tests/captures/` are intentionally excluded from Git. Build logs: `device-build.log`, `testflight-archive.log`, `simulator-build-final.log`; final archive: `Xochi-TestFlight.xcarchive`. Production source, prebuilt voice libraries, export scripts and automated tests are tracked.
