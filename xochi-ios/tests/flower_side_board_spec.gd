extends "res://tests/one_hand_delivery_spec.gd"
## Replay the first iPhone boarding gesture while La Fiesta arrives, recedes,
## and passes on both sides of its travel. No upward flick is sent.

func step() -> void:
	# This driver streams the native touch trajectory itself.
	await physics_frame
	await process_frame

func run() -> void:
	var wide := "--wide" in OS.get_cmdline_user_args()
	root.size = Vector2i(1560, 720) if wide else Vector2i(1280, 720)
	var width_points := 780.0 if wide else 667.0
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	level = current_scene
	player = level.player
	connect_jumps()
	for i in 5: await step()
	tap("CanalView", 1)
	var fiesta: Node2D = level.boats.fiesta
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	var missed: Array[String] = []
	var signboard = level.find_child("SideDeliverySign", true, false)
	var trials := 0
	for wait_ticks in range(6, 454, 18):
		level.replay()
		jumps = 0
		hyper_jumps = 0
		for i in wait_ticks: await step()
		if not check(signboard and signboard.visible and signboard.boat_name == fiesta.display_name,
				"Side view must identify the active boat before takeoff"): return
		var anchor_point := root.get_visible_rect().size * Vector2(.39, .75)
		var units_per_point := root.get_visible_rect().size.x / width_points
		touch(anchor_point, true)
		for i in 3: await step()
		for i in range(1, 30):
			var distance := minf(52.0, 110.0 * i / 60.0)
			drag(anchor_point + Vector2.RIGHT * distance * units_per_point)
			await step()
		var took_off := false
		var boarded := false
		var near_edge := 0.0
		for i in 81:
			await step()
			if not player.is_on_floor() and player.velocity.y < 0:
				took_off = true
			if player.position.x >= 360 and is_zero_approx(near_edge):
				near_edge = fiesta.position.x - fiesta.width * .5
			if level.delivery_leg == 1 and level.depth.standing_surface() == fiesta:
				boarded = true
		release_thumb()
		for i in 24:
			await step()
			if level.delivery_leg == 1 and level.depth.standing_surface() == fiesta:
				boarded = true
		trials += 1
		if not check(signboard.visible and signboard.boat_name == level.words("Florist", "Florista"),
				"The nameboard must move from La Fiesta to the florist on pickup"): return
		if not (took_off and boarded and jumps == 1 and hyper_jumps == 0 and level.misses == 0
				and level.delivery_leg == 1 and level.depth.standing_surface() == fiesta
				and not fiesta.on_roof(player.position) and player._air_jump_available
				and not level.depth.active and level.music.get_stream_playback() == song):
			missed.append("wait=%d, stern=%.0f, takeoff=%s, boarded=%s, miss=%s, feet=%s" % [
				wait_ticks, near_edge, took_off, boarded, level._miss_kind, player.position.round()])
	if not check(missed.is_empty(), "One slow 52-point right swipe should board La Fiesta in each phase: " + "; ".join(missed)): return
	print("[Flower side boarding] PASS ", trials, " starting phases, slow 52-point swipe, same song, first bouquet")
	await shutdown()
