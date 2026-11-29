# Working on Xochi

Start a music or platformer design task with the [vocal soundtrack index](design/soundtrack/README.md). It links Victor’s existing route and music records and identifies the sung passages in the shipped audio. Use the game code for the current behavior and Victor’s dated choices for creative intent.

## Keep each pass small

- State one decision to make or one observable change to test. For a new crossing, name the recording, timestamp, proposed thumb action, and the sign that it feels right on a phone.
- Look up known paths, IDs, and test receipts with shell tools first. For a substantial inventory, send a fresh-context low-cost reader a few paths and one question. Request at most five findings with source locations. Cache verified facts in the soundtrack index or existing test record when they change.
- For routine implementation after the design is settled, give a low-cost writer one target, a reference, the intended behavior, and one acceptance check. Keep the existing project’s movement, audio, and save contracts explicit. A small direct edit can cost less than delegating it.
- Reserve the lead designer or a reasoning model for choices that affect game feel, interpreting ambiguous lyrics, and unresolved physics bugs. Ask Victor for his ear when two plausible takes imply different characters. Escalate with a clip and a specific choice.
- Run the check relevant to the change. A music-label correction needs a tag comparison. A jump-window change needs an actual crossing, one missed jump, a retry with continuous music, and a phone feel check. Record the result and open decision in a few lines.

This adapts Victor’s research-model-router and Spotify Engineering’s bulk-reader / scoped-writer approach. Its local named roles request Luna for bounded reading and writing. Fresh contexts and short receipts keep the catalog and entire conversation out of repeated prompts. For a cost comparison, record total usage including workers and retries when the client exposes it. Report unknown when it does not.

## iOS compression

Victor’s reference is Pied Piper from HBO’s *Silicon Valley*. Aim for a much smaller game while keeping the sung performances, painted canal detail and immediate double jump. Measure the device bundle, peak and settled memory, frame intervals, and whether the song keeps playing through a missed boat.

## Gamer playtest

Use the project agent `xochi_gamer` when changing controls, hazard readability or the rhythm of a crossing. Give it the candidate and the player’s objective. Let it discover the controls from the game. Ask for a recording or frames from its own attempts, the furthest delivery it reached, what changed after a miss, and the first moment it wanted to try again or give up.

## Product review

Ask the project agent `xochi_product_manager` to vet a candidate for a named audience, for example “Vet this build for broad iPhone release.” Give it the revision and the latest [iOS test receipts](xochi-ios/TEST-RESULTS.md). A HOLD records the player-facing problem and the evidence needed to reconsider it. Victor decides when to release.
