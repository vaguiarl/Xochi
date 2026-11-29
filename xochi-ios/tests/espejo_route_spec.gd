extends "res://tests/salta_route_spec.gd"

const Route := preload("res://tests/espejo_touch_path.gd")
const Campaign := preload("res://scripts/salta_campaign.gd")


func run() -> void:
	root.size = Vector2i(1560,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	Campaign.save_path = "user://espejo-proof-%d.json" % OS.get_process_id()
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
	if not await Route.new().cross(self): return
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
	if not await Route.new().return_flower(self,level.boats.luna,0,false): return
	run_direction(1)
	for i in 225:
		await step()
		if level.retrying: run_direction(0)
		if level.misses == 2 and not level.retrying and player.is_on_floor(): break
	if not check(level.misses == 2 and level.duel.knots == 1 and standing_on(level.quays[1]),"Recovering at the checkpoint keeps the first returned flower"): return
	print("[Espejo] PASS: three flowers, both shadow patterns, real touch double jumps, Fiesta unlocked, progress and song preserved on retry.")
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
