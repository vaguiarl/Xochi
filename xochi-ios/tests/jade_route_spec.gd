extends "res://tests/salta_route_spec.gd"
## Drives both lines with a single finger through the actual viewport.
const ANCHOR := Vector2(780, 470)
# Single-flick takeoffs from La Palma, Lucero and Nube on a full-speed run.
const PALMA_JUMP := 3350
const LUCERO_JUMP := 5050
const NUBE_JUMP := 6370
var down := false
var touch_at := ANCHOR

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "--read-record" and args[1].begins_with("Xochi-QA-jade-") and args[1].is_valid_filename():
		open_test_profile(args[1], false)
		read_on_relaunch.call_deferred(args[2].to_int())
		return
	open_test_profile("Xochi-QA-jade-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()], true)
	run.call_deferred()

func press(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = pressed
	root.push_input(event, true)
	touch_at = at
	down = pressed

func drag(at: Vector2) -> void:
	if at.is_equal_approx(touch_at): return
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = at
	event.relative = at - touch_at
	event.screen_relative = event.relative
	root.push_input(event, true)
	touch_at = at

func lift() -> void:
	if down: press(touch_at, false)

func flick() -> void:
	lift()
	press(ANCHOR, true)
	drag(ANCHOR + Vector2.UP * 68)
	lift()

func lane(target: float) -> void:
	if not down: press(ANCHOR, true)
	var distance: float = target - level.depth.lateral - level.depth.lateral_velocity * .09
	drag(ANCHOR + Vector2.RIGHT * clampf(distance * 2.8, -74, 74))

func wait_at_florist() -> void:
	for i in 8: await step()
	var feet := player.position
	var patrol: Vector2 = level.crows[0].position
	var boats_at: Array[Vector2] = []
	for boat in level.boats.values(): boats_at.append(boat.position)
	for i in 120: await step()
	if not check(player.position == feet and standing_on(level.quays[1]) and level.crows[0].position == patrol
			and not level.auto_run_started and level.delivery_elapsed == 0 and level.delivery_leg == 2,
			"The florist, timer and visible helmet should wait for a new touch"): return
	for i in boats_at.size():
		if not check(level.boats.values()[i].position == boats_at[i], "Read both stationary deck lanes before starting"): return
	press(ANCHOR, true)
	press(ANCHOR, false)
	await step()
	if not check(level.auto_run_started and level.delivery_started and level.delivery_elapsed > 0
			and level.crows[0].position.distance_to(patrol) < 3 and player.velocity.x >= 0,
			"The first tap starts the clock and sends the visible crow continuously into flight"): return
	for i in boats_at.size():
		if not check(level.boats.values()[i].position.distance_to(boats_at[i]) < 4, "No deck may warp on the starting tap"): return

func replay_from_fiesta(song: AudioStreamPlayback) -> bool:
	await process_frame
	var button: Button = level.hud.overlay.find_child("Replay", true, false)
	var bounds := button.get_global_rect()
	if not check(level.hud.overlay.color.a == 0.0 and bounds.end.y < root.size.y * .45
			and bounds.size.y >= 85 and level.hud.get_global_rect().encloses(bounds),
			"The finish keeps the fiesta visible below the controls"): return false
	tap("Replay", 0)
	await step()
	return check(level.auto_run_started and level.delivery_started and level.delivery_elapsed > 0.0
			and level.music.get_stream_playback() == song and player.hyper_charges == 2 and level.bloom_count == 0,
			"The result button starts the next race directly on the current playback")

func race(shortcut: bool, steer_ticks := 24, skip_last_jump := false) -> float:
	var launches := [280, 410, 1015] if shortcut else [1140]
	launches.append(PALMA_JUMP)
	if shortcut: launches.append(4168)
	launches.append_array([5120 if shortcut else LUCERO_JUMP, NUBE_JUMP])
	if not skip_last_jump: launches.append(8004)
	var launch := 0
	var initial_jumps := jumps
	var initial_misses: int = level.misses
	var landed: Array = []
	var boarded_lateral := 0.0
	var roof_at := 0.0
	var peak_speed := 0.0
	var stomp_x := 0.0
	var boosted_ticks := 0
	var bird = level.crows[0]
	var arrival_at := 0.0
	for frame in 1680:
		var x := player.position.x
		if not shortcut and x < 1070:
			# One ordinary nudge, then thumb off through both moving decks.
			if frame == 0:
				press(ANCHOR, true)
				drag(ANCHOR + Vector2.RIGHT * 74)
			elif frame == steer_ticks:
				lift()
		else:
			if x < 3630: lane(-52 if shortcut and x < 1200 else -45)
			elif x < 4640: lane(42 if shortcut else -55)
			# Ride the second helmet toward Lucero’s outer rail. Landing
			# on its canopy would launch the next leap above the flower.
			elif shortcut and x < 5010: lane(95)
			elif not shortcut and x < 5160: lane(-6)
			else: lane(22)
		if launch < launches.size() and x >= launches[launch]:
			if shortcut and launch == 0 and not check(is_equal_approx(player.velocity.x, player.RUN_SPEED),
					"The helmet approach starts at ordinary stride"): return 0
			if not shortcut or launch == 0 or launch >= 3:
				if not check(player.is_on_floor(), "Ground jumps should leave a supporting deck"): return 0
			elif launch == 2:
				if not check(bird.defeated and not player.is_on_floor() and player._air_jump_available and landed.size() == 1,
						"Only a genuine stomp can restore this spent air jump before landing"): return 0
			flick()
			launch += 1
		var had_stomp: bool = bird.defeated
		var falling := player.velocity.y > 0
		var had_air_jump: bool = player._air_jump_available
		await step()
		peak_speed = maxf(peak_speed, player.velocity.x)
		if not bird.defeated:
			if not check(player.jade_boost_fraction == 0.0, "Decks and ordinary jumps cannot grant a jade kick"): return 0
		elif not had_stomp:
			stomp_x = player.position.x
			if not check(player.velocity.x >= player.RUN_SPEED * 1.4, "The stomp must accelerate Xochi's horizontal body velocity"): return 0
			if not check(shortcut and falling and not had_air_jump and player.velocity.y < 0 and player._air_jump_available,
					"The spent jump must return when descending feet cross the jade helmet"): return 0
		elif boosted_ticks < 30:
			boosted_ticks += 1
			if boosted_ticks == 30 and not check(player.position.x - stomp_x > player.RUN_SPEED * .5 + 35,
					"Over half a second the kick must carry Xochi at least 35 units beyond normal stride"): return 0
		var support: Node = level.depth.standing_surface()
		if support and (landed.is_empty() or landed.back() != support):
			landed.append(support)
			if support == level.boats.lirio:
				boarded_lateral = level.depth.lateral
			elif support == level.boats.sol:
				if not check(not down and boarded_lateral - level.depth.lateral > 40,
						"La Fiesta should ferry the hands-off rider sideways to meet El Sol"): return 0
			if support == level.boats.amor:
				if not check(support.on_roof(player.position), "Dahlias require a physical landing on Amor's canopy"): return 0
				roof_at = level.delivery_elapsed
			if support == level.quays.back(): arrival_at = level.delivery_elapsed
		if level.finished or level.retrying: break
	lift()
	if skip_last_jump:
		if not check(level.retrying and level._miss_kind == &"water" and level.delivery_leg == 3 and not level.finished,
				"The final open water takes a deliberate jump, even with the dahlias"): return 0
		return level.delivery_elapsed
	var expected := [level.quays[1]]
	if not shortcut: expected.append_array([level.boats.lirio, level.boats.sol])
	expected.append_array([level.boats.amor, level.quays[2], level.boats.jacaranda, level.boats.palma, level.quays[3]])
	if not shortcut: expected.append(level.boats.luna)
	expected.append_array([level.boats.lucero, level.boats.cielo, level.boats.nube, level.quays[4], level.boats.azucena, level.quays.back()])
	if not check(level.finished and level.delivery_leg == 4 and landed == expected and arrival_at > 0
			and level.delivery_elapsed - arrival_at <= .035 and level.used_jade_shortcut == shortcut
			and bird.defeated == shortcut and level.crows[1].defeated == shortcut and level.misses == initial_misses
			and (boosted_ticks == 30 if shortcut else boosted_ticks == 0)
			and launch == launches.size() and jumps - initial_jumps >= launches.size() and hyper_jumps == 0 and level.music.playing,
			"The entire chorus must deliver on landing with the chosen deck or double-helmet line. Surfaces %s" % str(landed)): return 0
	if not check(level.bloom_count == 3,
			"Three well-timed leaps should gather three marigolds: %s" % str(level.gathered)): return 0
	if not shortcut and not check(absf(level.delivery_elapsed - 24.83) < .16,
			"The clean deck line should land on the return of the band at source 58.83 s"): return 0
	print("[Jade] %s: peak %.1f, roof %.3f s, fiesta %.3f s" % [
			"two helmets" if shortcut else "decks", peak_speed, roof_at, level.delivery_elapsed])
	return level.delivery_elapsed

func miss_and_return(song: AudioStreamPlayback) -> void:
	# Leave the quay's open edge on the same water line used for the shortcut.
	var previous: float = level.music.get_playback_position()
	for frame in 180:
		lane(-52)
		await step()
		if level.retrying: break
	lift()
	if not check(level.retrying and level.misses == 1 and level._miss_kind == &"water", "A missed takeoff must produce a real splash"): return
	var frames := 0
	while level.retrying and frames < 50:
		OS.delay_msec(7)
		await step()
		frames += 1
	if not check(absf(frames / 60.0 - level.RETRY_SECONDS) < .035 and not level.auto_run_started
			and level.delivery_leg == 2 and level.bloom_count == 0 and not level.used_jade_shortcut and not level.crows[0].defeated
			and level.music.playing and level.music.get_stream_playback() == song and level.music.get_playback_position() > previous,
			"The splash should return to the florist in 0.27 s on the same advancing recording"): return
	print("[Jade] Water retry in %d ticks, same vocal playback." % frames)

func read_on_relaunch(expected: int) -> void:
	change_scene_to_file("res://jade_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	if not check(level.jade_best_ms == expected and level.previous_jade_best_ms == expected,
			"Recover the exact Jade best in a fresh game process"): return
	print("[Jade] RELAUNCH PASS ", expected)
	quit()

func check_relaunch(ms: int) -> bool:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), PackedStringArray(["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "--quit-after", "300",
			"--script", "res://tests/jade_route_spec.gd", "--", "--read-record", test_profile, str(ms)]), output, true)
	if code == 0 and "[Jade] RELAUNCH PASS %d" % ms in "\n".join(output): return true
	printerr("\n".join(output))
	return check(false, "A fresh process must recover the expected best")

