extends "res://tests/salta_perspective_spec.gd"
## Drive the actual opening scene with one finger on the stick and one on Salta.
## --wide adds a missed landing. --film follows a direct delivery line with the same miss.

var read_best := 0
var with_miss := false
var failed := false

func check(condition: bool, message: String) -> bool:
	if not condition: failed = true
	return super(condition, message)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "--read-best" and args[1].begins_with("Xochi-QA-") and args[1].is_valid_filename():
		read_best = args[2].to_int()
		open_test_profile(args[1], false)
		run.call_deferred()
	else:
		super()

func step() -> void:
	var was_retrying: bool = is_instance_valid(level) and level.flower_delivery and level.retrying
	var previous_time: float = level.delivery_elapsed if was_retrying else 0.0
	var previous_leg: int = level.delivery_leg if was_retrying else -1
	await super()
	if was_retrying and is_instance_valid(level):
		check(level.delivery_leg == previous_leg and is_equal_approx(level.delivery_elapsed - previous_time, 1.0 / 60),
				"Each splash/recovery tick must cost race time while preserving the order")

func open_flower_run() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	level = current_scene
	player = level.player
	stick_held = false
	strafe_speed = 0
	jumps = 0
	hyper_jumps = 0
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in 36: await step()
	var record := level.music.stream as AudioStreamOggVorbis
	check(level.scene_file_path == "res://flower_run.tscn" and level.flower_delivery
			and level.stage_index == 0 and level.depth.active and level.rear_layer.visible
			and level.hud.stick.is_visible_in_tree() and level.hud.jump.is_visible_in_tree()
			and record and SUNO_ID in record.tags.get("description", "") and level.music.playing
			and not level.delivery_started and level.delivery_elapsed == 0 and level.delivery_limit == 32
			and level.hud.race.remaining.text == "32.0 s" and level.hud.race.delivered.text == "0 / 2",
			"Open directly on the playable rear flower run with the sung Salta and a stationary clock")

func check_first_boat_sign() -> bool:
	var rear = level.rear_layer.get_child(0)
	var sign = rear.get_node_or_null("FirstBoatSign")
	if level.delivery_best_ms > 0:
		return check(sign == null, "A saved clear should retire the first-boat guide")
	var flagged_model = rear._delivery_art.pennant.get_parent()
	return check(sign != null and sign.visible and sign.boat_name == level.boats.fiesta.display_name
			and sign.boat_name in level.hud.race.instruction.text
			and sign.boat_name in level.hud.race.opening_tip
			and flagged_model == rear._surfaces[level.boats.fiesta]
			and sign.position.distance_to(rear.camera3.unproject_position(rear._delivery_art.cloth.global_position)) < 1.0,
			"The opening nameboard should identify the same boat as the HUD and sit on its moving mast")

func verify_leg(expected: int, message: String) -> bool:
	# process_frame precedes the HUD's _process. Give it a frame to present this exchange.
	await process_frame
	var race: Control = level.hud.race
	var remaining_s: float = level.delivery_limit - level.delivery_elapsed
	var displayed_s := float(race.remaining.text.trim_suffix(" s"))
	return check(level.delivery_leg == expected and race.delivered.text == "%d / 2" % (expected >> 1)
			and absf(displayed_s - remaining_s) <= .12,
			message + " (got leg %d, expected %d)" % [level.delivery_leg, expected])

func reach_friends() -> void:
	var arrival: Node2D = level.quays.back()
	await land(arrival, 71)
	# Arrive outside the friends' lane first. Simply walking far enough does not deliver.
	await walk(2280, -105)
	await walk(2336, -105)
	if not check(not level.finished and standing_on(arrival), "Walking past the friends on the wrong side must leave the order open"): return
	for i in 120:
		aim(2340, 0)
		await step()
		if level.finished: break
		# The shortcut attempt has no valid order and may stop on their actual spot.
		if absf(level.depth.lateral) < 8 and level.delivery_leg == 0: break
	if level.finished: stick_held = false
	else: stick(0, 0)

func board_amor() -> void:
	var amor: Node2D = level.boats.amor
	await walk(1320, level.depth.lane_at(amor))
	if level.crows[1].state != &"recover": await next_cue(level.crows[1], &"recover")
	await land(amor, -53)
	await step()

func jump_to_luna() -> void:
	var amor: Node2D = level.boats.amor
	var luna: Node2D = level.boats.luna
	await walk(amor.position.x+35, level.depth.lane_at(amor)-20)
	await land(luna, 23, true)
	await step()

