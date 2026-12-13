extends "res://tests/jade_route_spec.gd"
## Reach the bells through the stage picker. Use real, single-finger viewport
## events throughout, including on retry. No height or velocity writes.
const DOUBLES := [3, 6, 9, 11, 14, 16, 18]

func _tap_world() -> void:
	press(ANCHOR, true)
	lift()

func _rest(frames: int) -> void:
	for i in frames: await step()

func _climb(first: int, end: int) -> bool:
	for landing in range(first, end + 1):
		# Let the sombrero sweep by to visit every platform. Use the
		# alternate route in ascent_foes_spec for the three spring jumps.
		if landing in [7, 13, 17]:
			await _rest(45)
			if not check(level.incoming(level.tier).can_pass_below(), "Show a low escape after the sweep"): return false
		_tap_world()
		if landing in DOUBLES or landing in [4, 15]:
			var timing := 21 if landing in [4, 15] else (23 if landing == 11 else 29)
			await _rest(timing)
			_tap_world()
		for i in 100:
			await step()
			if level.tier == landing: break
		if not check(level.tier == landing, "Reach landing %d" % landing): return false
		await _rest(7)
	return true

func _retry_at(expected: int) -> bool:
	for i in 210:
		if not player.visible: break
		await step()
	if not check(not player.visible, "Touching the crest costs the attempt"): return false
	var frames := 0
	while not player.visible and frames < 36:
		frames += 1
		await step()
	if not check(frames <= 26 and player.visible and not level.started and level.tier == expected,
			"Restore the dry landing in less than half a second"): return false
	print("[Ascent] Retry at ", expected, " after ", frames, " ticks")
	return true

func run() -> void:
	var wide := "--wide" in OS.get_cmdline_user_args()
	root.size = Vector2i(1560, 720) if wide else Vector2i(1280, 720)
	var locale := "en" if wide else "es"
	replace_record(preload("res://scripts/progress.gd").PATH,
			JSON.stringify({"version": 1, "checkpoint": 0, "locale": locale}))
	change_scene_to_file("res://flower_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	await _rest(6)
	tap("Menu", 0)
	await _rest(4)
	tap("StageSelect", 0)
	await _rest(5)
	var button := level.find_child("Ascent", true, false) as Button
	if not check(button != null and not button.disabled and level.hud.overlay.get_global_rect().encloses(button.get_global_rect()),
			"Open the climb from a fresh save"): return
	tap("Ascent", 0)
	await scene_changed
	level = current_scene
	player = level.player
	await _rest(8)
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	var opening: float = level.music.get_playback_position()
	var surface: Vector2 = level.water.position
	await _rest(150)
	if not check(level.locale == locale and not level.started and level.water.position == surface
			and level.music.playing and opening >= 33.9, "Wait for the first touch with Salta playing"): return
	tap("Guide", 0)
	await _rest(2)
	if not check(not level.auto_steer and not level.started, "Changing guide cannot launch the run"): return
	press(ANCHOR, true)
	drag(ANCHOR + Vector2.RIGHT * 78)
	await _rest(16)
	lift()
	if not check(player.position.x > 405 and player.velocity.y < 0, "Manual drag steers the first jump"): return
	tap("Menu", 0)
	await _rest(4)
	var before := player.position
	surface = level.water.position
	await _rest(90)
	if not check(level.menu_open and player.position == before and level.water.position == surface,
			"Pause freezes the water, player and moving landings"): return
	tap("Replay", 0)
	await _rest(5)
	tap("Guide", 0)
	await _rest(4)
	if not check(level.auto_steer and not level.started and level.music.get_stream_playback() == song,
			"Full restart returns to the first tap without restarting Salta"): return
	if not await _climb(1, 2): return
	_tap_world()
	if not await _retry_at(0): return
	if not check(level.misses == 1 and level.collected == 0, "A single tap cannot clear the first tall gap"): return
	if not await _climb(1, 10): return
	if not check(level.checkpoint == 9 and level.collected == 1, "Bank one flower at the halfway boat"): return
	_tap_world()
	await _rest(5)
	_tap_world()
	if not await _retry_at(9): return
	if not check(level.misses == 2 and level.collected == 1 and level.music.get_stream_playback() == song
			and level.music.get_playback_position() > opening, "A rushed kick fails and keeps both song and checkpoint"): return
	if not await _climb(10, 18): return
	if not check(level.finished and level.collected == 7 and level.reunion._greeting and level.music.get_stream_playback() == song,
			"Reunite with three flowers over the original vocal"): return
	var time: float = level.elapsed
	surface = level.water.position
	await _rest(80)
	if not check(level.water.position == surface and level.elapsed == time, "The bells stop the flood and timer"): return
	tap("Replay", 0)
	await _rest(5)
	if not check(level.tier == 0 and level.misses == 0 and level.collected == 0 and not level.finished
			and not level.started and level.music.get_stream_playback() == song, "Clean replay, same recording"): return
	if not await _climb(1, 18): return
	if not check(level.finished and level.misses == 0 and level.collected == 7 and level.bounces == 0, "Clean run to the bells"): return
	time = level.elapsed
	tap("StageSelect", 0)
	await _rest(5)
	tap("FlowerRun", 0)
	await scene_changed
	level = current_scene
	player = level.player
	await _rest(8)
	if not check(level.flower_delivery and not level.auto_run, "Return to the original delivery"): return
	print("[Ascent] PASS ", locale, " 18 landings, 3 flowers, clean time ", time, ", manual, pause, flood, two retries, song, replay, return")
	song = null
	level.queue_free()
	for i in 14:
		OS.delay_msec(15)
		await step()
	quit()
