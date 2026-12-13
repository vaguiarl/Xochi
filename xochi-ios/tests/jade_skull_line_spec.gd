extends "res://tests/jade_route_spec.gd"
## Take the optional upper line from Jacaranda, stomp the skull in the other
## view, then miss the final gap to check the full race restarts on the song.

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	change_scene_to_file("res://jade_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	await wait_at_florist()
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	var skull = level.calabrijas[0]
	var takeoffs := [1140, 2450, 2565, PALMA_JUMP, LUCERO_JUMP, NUBE_JUMP]
	var next := 0
	var turned := false
	var stomp_x := 0.0
	var rejoined := false
	for tick in 1680:
		var x := player.position.x
		if not level.depth.active:
			lift() # The side-view rebound has no row-steering input.
		elif x < 1070:
			if tick == 0:
				press(ANCHOR, true)
				drag(ANCHOR + Vector2.RIGHT * 74)
			elif tick == 24: lift()
		elif x < 1800: lane(-45)
		elif x < 3200: lane(-102)
		elif x < 4640: lane(-55)
		elif x < 5160: lane(-6)
		else: lane(22)
		if next < takeoffs.size() and x >= takeoffs[next]:
			if next == 1 and not check(standing_on(level.boats.jacaranda),
					"Take off from the Jacaranda deck on the skull's side"): return
			flick()
			next += 1
		if not turned and x > 2740:
			tap("CanalView", 2)
			turned = true
		var spent: bool = not player._air_jump_available
		var falling: bool = player.velocity.y > 0
		await step()
		if skull.defeated and stomp_x == 0:
			stomp_x = player.position.x
			if not check(turned and not level.depth.active and next == 3 and spent and falling
					and player.velocity.y < 0 and player._air_jump_available and player.jade_boost_fraction == 0
					and level.misses == 0, "Land on the moving brim after both jumps and rebound in side view"): return
		if not rejoined and level.depth.standing_surface() == level.world.get_node("Chinampa"):
			rejoined = true
			tap("CanalView", 2)
		if level.retrying: break
	lift()
	if not check(stomp_x > 0 and rejoined and level.depth.active and level.retrying
			and level._miss_kind == &"water" and player.position.x > 8000 and level.delivery_leg == 3,
			"Rejoin the deck route with the dahlias, then miss the final gap"): return
	for tick in 32:
		await step()
		if not level.retrying: break
	if not check(not level.retrying and not skull.defeated and level.delivery_leg == 2
			and player.position.distance_to(level.respawns[0]) < 10 and level.music.playing
			and level.music.get_stream_playback() == song, "Restart with every foe and the same Salta playback"): return
	print("[Jade skull] PASS ", root.size, " double-jump from Jacaranda, brim at x", roundi(stomp_x),
			", Chinampa, final splash and every foe back on the same song.")
	level.music.stop()
	level.effect.stop()
	level.queue_free()
	song = null
	for i in 15:
		OS.delay_msec(16)
		await step()
	quit()