func replace_record(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(contents)
	file.close()

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	var seed := preload("res://scripts/salta_campaign.gd").new()
	seed.complete_delivery(0, 13000)
	seed.complete_delivery(2, 17000)
	var campaign_path: String = seed.save_path
	var saved := FileAccess.get_file_as_bytes(campaign_path)
	var sprint_path := "user://jade-run-v1.json"
	replace_record(sprint_path, '{"version":1,"best_ms":4720}')
	change_scene_to_file("res://flower_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	for i in 3: await step()
	tap("Menu", 0)
	for i in 3: await step()
	tap("StageSelect", 0)
	for i in 3: await step()
	tap("JadeRun", 0)
	await scene_changed
	level = current_scene
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	if not check(level.scene_file_path == "res://jade_run.tscn" and level.depth.active and level.player.one_hand_controls
			and level.auto_run and level.crows[0].shortcut and level.song_start == 34 and not level.music.playing
			and SUNO_ID in level.song.tags.get("description", ""), "The stage picker opens the one-thumb run on the sung Salta cue"): return
	var path: String = level.JADE_RECORD
	if not check(level.jade_best_ms == 0 and level.previous_jade_best_ms == 0 and not FileAccess.file_exists(path) and level._read_record(sprint_path) == 4720,
			"A fresh profile has no Jade time"): return
	await wait_at_florist()
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	if not check(song != null and level.music.playing, "The first tap starts Salta with the race"): return
	var safe := await race(false, 18)
	if safe <= 0: return
	var safe_ms := roundi(safe * 1000.0)
	if not check(level.jade_best_ms == safe_ms and level.previous_jade_best_ms == 0, "Record the first completed delivery"): return
	if not await replay_from_fiesta(song): return
	var first_record := FileAccess.get_file_as_bytes(path)
	tap("Menu", 0)
	for i in 30: await step()
	if not check(level.menu_open and FileAccess.get_file_as_bytes(path) == first_record, "Pausing preserves the Jade record"): return
	tap("Resume", 0)
	await miss_and_return(song)
	if not check(FileAccess.get_file_as_bytes(path) == first_record and level.jade_best_ms == safe_ms, "A splash earns no new time"): return
	await wait_at_florist()
	var fast := await race(true)
	if fast <= 0: return
	var fast_ms := roundi(fast * 1000.0)
	if not check(level.jade_best_ms == fast_ms and level.previous_jade_best_ms == safe_ms, "The helmet line improves the local best"): return
	var best_record := FileAccess.get_file_as_bytes(path)
	if not await replay_from_fiesta(song): return
	if await race(false, 36) <= 0: return
	if not check(level.jade_best_ms == fast_ms and level.previous_jade_best_ms == fast_ms
			and FileAccess.get_file_as_bytes(path) == best_record and fast + .25 < safe and level.music.get_stream_playback() == song
			and FileAccess.get_file_as_bytes(campaign_path) == saved and level.campaign.best_for_delivery(0) == 13000
			and level.campaign.best_for_delivery(2) == 17000 and level.campaign.highest_unlocked == 1,
			"A slower replay preserves the Jade best, regular campaign and song"): return
	if not await replay_from_fiesta(song): return
	if await race(false, 24, true) <= 0: return
	for i in 20: await step()
	if not check(not level.auto_run_started and level.music.get_stream_playback() == song
			and level._read_record(sprint_path) == 4720 and FileAccess.get_file_as_bytes(path) == best_record,
			"Missing the final jump restores the florist, preserves both records and keeps the vocal playing"): return
	if not check_relaunch(fast_ms): return
	# All corruption fixtures live under this test's disposable user directory.
	var backup := FileAccess.get_file_as_bytes(path + ".bak")
	if not check(backup == first_record, "The former valid score backs up the faster one"): return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not check_relaunch(safe_ms): return
	for damaged in ['{"version":1,"bes', '{"version":0,"best_ms":200}', '{"version":1,"best_ms":"5000"}',
			'{"version":1,"best_ms":-1}', '{"version":1,"best_ms":3.5}']:
		replace_record(path, damaged)
		if not check_relaunch(safe_ms): return
	# A new record earned after recovering from a damaged primary must keep
	# the backup valid through the atomic replacement as well.
	reload_current_scene()
	await scene_changed
	level = current_scene
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	await wait_at_florist()
	if await race(true) <= 0: return
	if not check(level.jade_best_ms == fast_ms and level.previous_jade_best_ms == safe_ms
			and FileAccess.get_file_as_bytes(path + ".bak") == first_record,
			"A new winning time may replace the damaged primary and must retain the good backup"): return
	replace_record(path, "")
	replace_record(path + ".bak", "")
	if not check_relaunch(0): return
	print("[Jade] PASS (%.3f s faster at full stride, best survives replay, relaunch and backup recovery)." % (safe - fast))
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
