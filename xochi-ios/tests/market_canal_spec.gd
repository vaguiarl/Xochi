extends "res://tests/salta_perspective_spec.gd"
## One finger steers through the market while another taps Salta. The buoy
## comparison starts at the same point on the deck on both attempts.
const MARKET_SONG_ID := "9028b2e0"

func board_ferry() -> void:
	var ferry: Node2D = level.boats.fiesta
	await walk(1418, level.depth.lane_at(ferry))
	# The wide-screen route stays on the lower bow instead of the canopy.
	var deck_route := "--wide" in OS.get_cmdline_user_args()
	await land(ferry, 72 if deck_route else 13)
	if not check(ferry.on_roof(player.position) != deck_route, "Board the intended deck or canopy"): return
	stick(0, 0)
	await step()

func cross_basin(early: bool) -> void:
	var ferry = level.boats.fiesta
	var receiver = level.boats.sol
	var original: AudioStreamPlayback = level.music.get_stream_playback()
	var start_time: float = level.delivery_elapsed
	var start_jumps := jumps
	var before_misses: int = level.misses
	var takeoff_lane: float = level.depth.lateral
	if not early:
		for i in 60:
			if ferry.position.x + ferry.width * .5 >= level.buoy_position.x: break
			await step()
			if not check(standing_on(ferry), "Wait for the buoy aboard La Fiesta"): return
		if not check(ferry.position.x + ferry.width * .5 >= level.buoy_position.x and ferry.takeoff_carry() > 140
				and level.ferry_cue() == &"jump",
				"The bow must reach the flower buoy during the visible pole push"): return
	else:
		if not check(ferry.takeoff_carry() == 0 and level.ferry_cue() == &"wait", "Depart before the pole has pushed"): return
	var at: float = player.position.x
	var local_at: float = at - ferry.position.x
	var age: float = ferry.stroke_age()
	stick(0, 1)
	jump()
	for frame in 220:
		await step()
		if frame == 42: jump()
		if frame > 10:
			aim(receiver.position.x + 2, level.depth.lane_at(receiver))
		if level.retrying or (frame > 5 and player.is_on_floor()): break
	print("[Mercado] ", "Early" if early else "Buoy", " at stroke ", snappedf(age, .01),
			" s, local ", roundi(local_at), ", flight ", roundi(player.position.x - at),
			", lane ", roundi(takeoff_lane), " → ", roundi(level.depth.lateral))
	if not check(jumps == start_jumps + 2 and hyper_jumps == 0, "Cross the basin with two ordinary taps"): return
	if early:
		if not check(level.retrying and level.misses == before_misses + 1 and level._miss_kind == &"water",
				"The identical double jump before the pole push must fall short in water"): return
		var playhead: float = level.music.get_playback_position()
		stick(0, 0)
		for i in 60:
			if OS.get_cmdline_args().find("--write-movie") < 0: OS.delay_msec(8)
			await step()
			if not level.retrying and standing_on(level.quays[1]): break
		if not check(level.checkpoint == 1 and standing_on(level.quays[1]) and level.delivery_leg == 3
				and level.delivery_elapsed > start_time + level.RETRY_SECONDS and level.music.playing
				and level.music.get_stream_playback() == original and level.music.get_playback_position() > playhead,
				"Keep the second bouquet and advancing performance on the timed checkpoint recovery"): return
	else:
		if not check(level.misses == before_misses and standing_on(receiver) and level.depth.on_lane(receiver),
				"The pole push must reach the next stall across the basin and in its actual lane"): return
		mark("pole crossing")

func run() -> void:
	var clean := "--clean" in OS.get_cmdline_user_args()
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	level = current_scene
	player = level.player
	for i in 8: await step()
	tap("Menu", 2)
	for i in 3: await step()
	tap("StageSelect", 2)
	for i in 3: await step()
	tap("MarketCanal", 2)
	await scene_changed
	movie = "--film" in OS.get_cmdline_user_args()
	level = current_scene
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in 26: await step()
	var recording := level.music.stream as AudioStreamOggVorbis
	if not check(level.scene_file_path == "res://market_canal.tscn" and level.depth.active and level.rear_layer.visible
			and level.music.playing and recording and MARKET_SONG_ID in recording.tags.get("description", "")
			and level.song_start == 36.0 and level.delivery_index == 1 and not level.delivery_started,
			"Enter Mercado through the game's route picker with its sung recording and stopped clock"): return
	var original: AudioStreamPlayback = level.music.get_stream_playback()
	var amor = level.boats.amor
	var limon = level.boats.limon
	await walk(308, level.depth.lane_at(amor))
	await land(amor, -34)
	await step()
	if not check(level.delivery_leg == 1, "Collect the florist's order on Amor"): return
	await walk(amor.position.x + 35, level.depth.lane_at(amor) - 11)
	await land(limon, -15, true)
	await walk(limon.position.x + 38, level.depth.lane_at(limon))
	await land(level.quays[1], 73)
	await walk(1290, -58)
	if not check(level.delivery_leg == 2 and level.checkpoint == 1, "Deliver the flowers at the market checkpoint"): return
	await board_ferry()
	if not check(level.delivery_leg == 3, "Receive the dancers' bouquet on La Fiesta"): return
	if not clean:
		await cross_basin(true)
		await board_ferry()
	if "--wide" in OS.get_cmdline_user_args():
		var ferry = level.boats.fiesta
		for frame in 300:
			await step()
			if ferry.stroke_age() < .05 and frame > 60: break
		if not check(ferry.stroke_age() < .05 and standing_on(ferry) and level.ferry_cue() == &"wait",
				"A rider who stays aboard can catch the next pole stroke"): return
	await cross_basin(false)
	await walk(level.boats.sol.position.x + 38, level.depth.lane_at(level.boats.sol))
	await land(level.quays.back(), 59)
	for i in 130:
		aim(3210, 41)
		await step()
		if level.finished: break
	stick_held = false
	var race_ms := roundi(level.delivery_elapsed * 1000)
	if not check(level.finished and not level.delivery_timed_out and level.delivery_leg == 4 and level.misses == (0 if clean else 1)
			and level.music.playing and level.music.get_stream_playback() == original and level.delivery_best_ms == race_ms,
			"Deliver to the dancers before the deadline and save the Mercado time"): return
	if clean and not check(level.delivery_elapsed < level.delivery_express_seconds,
			"A clean pole crossing can beat the boatman's benchmark"): return
	print("[Mercado] ", race_ms, " ms, ", level.misses, " misses and ", jumps, " ordinary jumps.")
	for i in (90 if movie else 8): await step()
	tap("NextStage", 2)
	await scene_changed
	level = current_scene
	player = level.player
	if not check(level.scene_file_path == "res://lantern_canal.tscn" and level.depth.active and level.music.playing,
			"The delivery result opens the playable night canal"): return
	print("[Mercado] PASS — stage picker to night canal")
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
