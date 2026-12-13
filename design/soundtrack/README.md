# The sung Xochi soundtrack

[Play six vocal selections in one minute](Xochi-vocal-selections.m4a). These ten-second samples document the original vocals before the build 29 edits. The reel order is editorial. The **source** column gives the seek position in the full recording. The descriptions below paraphrase lyric evidence from the audio. Names and spellings follow the source filenames.

| Reel | Source | Suno recording | What the Spanish vocal contributes | iOS file |
| --- | --- | --- | --- | --- |
| 0:00 | 0:36 | Traviesa Axolotla en Xochimilco | She disappears and returns. Water, laughter and surprise introduce a mischievous Xochi. | `music_menu.ogg` |
| 0:10 | 0:36 | Xochi la Oaxalota | Xochi sings with the trajineras. The refrain ties happiness to splashing and turning. | `music_world3.ogg` |
| 0:20 | 0:36 | Xochi_la_Oaxalotla_salta | The repeated “salta” hook leads into a line about falling, shaking it off and standing up again. | `music_upscroller.ogg` |
| 0:30 | 0:14 | Xochi la oaxalotla_noche | The verse gives Xochi a flowered rebozo and brings her to the water in Xochimilco. Listen again around 0:43 for the refrain. | `music_night.ogg` |
| 0:40 | 0:39 | Xochi, guerrera azteca | The shadow tells her she’ll tire. Xochi takes a breath and starts again. | `music_boss.ogg` |
| 0:50 | 0:30 | Fiesta de Xochi | The singer celebrates bringing her friends back together. Dancing by the river is the payoff. | `fiesta_de_xochi.ogg` and `music_finale.ogg` |

## Build 29 listening pass

Five recordings carry the tag `XOCHI_EDIT=MX-01`. The original Suno IDs identify the performances. Build 28 preserves the earlier words. Check each transition in headphones and on the phone speaker, then ask a Mexican Spanish listener to review the six full songs for unintended meanings before public release.

| Song | Where to listen | What changed |
| --- | --- | --- |
| Salta | Flower Run opens at 0:34. Keep listening through 0:48. | Flowers replace the line about wet ears. The refrain invites the player to count to three, breathe and play again. |
| Fiesta | The classic finale opens at 0:00. La trenza reaches the opening after about 45 seconds on the quay. | Xochi has muddy paws and a star on her nose. |
| Oaxalota | Mercado flotante enters at 0:36. Listen near 0:59. | The trajineras greet Xochi and she bursts out laughing. |
| Noche | Listen around 1:08 and 2:06. | A chinampa answers the rainbow. |
| Traviesa | Companion rescue, around 1:00. | Flowers and colored paper lead into Xochi peeking out among the nopales. |
| Guerrera | The duel | Original vocal throughout. |

## What Victor had already decided

