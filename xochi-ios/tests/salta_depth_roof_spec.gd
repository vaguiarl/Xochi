extends "res://tests/salta_perspective_spec.gd"
## Use the rear stick to land on a canopy, then step sideways onto its wider hull.

func run() -> void:
	root.size = Vector2i(1280, 720)
	change_scene_to_file("res://salta.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in 12: await step()
	switch_view(true)
	var sol: Node2D = level.boats.sol
	var center: float = level.depth.lane_at(sol)
	await walk(347, center)
	await land(sol, 16, true)
	await step()
	if not check(sol.on_roof(player.position) and level.roof_flowers.has("sol"),
			"The launch double jump must land on El Sol's canopy and earn its flower"): return

	var deck_edge: float = center + level.depth.half_width(sol) - 2.0
	var in_air := false
	for i in 130:
		# Feather the stick so both feet stay within the narrow exposed deck strip.
		var across: float = deck_edge - level.depth.lateral - level.depth.lateral_velocity * .09
		var along := sol.position.x + 16 - player.position.x - player.velocity.x * .10
		stick(clampf(across/20.0, -1, 1), clampf(along/20.0, -1, 1))
		await step()
		in_air = in_air or not player.is_on_floor()
		if in_air and standing_on(sol) and not sol.on_roof(player.position): break
	stick(0,0)
	if not check(in_air and standing_on(sol) and absf(player.position.y-sol.position.y) < 4
			and jumps == 2 and hyper_jumps == 0 and level.misses == 0,
			"Stepping off the narrower roof must drop Xochi onto the same moving deck"): return
	if not check(is_equal_approx(level.depth.ground_y_at(player.position.x, level.depth.lateral, player.position.y), sol.position.y),
			"Xochi's contact shadow must move to the lower deck"): return
	mark("canopy edge to moving deck")
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