func shortcut_and_timeout() -> void:
	var sol: Node2D = level.boats.sol
	var mooring: Node2D = level.quays[1]
	await walk(347, level.depth.lane_at(sol))
	await land(sol, 16, true)
	await step()
	if not check(sol.on_roof(player.position) and level.delivery_leg == 0,
			"The shortcut onto the canopy must leave both deliveries open"): return
	await land(mooring, 66)
	await walk(1220, 18)
	if not await verify_leg(0, "A florist visit before La Fiesta must leave the first pickup open"): return
	if not check(level.checkpoint == 0, "An empty-handed visit must keep the first boat reachable after a splash"): return
	await board_amor()
	if not await verify_leg(0, "Amor cannot supply the second bouquet out of order"): return
	await jump_to_luna()
	await reach_friends()
	if not check(not level.finished and not level.delivery_timed_out and level.campaign.highest_unlocked == 0
			and standing_on(level.quays.back()) and player.position.x >= 2315 and absf(level.depth.lateral) < 66,
			"Reaching the actual friends without the bouquets must not finish Salta or unlock Corrientes"): return
	var playback: AudioStreamPlayback = level.music.get_stream_playback()
	var position_before: float = level.music.get_playback_position()
	for i in 2000:
		await step()
		if level.delivery_timed_out: break
	if not check(level.delivery_timed_out and not player.active
			and absf(level.delivery_elapsed - level.delivery_limit) <= .018 and level.delivery_best_ms <= 0
			and level.campaign.highest_unlocked == 0 and not level.find_child("NextStage", true, false), "The 32-second deadline must stop this unfilled order without a score"): return
	var stopped_at: float = level.delivery_elapsed
	for i in 30: await step()
	if not check(level.delivery_elapsed == stopped_at and level.delivery_leg == 0, "The expired clock must stay stopped"): return
	var jade := level.find_child("TryJade", true, false) as Button
	if not check(jade and jade.is_visible_in_tree() and jade.get_global_rect().size.y >= 60,
			"The first timeout should also offer a direct Jade Run start"): return
	tap("Replay", 2)
	for i in 16:
		OS.delay_msec(6)
		await step()
	if not check(not level.delivery_timed_out and not level.delivery_started and level.delivery_leg == 0
			and level.delivery_elapsed == 0 and level.checkpoint == 0 and player.active and player.is_on_floor()
			and level.music.playing and level.music.get_stream_playback() == playback
			and level.music.get_playback_position() > position_before, "Replay must restore the order at launch while keeping the same advancing recording"): return
	print("[FlowerRun] Physical canopy shortcut rejected, no false unlock, deadline ", stopped_at, " s, same-song replay.")

func pause_clock() -> void:
	stick(0, 0)
	tap("Menu", 2)
	var stopped_at: float = level.delivery_elapsed
	var feet := player.position
	for i in 70: await step()
	if not check(level.menu_open and stopped_at > 0 and level.delivery_elapsed == stopped_at and player.position == feet,
			"Pausing stops the live delivery clock and Xochi"): return
	tap("Resume", 2)
	for i in 5: await step()
	check(not level.menu_open and level.delivery_elapsed > stopped_at, "Resume restarts the same delivery clock")

