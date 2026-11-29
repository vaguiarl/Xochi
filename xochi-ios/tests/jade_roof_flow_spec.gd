extends "res://tests/jade_route_spec.gd"
## Check the player’s opening roof approach and the framing of a short or deep finish.

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1152, 648)
	change_scene_to_file("res://jade_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	for flick_tick in [169, 175, 190, 203]:
		if not await cross_to_amor(flick_tick): return
		level.replay()
	if not await cross_to_amor(155, false): return
	if not await check_finish_framing(): return
	print("[RoofFlow] PASS: early and late steers reach the real flower canopy; riding below keeps the order open.")
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()

func cross_to_amor(flick_tick: int, reach_roof := true) -> bool:
	for i in 10: await step()
	var view := root.get_visible_rect().size
	var roof_at := 0.0
	var boarded_below := false
	var amor = level.boats.amor
	for tick in 365:
		match tick:
			1: press(view * Vector2(.63, .72), true)
			3: drag(view * Vector2(.70, .72))
			32: lift()
		# Keep exactly the same 31-tick gesture while varying when the
		# player chooses to jump. No further input after the release.
		if tick == flick_tick - 14: press(view * Vector2(.64, .72), true)
		if tick == flick_tick - 11: drag(view * Vector2(.611, .72))
		if tick == flick_tick: drag(view * Vector2(.608, .61))
		if tick == flick_tick + 17: lift()
		await step()
		if standing_on(amor) and not amor.on_roof(player.position): boarded_below = true
		if level.delivery_leg == 3 and roof_at == 0.0:
			if not check(standing_on(amor) and amor.on_roof(player.position),
					"The flowers must be collected on a physical roof landing"): return false
			roof_at = level.delivery_elapsed
		if standing_on(level.world.get_node("Mercado")) or level.retrying: break
	if not reach_roof:
		return check(boarded_below and roof_at == 0.0 and level.delivery_leg == 2 and not level.finished,
				"A very early flick can board Amor below the flowers without filling the order")
	if not check(standing_on(level.world.get_node("Mercado")) and not level.finished and level.misses == 0 and roof_at > 0.0 and not level.used_jade_shortcut,
			"The one-thumb roof flick at tick %d must carry the flowers into the market without reversing" % flick_tick): return false
	print("[RoofFlow] Flick %d/60 s, roof %.3f s, market %.3f s." % [flick_tick, roof_at, level.delivery_elapsed])
	return true


func check_finish_framing() -> bool:
	# The finish time stands on touchdown. A deeper air jump still needs
	# to show who received the flowers in the camera's settled position.
	var view = level.rear_layer.get_child(0)
	var counter: Rect2 = level.delivery_counters[1]
	level.finished = true
	player.active = false
	level.delivery_leg = 4
	level.reunion.greet()
	level.hud.show_card(true)
	await process_frame
	var visible_scene := Rect2(Vector2.ZERO, Vector2(view.surface.size))
	var result_panel: Control = level.hud.overlay.get_child(0).get_child(0)
	var dancer: Node3D
	for person in view._neighbors:
		if person.role == person.Role.DANCER and person.get_parent() == level.quays.back():
			dancer = view._neighbors[person]
	if not check(dancer != null, "The dahlia receiver should be on the arrival quay"): return false
	for x in [counter.position.x + 1, level.reunion.position.x, counter.end.x - 1]:
		for lane_offset in [counter.position.y + 1, 0.0, counter.end.y - 1]:
			player.position = Vector2(x, level.quays.back().position.y)
			level.depth.lateral = lane_offset
			for tick in 35: await step()
			for actor in [view.hero, view._family[0], dancer, view._delivery_art.baskets[1]]:
				var screen_point: Vector2 = view.camera3.unproject_position(actor.global_position)
				if not check(actor.visible and visible_scene.has_point(screen_point)
						and not result_panel.get_global_rect().has_point(screen_point),
						"The handoff must stay in shot from the corners of the finish area"): return false
	print("[RoofFlow] Family, dancer, basket and Xochi visible at nine finish positions.")
	return true
