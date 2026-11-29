extends "res://tests/jade_route_spec.gd"
## Replays the gamer's steer, upstroke and release as one continuous pass.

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
		if level.finished or level.retrying: break
	if not reach_roof:
		return check(boarded_below and roof_at == 0.0 and level.delivery_leg == 2 and not level.finished,
				"A very early flick can board Amor below the flowers without filling the order")
	if not check(level.finished and level.misses == 0 and roof_at > 0.0 and not level.used_jade_shortcut,
			"The one-thumb roof flick at tick %d must deliver without reversing" % flick_tick): return false
	print("[RoofFlow] Flick %d/60 s, roof %.3f s, fiesta %.3f s." % [flick_tick, roof_at, level.delivery_elapsed])
	return true
