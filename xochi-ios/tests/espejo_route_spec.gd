extends "res://tests/salta_route_spec.gd"

const Route := preload("res://tests/espejo_touch_path.gd")
const Campaign := preload("res://scripts/salta_campaign.gd")


func run() -> void:
	root.size = Vector2i(1560,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	Campaign.save_path = "user://espejo-proof-%d.json" % OS.get_process_id()
	use_test_buttons()
	level = load("res://espejo.tscn").instantiate()
	root.add_child(level)
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in 8: await step()
	var record := level.music.stream as AudioStreamOggVorbis
	if not check("578502e7-a615-4a5f-a8ec-7e83affea81f" in record.tags.get("description","") and level.music.get_playback_position() >= 38.0, "Guerrera opens at its shadow verse"): return
	if not check(not level._can_finish(),"A fresh boss cannot award Fiesta"): return
	var route := Route.new()
	if not await route.cross(self): return
	var first_endpoint: Vector2 = level.duel.flower_position()
	if not check(level.campaign.highest_unlocked == 4 and hyper_jumps == 0 and level.misses == 0,"Clean double-jump route must unlock Fiesta"): return
	tap("Replay",0)
	for i in 8: await step()
	if not check(level.duel.knots == 0 and not level.duel.gate_shape.disabled,"Replay restores all three flowers"): return
	await walk_to(273)
	await leap(level.boats.lirio,-35)
	await walk_to(level.boats.lirio.position.x+35)
	await leap(level.quays[1],62)
	await walk_to(940)
	var playback: AudioStreamPlayback = level.music.get_stream_playback()
	var before := float(level.music.get_playback_position())
	# Deliberately jump into the oncoming sweep from the lip of the first gap.
	var met := false
	for frame in 1000:
		await step()
		if level.duel.state == &"warning" and level.duel.elapsed >= 0.84:
			met = true
			break
	if not check(met,"Watch the warning wind-up"): return
	run_direction(1)
	var jumped_into_sweep := false
	for i in 130:
		OS.delay_msec(7)
		await step()
		if not jumped_into_sweep and player.position.x > 981:
			jumped_into_sweep = true
			jump()
		if level.retrying:
			run_direction(0)
		if level.misses and not level.retrying and player.is_on_floor(): break
	if not check(level._miss_kind == &"shadow" and level.misses == 1 and level.checkpoint == 1 and standing_on(level.quays[1]),"The marked sweep must catch an unsafe crossing and return Xochi to stone"): return
	if not check(level.music.get_stream_playback() == playback and level.music.get_playback_position() > before+0.10,"The same recording must move forward through the boss retry"): return
	await walk_to(932)
	if not await route.return_flower(self,level.boats.luna,0,false): return
	run_direction(1)
	for i in 225:
		await step()
		if level.retrying: run_direction(0)
		if level.misses == 2 and not level.retrying and player.is_on_floor(): break
	if not check(level.misses == 2 and level.duel.knots == 1 and standing_on(level.quays[1]),"Recovering at the checkpoint keeps the first returned flower"): return
	await walk_to(932)
	await leap(level.boats.luna,0,true)
	await walk_to(level.boats.luna.position.x+35)
	if not await route.return_flower(self,level.quays[2],74,true): return
	await walk_to(1566)
	var stale := await _miss_the_moving_flower()
	if not check(stale,"Holding the original landing point must lose the moving return"): return
	if not await route.finish_from_two(self): return
	if not check(absf(level.duel.flower_position().x - first_endpoint.x) > 112.0, "Retry must reverse the visible petal trail"): return
	if not check(level.misses == 3 and hyper_jumps == 0 and playback == level.music.get_stream_playback(),"Adaptive retry must win with the same song and ordinary airborne controls"): return
	print("[Espejo] PASS: stale aim misses the aerial return, adaptive touch clears both directions, both banked knots and Guerrera survive.")
	playback = null
	level.music.stop()
	level.effect.stop()
	level.queue_free()
	for i in 12:
		OS.delay_msec(16)
		await step()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(Campaign.save_path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.save_path+suffix))
	quit()


func _miss_the_moving_flower() -> bool:
	var arena = level.duel
	if not await Route.new().wait_for_opening(self): return false
	var stale: Vector2 = arena.flower_position()
	var before_misses := int(level.misses)
	var chase_seen := false
	var max_travel := 0.0
	for i in 12: await step()
	run_direction(int(signf(stale.x-player.position.x)))
	jump()
	for frame in 295:
		await step()
		if frame == 28: jump()
		if arena.state == &"chase":
			chase_seen = true
			max_travel = maxf(max_travel, absf(arena.flower_position().x-stale.x))
		if level.retrying:
			run_direction(0)
		elif level.misses == before_misses:
			steer(stale.x)
		elif standing_on(level.quays[2]):
			print("[Espejo] An unchanged landing at x=",snappedf(stale.x,1.0)," missed a flower that travelled ",snappedf(max_travel,1.0)," px.")
			return chase_seen and max_travel >= 112 and arena.knots == 2 and not arena.gate_shape.disabled
		if arena.knots != 2: return false
	return false