func deliver(wait_at_counter := 0) -> void:
	var prior_best: int = level.delivery_best_ms
	var initial_jumps := jumps
	var fiesta: Node2D = level.boats.fiesta
	var sol: Node2D = level.boats.sol
	var mooring: Node2D = level.quays[1]
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	await walk(320, level.depth.lane_at(fiesta))
	if not check(level.delivery_started and level.delivery_elapsed > 0 and level.delivery_leg == 0,
			"The timer begins once Xochi leaves her starting spot"): return
	if not movie: await pause_clock()
	await next_cue(level.crows[0], &"recover")
	await land(fiesta, -63)
	await step()
	if not await verify_leg(1, "La Fiesta touchdown must pick up the florist's bouquet"): return
	if prior_best == 0:
		var rear = level.rear_layer.get_child(0)
		var sign = rear.get_node_or_null("FirstBoatSign")
		if not check(sign and sign.visible and sign.boat_name == level.words("Florist", "Florista")
				and rear._delivery_art.pennant.get_parent() == rear._surfaces[mooring],
				"The first pickup moves the marker to the florist’s basket"): return
	await walk(fiesta.position.x+25, level.depth.lane_at(fiesta)+18)
	await land(sol, -70)
	await cross_moth_lane(sol, mooring, 68 if movie else 24)
	if not movie:
		await walk(1180, 115)
		await walk(1220, 115)
		if not await verify_leg(1, "Reaching the middle quay beyond the florist's lane must preserve the carried bouquet"): return
	await walk(1220, level.depth.lane_at(mooring))
	if not await verify_leg(2, "The florist must take the first bouquet in person"): return
	if not check(level.checkpoint == 1, "The first handoff should unlock the middle checkpoint"): return
	for i in wait_at_counter: await step()
	if with_miss:
		var before: float = level.delivery_elapsed
		await lateral_miss(mooring)
		if not check(level.delivery_elapsed > before + level.RETRY_SECONDS and level.delivery_leg == 2,
				"The checkpoint miss must spend race time and retain the first delivery"): return
	await board_amor()
	if not await verify_leg(3, "Amor touchdown must supply the friends' bouquet"): return
	await jump_to_luna()
	if movie:
		await land(level.quays.back(), 71)
		stick(0, 1)
		for i in 150:
			await step()
			if level.finished: break
		stick_held = false
	else:
		await reach_friends()
	if not check(level.finished and level.delivery_leg == 4 and not level.delivery_timed_out and level.delivery_elapsed < level.delivery_limit
			and level.campaign.highest_unlocked == 1 and level.misses == int(with_miss) and hyper_jumps == 0
			and level.music.playing and level.music.get_stream_playback() == song,
			"Two ordered deliveries must reunite Xochi with her friends and unlock Corrientes using ordinary jumps"): return
	var result_ms := roundi(level.delivery_elapsed * 1000)
	var best_ms := result_ms if prior_best == 0 else mini(result_ms, prior_best)
	if not check(level.delivery_best_ms == best_ms and jumps - initial_jumps == 7,
			"The saved best must be the fastest winning clock and both boats must take ordinary jumps"): return
	print("[FlowerRun] ", root.size, " completed in ", result_ms, " ms, ",
			jumps - initial_jumps, " ordinary jumps, ", level.misses, " misses; best ", best_ms, " ms.")
	mark("two delivered")
	var finished_at: float = level.delivery_elapsed
	for i in (103 if movie else 24): await step()
	if not check(level.delivery_elapsed == finished_at, "The winning clock must hold at the scored time"): return

func verify_saved_score(best_ms: int) -> void:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), PackedStringArray(["--headless", "--fixed-fps", "60",
			"--quit-after", "600", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "res://tests/flower_run_spec.gd", "--", "--read-best", test_profile, str(best_ms)]), output, true)
	if code != 0 or not "[FlowerRun] RELAUNCH PASS" in "\n".join(output):
		printerr("\n".join(output))
		check(false, "Fresh process failed to recover the earned delivery time")

func shutdown() -> void:
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()

func run() -> void:
	movie = "--film" in OS.get_cmdline_user_args()
	with_miss = "--wide" in OS.get_cmdline_user_args() or movie
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	await open_flower_run()
	if not check_first_boat_sign(): return
	if read_best > 0:
		if not check(level.delivery_best_ms == read_best and level.campaign.highest_unlocked == 1,
				"Read the exact prior best and Corrientes unlock on relaunch"): return
		print("[FlowerRun] RELAUNCH PASS ", read_best)
		await shutdown()
		return
	if not movie:
		await shortcut_and_timeout()
		await walk(245, 0)
		await lateral_miss(level.quays[0], 0)
		if not check_first_boat_sign(): return
		# Use the same initial boat and patrol phases on both positive routes.
		await open_flower_run()
	await deliver()
	if failed: return
	if not movie:
		var best_ms: int = level.delivery_best_ms
		if not with_miss:
			tap("Replay", 2)
			for i in 36: await step()
			await deliver(240)
			if not check(roundi(level.delivery_elapsed * 1000) > best_ms and level.delivery_best_ms == best_ms,
					"A slower successful replay must preserve the faster personal best"): return
		verify_saved_score(best_ms)
		var jade := level.find_child("TryJade", true, false) as Button
		if not check(jade and jade.is_visible_in_tree(), "A complete delivery should offer the sprint alongside the next chapter"): return
		tap("NextStage", 2)
		await scene_changed
		level = current_scene
		player = level.player
		if not check(level.scene_file_path == "res://trenza_canal.tscn" and level.depth.active and level.music.playing, "Continue from Flower Run into La trenza del canal"): return
	if failed: return
	print("[FlowerRun] PASS")
	await shutdown()
