extends "res://tests/salta_route_spec.gd"
## One ordinary jump from La Fiesta. The only changed input is the wait on deck.

func run() -> void:
	root.size = Vector2i(1280, 720)
	var early := await launch_after(0)
	if early.is_empty(): return
	var push := await launch_after(36)
	if push.is_empty(): return
	if not check(early.surface == "Sol" and push.surface == "Mooring",
			"The pole should let one jump bypass El Sol and reach the middle mooring"): return
	if not check(early.local_start.distance_to(push.local_start) < 12.0 and absf(early.start_vx - push.start_vx) < 20.0,
			"Compare launches from the same spot on deck at the same running speed"): return
	if not check(push.distance > early.distance + 120 and push.crest_vx > early.crest_vx + 120,
			"The timed launch must gain airborne speed and distance beyond the boat's own travel"): return
	print("[SaltaPole] PASS: one ordinary jump, immediate → El Sol; on the pole push → middle mooring.")
	await dispose_level()
	quit()

func launch_after(wait_frames: int) -> Dictionary:
	if is_instance_valid(level):
		await dispose_level()
	level = load("res://salta.tscn").instantiate()
	root.add_child(level)
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in 8: await step()
	var fiesta: Node2D = level.boats.fiesta
	var mooring := level.find_child("Mooring", true, false) as Node2D
	await walk_to(320)
	# Leave after the crow has crossed the middle of its advertised swoop.
	var crow = level.crows[0]
	await next_cue(crow, &"dive")
	while crow.state_time < crow.DIVE_SECONDS * .52:
		await step()
	await leap(fiesta, -28)
	run_direction(0)
	for i in wait_frames: await step()
	var origin := player.position
	var local_start := fiesta.to_local(origin)
	var initial_vx := player.velocity.x
	var before := jumps
	var crest_vx := 0.0
	run_direction(1)
	jump()
	for frame in 120:
		await step()
		if frame == 34:
			crest_vx = player.get_real_velocity().x
		if frame < 5 or not player.is_on_floor(): continue
		var surface := "other"
		if standing_on(mooring): surface = "Mooring"
		elif standing_on(level.boats.sol): surface = "Sol"
		var landing := player.position
		var distance := landing.x - origin.x
		run_direction(0)
		await step()
		if surface == "Mooring" and not check(level.checkpoint == 1, "A pole shortcut should earn the mooring checkpoint"): return {}
		if not check(jumps == before + 1 and hyper_jumps == 0 and level.misses == 0,
				"Compare exactly one ordinary jump with no retries"): return {}
		print("[SaltaPole] wait ", wait_frames, " ticks, launch ", origin.round(), " local ", local_start.round(),
				", first landing ", surface, " ", landing.round(), ", travel ", roundi(distance),
				" px, midair ", roundi(crest_vx), " px/s")
		return {"surface": surface, "local_start": local_start, "start_vx": initial_vx,
				"distance": distance, "crest_vx": crest_vx}
	check(false, "No landing after the launch")
	return {}

func dispose_level() -> void:
	level.queue_free()
	for i in 12:
		OS.delay_msec(16)
		await step()
