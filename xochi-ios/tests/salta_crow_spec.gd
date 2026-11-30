extends "res://tests/salta_route_spec.gd"
## Use the same two thumb controls for a mistimed crossing and an early escape.

func watch_from(crow: Node2D, fiesta: Node2D, roof: bool) -> void:
	run_direction(0)
	await next_cue(crow, &"warning")
	var warning_ticks := 0
	var dive_ticks := 0
	var origin := crow.position.x
	var last_x := origin
	var attack_direction := 0.0
	var most_travel := 0.0
	for i in 135:
		var perched: bool = fiesta.on_roof(player.position)
		if not check(standing_on(fiesta) and perched == roof and level.crow_catches == 1,
				"Xochi should keep her footing through a complete pass"): return
		if crow.state == &"warning":
			warning_ticks += 1
		elif crow.state == &"dive":
			if dive_ticks == 0:
				origin = crow.position.x
				attack_direction = crow.facing
			elif not check((crow.position.x - last_x) * attack_direction >= -0.1, "A committed dive should continue across its lane"): return
			dive_ticks += 1
			most_travel = maxf(most_travel, absf(crow.position.x - origin))
			last_x = crow.position.x
		elif crow.state == &"recover":
			break
		await step()
	check(warning_ticks >= 45 and dive_ticks >= 38 and most_travel > 90.0,
			"See a full warning, then a flying pass from the safety of the boat")

func crossing() -> void:
	var crow: Node2D = level.crows[0]
	var fiesta: Node2D = level.boats.fiesta
	var launch := level.find_child("Launch", true, false)
	await walk_to(325)
	await next_cue(crow, &"dive")
	var sound: AudioStreamPlayback = level.music.get_stream_playback()
	var last_audio: float = level.music.get_playback_position()
	run_direction(1)
	jump()
	var retry_ticks := 0
	var catch_playhead := 0.0
	var last_feet := player.position
	var saw_dive := false
	for i in 145:
		var airborne := not player.is_on_floor()
		saw_dive = saw_dive or crow.state == &"dive"
		OS.delay_msec(9) # The headless audio mixer uses wall time.
		await step()
		var now: float = level.music.get_playback_position()
		if not check(level.music.playing and level.music.get_stream_playback() == sound and now + .002 >= last_audio,
				"The recorded Salta must continue through a crow catch"): return
		last_audio = now
		if level.retrying:
			if retry_ticks == 0:
				if not check(saw_dive and airborne and last_feet.x >= crow.left_x and last_feet.x <= crow.right_x
						and level.crow_catches == 1, "Only catch the airborne player in the advertised lane"): return
				catch_playhead = now
				print("[SaltaCrow] caught in flight at ", last_feet.round())
				run_direction(0)
			retry_ticks += 1
		elif retry_ticks > 0 and player.active and standing_on(launch):
			break
		last_feet = player.position
	if not check(retry_ticks > 0 and retry_ticks <= 36 and level.misses == 1 and standing_on(launch)
			and last_audio > catch_playhead + .04, "Recover quickly at the launch while the song advances"): return
	await walk_to(325)
	await next_cue(crow, &"warning")
	await leap(fiesta, -75)
	await walk_to(fiesta.position.x - 72)
	await watch_from(crow, fiesta, false)
	await leap(fiesta, 23)
	await walk_to(fiesta.position.x + 22)
	await watch_from(crow, fiesta, true)
	if not check(level.misses == 1 and level.crow_catches == 1, "The early crossing and both boat waits must be safe"): return
	tap("Menu", 0)
	for i in 4: await step()
	tap("Replay", 0)
	for i in 8: await step()
	if not check(level.crow_catches == 0 and level.misses == 0 and standing_on(launch), "Replay must reset the encounter"): return
	await walk_to(325)
	await next_cue(crow, &"dive")
	# Let the crow commit to its pass before the second tap clears its back.
	while crow.state == &"dive" and crow.state_time < .30: await step()
	await leap(fiesta, -55, true, 12)
	if not check(level.crow_catches == 0 and level.misses == 0 and hyper_jumps == 0,
			"A second ordinary tap should clear the same incoming dive"): return
	print("[SaltaCrow] PASS: telegraphed catch, continuous music, early and double-jump escapes, safe deck and canopy.")
	sound = null
	level.queue_free()
	for i in 12:
		OS.delay_msec(16)
		await step()
	quit()