In the January 26 and 31 project conversations, Victor chose **Traviesa** for the menu/title, **Salta** for the second world, **Noche** for the night levels, and **Guerrera** for fights with Dark Xochi. He described **Fiesta** as an enemy-free final level with flowers, baby Xochi, beautiful trajineras, and everyone dancing through the end of the recording. His requests survive in the local Xochi web project history (`c8730c67` and `26bb5b6c`). The [January track assignments](https://github.com/vaguiarl/Xochi/commit/8312e93) and [night-track replacement](https://github.com/vaguiarl/Xochi/commit/8653d41) give portable corroboration. A later [World 1 change](https://github.com/vaguiarl/Xochi/commit/d3d7e5d) explicitly carried Traviesa from the title into gameplay.

The [Godot world map](../../xochi.md#world--music-mapping) records the later implementation. It places Oaxalota in world 2 and Salta in world 3. The iOS companion rescue uses Traviesa. The iOS lantern chapter plays Noche. The earlier iOS traversal scene plays Flowers of the Last Dawn and crossfades to the sung Fiesta at its ending.

The [original music specification](../../sfx/XOCHI_MUSIC_SPECIFICATION.md) describes an earlier instrumental score and includes prompts requesting loops without vocals. The [Suno batch guide](../../sfx/SUNO_BATCH_GENERATION_GUIDE.md) covers sound effects. The ten named WAV masters live in the [archived music folder](https://github.com/vaguiarl/Xochi/tree/03c1c385d6a0ab2f6614305c703db150f9ff0038/xochi-web/music). The original local checkout also keeps this folder under `old-game-backup/xochi-web/music/`.

## Which masters the files contain

I checked the full length of all ten masters with local Spanish speech recognition and matched their embedded Suno IDs to the iOS audio files. Six recordings yielded recurring, intelligible Spanish lyrics. Four older recordings yielded no reliable lyrical passage in this check: **Flowers of the Last Dawn**, **Last Bloom of Oaxolotl**, **Xochimilco Midnight Currents** and **Xochimilco Moonwake**. Wordless vocals are possible. **Traviesa**, recorded on the same January 26 date as those four, is clearly sung.

| Source WAV title | Suno ID prefix | Created in 2026 | Match in the iOS bundle |
| --- | --- | --- | --- |
| Traviesa Axolotla en Xochimilco | `2d972b53` | Jan 26 | menu |
| Xochimilco Moonwake | `dcd1ed95` | Jan 26 | — |
| Xochimilco Midnight Currents | `f83a9bb9` | Jan 26 | — |
| Last Bloom of Oaxolotl | `fe023635` | Jan 26 | fiesta |
| Flowers of the Last Dawn | `b6b0790c` | Jan 26 | gardens |
| Xochi la Oaxalota | `9028b2e0` | Jan 29 | world3 |
| Xochi_la_Oaxalotla_salta | `ff2cb9e8` | Jan 31 | upscroller |
| Xochi, guerrera azteca | `578502e7` | Jan 31 | boss |
| Fiesta de Xochi | `154a250c` | Jan 31 | finale and fiesta_de_xochi |
| Xochi la oaxalotla_noche | `47903d84` | Jan 31 | night |

The iOS game ships `fiesta_de_xochi.ogg` for both the canal and the classic finale. The older `music_finale.ogg` retains the original words from the 145.76-second performance and is excluded from the build 29 pack. The similar-looking `music_fiesta.ogg` carries the ID for Last Bloom of Oaxolotl.

For a new export, read its tags first with `ffprobe -v error -show_entries format_tags=comment:stream_tags=comment -of json FILE`. When the ID exists here, reuse the entry. For a new master, check the audio for intelligible words and save one time cue. A Spanish speech-recognition pass on singing can mangle names and hallucinate phrases over instruments. This index uses coherent passages about Xochi, plus the source and version records. Treat exact wording as approximate until Victor supplies a lyric sheet. The searched project files and history yielded no lyric sheet or master titled “Guajolota.” Victor’s name for the songs remains useful, especially since the filenames use several spellings.

## La trenza del canal on iPhone

**Xochi keeps the pace. You time the jumps.** On entering the stage, build 29 starts *Fiesta de Xochi* at 1:40.72. At 485 units per second, the 450 units from El Sol to Amor take about 0.93 seconds. The game’s 129.4 BPM dance animation covers that in two steps. The recording itself has strong repeating accents about 0.612 and 1.224 seconds apart, consistent with 98 BPM. Three eighth notes take about 0.92 seconds. The bridge gives the runner about another half second to read the camera turn. Let the boats move. Never reject a landing because it was off the beat.

The phone test is whether a player can look ahead to Amor while leaving El Sol. One touch starts the jump, a second adds height, and either the deck or the roof gives the flowers. A miss keeps the recording going. The retry touch starts the run again from stone. Check whether a new player can read the extra beat at the paper arch with the sound down.

[The one-thumb test](../../xochi-ios/tests/boarding_flow_spec.gd) runs the same crossing at three cadences. The design takes a cue from [Shigeru Miyamoto’s account of designing Super Mario Run for one hand](https://time.com/4594652/super-mario-run-shigeru-miyamoto-interview-iphone-apple-2016/). Small changes in jump timing should reward repeat play. In Xochi, the vocal phrasing, moving boats and camera turns set up those choices.

Build 29 uses the [alternate vocal entry](../../xochi-ios/ios/build/flow-28/Xochi-al-compas.mp4) from the local listening test. Starting the recording at 1:40.72, then starting Auto about 1.5 seconds later, puts “salta y se lanza” over the takeoff from El Sol. All seven presses are identical to the [0:30 version](../../xochi-ios/ios/build/flow-28/Trenza-Xochi.mp4). A different launch time moves the voice relative to the action. Build 28 retains the original entry and all the original recordings.

## What to build backward from

**First testable moment.** Play Salta from roughly 0:34. As the singer repeats the hook, the player can skim across the decks or commit to a longer double-jump. On a miss, Xochi shakes the water from her gills and is ready for the next phrase while the same recording plays on. The deck stays landable between beats. Children who have heard the chorus can anticipate the crossing by ear, and someone playing with the sound down can read it by eye.

Use the existing iOS [traversal scene](../../xochi-ios/main.tscn) for the movement experiment. It already has directional touch, sprint, an ordinary airborne jump, a separate hyper-jump, coyote time and a short checkpoint retry. The companion chapters contributed named boats, the painted canal, Calabrija, Rabbitbrije and the Crowquistador. The next run should put the first meaningful jump under the player’s thumb within a few seconds. Give the singer space by moving the Guide, microphone and color-answer interactions out of that passage.

For the loose Donkey Kong Country animation influence, the first art test is foot contact at phone size. Plant a foot against the deck on the downstroke, carry the hips past it, then let the foot release and the gills, scarf and tail follow. Give takeoff, the airborne kick and the landing distinct silhouettes. The [current player drawing](../../xochi-ios/scripts/player.gd) alternates two ground poses, then selects one airborne pose. Film the same short run with that baseline and a fuller stride before commissioning the rest of the cast.

Playtest one chorus first. Can a new player see the next deck, recover quickly, and choose a different jump on a second run? After one clean crossing, do they go back for another because the chorus makes a different line tempting? Their hands and ears decide whether to extend the level. The next chapter can then earn its song. Victor’s celebratory ending already supplies the destination.

### The local playable crossing

La Fiesta’s trajinero gives Xochi a lift. He leans forward and plants his pole as her feet touch down. From the same spot on deck, an immediate rightward jump landed on El Sol. Waiting 0.60 seconds and jumping while the hull surged cleared El Sol and reached the middle mooring in one flight. The second jump stays available for a correction. The shortcut and the flower roofs give players different reasons to revisit the same canal.

A baby and Rabbitbrije wait on the far quay. On arrival the baby runs to Xochi, Rabbitbrije hops, and all three move to the live Salta playhead. For the next phone playtest, watch whether someone sees the pole sweep, tries a later takeoff on their next run, and can tell who was waiting on the bank.

### Jade Run on a phone

[Auto-run research and phone playtest](JADE_AUTORUN.md) pairs the vocal map with a one-thumb route and a voluntary replay test.

Launch the sung *Salta* recording at 0:34 on the first deliberate tap. The rows below pair gestures with what a listener can hear in the shipped recording. Times refer to the first clean, ordinary boat run. A splash, brake or later attempt leaves the song running. The landings always follow the boats and Xochi’s feet.

| In the recording | In the crossing |
| --- | --- |
| 0:34 lead-in, with repeated *salta* around 0:39–0:41 | La Fiesta and El Sol carry the opening. Flick onto Amor’s flower roof and run into Mercado with the dahlias as the refrain opens. |
| Around 0:44–0:48, the singer turns from falling to getting up again | Jump from La Palma through the first gold flower to the chinampa. Take La Luna on the left or jump toward the jade helmet on the right. |
| Around 0:49–0:54, the band builds again | Jump from Lucero to Cielo for the second gold flower. Bear right and jump again from Nube for the third. |
| The final *brincar* is sustained around 0:56.4–0:57.3. The band returns at 0:58.83. | Azucena’s pink-and-gold bow faces the last open water. The deck playthrough landed its final jump at about 0:58.83. The double jump and jade shortcuts leave room for earlier or later arrivals. |

The second fleet shares the existing carved flower ornaments. Each boat has its own painted name and roof color. Musicians, papel picado and the family at the fiesta follow the live beat, including on a replay. Both jade crows restore an air jump on a descending helmet stomp. A hit from the side sends Xochi back to the florist. The deck route can clear without a fight.

Apple’s 2026 touch-design session recommends context-sensitive controls and feedback that stays legible around the thumb. *Skate City: New York* lets the same movement vocabulary support casual skating and trick mastery. For Xochi, test whether the player spots the second line while taking the first, then chooses another run to try it. A finish time can measure the payoff. A voluntary retry tells us whether the maneuver was inviting. [Apple touch design](https://developer.apple.com/videos/play/wwdc2026/358/) · [Skate City design](https://skatecitygame.com/newyork/presskit/)

### La Crecida on a phone

The harder crossing reuses the same *Salta* vocal from 0:34. At about 0:43.5, flick once above La Palma’s deck. At about 0:44.2, flick again at the crest. The rising marks take the place of the lyric on later attempts as the recording plays on. La Luna has left the next channel open. Cross above the crow or catch the helmet with your feet. Near 0:49, stay low for the next flower. The paired flicks return at Nube and Azucena. The camera and the music stay with the player through a splash. [Design and phone test](JADE_AUTORUN.md#the-next-crossing)

### Sube, Xochi on a phone

The [vertical escape](../../xochi-ios/scripts/ascent.gd) starts the sung *Salta* take at 0:34 as the tower appears. Wait for the voice or jump straight in. Only the first tap starts the flood. On the approach to landing two, look past the turquoise arrow to the pair of gold arrows on the left. Tap to leave the second ledge, then tap again near the top of the arc, about half a second later. The first flower marks the turn. The song continues through a fall, the halfway restart and a full replay. On a phone, check whether the player reads the gold pair before takeoff and can still hear the vocal through the splash.

### The flyers above the aqueduct

Build 27 keeps the same vocal entry at 0:34. After the opening three landings, follow the glints across Crowquistador’s dive with a double jump. Calabrija nods twice at the next turn. The same second tap about half a second after launch should let Xochi spring off the brim. Listen for the stomp as the petals scatter. On a later attempt, let Calabrija rise and jump underneath. The visual cues stay tied to the landing so the player can read both lines as the song plays on. [Touch checks for the three springs and a helmet](../../xochi-ios/tests/ascent_foes_spec.gd)
