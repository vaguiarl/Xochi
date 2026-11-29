extends "res://tests/salta_perspective_spec.gd"
## Drive the route through the actual touch controls. The wide run tries one
## jump from the back of Amor's sweep, then catches the terrace on a later pass.

const NIGHT_ID := "47903d84-7840-4ea8-bc9b-e4ec7190ab59"

func run() -> void:
	var wide := "--wide" in OS.get_cmdline_user_args()
	movie = "--film" in OS.get_cmdline_user_args()
	root.size = Vector2i(1560, 720) if wide else Vector2i(1280, 720)
	change_scene_to_file("res://lantern_canal.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for tick in 36: await step()
	var recording := level.music.stream as AudioStreamOggVorbis
	if not check(recording and NIGHT_ID in recording.tags.get("description", "")
			and level.music.playing and level.music.get_playback_position() >= 14.0
			and level.delivery_index == 2 and level.depth.active and level.rear_layer.visible
			and not level.delivery_started, "Launch under the original Noche verse in rear view"): return
	var playback: AudioStreamPlayback = level.music.get_stream_playback()
	var fiesta: Node2D = level.boats.fiesta
	var sol: Node2D = level.boats.sol
	var mooring: Node2D = level.quays[1]
	var amor: Node2D = level.boats.amor
	var terrace: Node2D = level.quays.back()
	await walk(325, level.depth.lane_at(fiesta))
	if not movie:
		tap("Menu", 2)
		var elapsed: float = level.delivery_elapsed
		var vessel_clock: float = amor.clock
		for tick in 23: await step()
		if not check(level.menu_open and elapsed > 0 and level.delivery_elapsed == elapsed and amor.clock == vessel_clock,
				"Pause holds the clock and the moving landing"): return
		tap("Resume", 2)
	await land(fiesta, -47)
	await step()
	if not check(level.delivery_leg == 1, "Collect the marigolds aboard La Fiesta"): return
	await walk(fiesta.position.x + 20, level.depth.lane_at(fiesta))
	await land(sol, 10)
	await land(mooring, 60)
	await walk(1048, 37)
	if not check(level.delivery_leg == 2 and level.checkpoint == 1,
			"Deliver the first bouquet to the florist on the raised middle landing"): return
	await board_amor(amor)
	if not check(level.delivery_leg == 2 and level.ferry_cue().is_empty() and not amor.on_roof(player.position),
			"An ordinary Amor deck landing must leave the canopy bouquet in place"): return
	if not movie:
		await land(amor, 22)
		await step()
		if not check(level.delivery_leg == 2 and not amor.on_roof(player.position),
				"A single jump from Amor's deck cannot reach its canopy"): return
	await reach_canopy(amor)
	if not check(level.delivery_leg == 3 and amor.on_roof(player.position), "Take the dahlias from the lantern canopy"): return
	if wide:
		await miss_from_back_of_sweep(amor, terrace)
		await board_amor(amor)
		await reach_canopy(amor)
	await wait_for_sweep(amor, true, not movie and not wide)
	if movie:
		# Let the jump cue read while Amor completes the front of its sweep.
		for tick in 44: await step()
		if not check(level.ferry_cue() == &"lantern_jump", "The jump cue stays open through the bow's turn"): return
	await land(terrace, 35)
	await step()
	if not check(level.delivery_leg == 3 and level.ferry_cue().is_empty() and not level.finished and standing_on(terrace),
			"Landing on the high terrace precedes its final basket"): return
	for tick in 100:
		aim(1836, 69)
		await step()
		if level.finished: break
	stick_held = false
	if not check(level.finished and not level.delivery_timed_out and level.delivery_leg == 4
			and level.delivery_elapsed < level.delivery_limit and level.misses == int(wide)
			and level.delivery_best_ms == roundi(level.delivery_elapsed * 1000) and hyper_jumps == 0
			and level.music.playing and level.music.get_stream_playback() == playback,
			"Both handoffs score the run on the raised terrace with the same night performance"): return
	mark("night terrace delivered")
	print("[LanternCanal] PASS ", root.size, " ", roundi(level.delivery_elapsed * 1000), " ms, ",
			jumps, " ordinary jumps, ", level.misses, " misses.")
	for tick in (70 if movie else 12): await step()
	level.queue_free()
	for tick in 14:
		OS.delay_msec(16)
		await step()
	quit()

func board_amor(amor: Node2D) -> void:
	await walk(1190, -51)
	# Time the approach to the exposed stern at the back of the boat.
	# The moving roof sits closer to its bow. The recording runs independently of these windows.
	for tick in 360:
		if amor.position.x < (1490 if movie else 1420): break
		await step()
	await land(amor, -60)
	await step()

func reach_canopy(amor: Node2D) -> void:
	var before := jumps
	await land(amor, 24, true)
	await step()
	check(standing_on(amor) and amor.on_roof(player.position) and jumps == before + 2,
			"Two distinct touch presses must put Xochi on Amor's moving lantern canopy")

func wait_for_sweep(amor: Node2D, near_terrace: bool, leaving := false) -> void:
	stick(0, 0)
	var previous := amor.position.x
	for tick in 360:
		await step()
		var x := amor.position.x
		var in_window := x >= 1498 and (x < previous if leaving else x > previous)
		if leaving: in_window = in_window and x < 1504
		if not near_terrace: in_window = x < 1360 and x < previous
		if in_window:
			var cue := &"lantern_jump" if near_terrace else &"lantern_wait"
			if not check(level.ferry_cue() == cue, "The roof rider sees the cue for this takeoff window"): return
			mark("terrace in reach" if near_terrace else "boat recedes from terrace")
			return
		previous = x
	check(false, "Amor must carry the roof rider between both takeoff windows")

func miss_from_back_of_sweep(amor: Node2D, terrace: Node2D) -> void:
	await wait_for_sweep(amor, false)
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	var before: float = level.delivery_elapsed
	var count := jumps
	aim(terrace.position.x + 35, level.depth.lane_at(terrace))
	jump()
	for tick in 170:
		await step()
		if level.retrying: break
		aim(terrace.position.x + 35, level.depth.lane_at(terrace))
	if not check(level.retrying and level._miss_kind == &"water" and jumps == count + 1,
			"The same single jump released at Amor's rear limit falls short of the terrace"): return
	stick(0, 0)
	var boat_clock: float = amor.clock
	var playhead: float = level.music.get_playback_position()
	var ticks := 0
	while level.retrying and ticks < 40:
		OS.delay_msec(9)
		await step()
		ticks += 1
	for tick in 14:
		await step()
		if standing_on(level.quays[1]): break
	print("[LanternCanal] Water recovery ", ticks, " ticks, boat +", snappedf(amor.clock - boat_clock, .001),
			" s, recording +", snappedf(level.music.get_playback_position() - playhead, .001), " s.")
	check(absf(ticks / 60.0 - level.RETRY_SECONDS) < .035 and amor.clock > boat_clock + .23
			and level.delivery_elapsed > before + level.RETRY_SECONDS and standing_on(level.quays[1])
			and level.checkpoint == 1 and level.delivery_leg == 3 and level.misses == 1
			and level.music.playing and level.music.get_stream_playback() == song
			and level.music.get_playback_position() > playhead,
			"Fast retry returns to the florist with the order, moving boat and recording intact")
