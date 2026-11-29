extends "res://tests/salta_route_spec.gd"

const ROUTES := preload("res://tests/canal_campaign_lines.gd")

func run() -> void:
	root.size = Vector2i(1280,720)
	for stage_index in [1,2]:
		level = (load("res://corrientes.tscn") if stage_index == 1 else load("res://faroles.tscn")).instantiate()
		root.add_child(level)
		player = level.player
		player.jumped.connect(func(hyper: bool):
			if hyper: hyper_jumps += 1
			else: jumps += 1)
		for i in 8: await step()
		await ROUTES.reach_first_mooring(self, stage_index)
		await try_with_one_jump(stage_index)
		await ROUTES.cross_from_mooring(self, stage_index)
		if not check(hyper_jumps == 0 and level.misses == 1, "Beat the measured gate without hyper or unintended misses"): return
		print("[Campaign] ", level.stage_title, " complete using two touch pads.")
		level.music.stop()
		level.effect.stop()
		level.queue_free()
		for i in 12:
			OS.delay_msec(12)
			await step()
	print("[Campaign] PASS. Both gates reject a single jump and both stages finish with ordinary doubles.")
	quit()

func try_with_one_jump(stage_index: int) -> void:
	var long_gap := stage_index == 1
	var edge := 1550.0 if long_gap else 1185.0
	await walk_to(edge - 135)
	run_direction(1)
	# Run off the lip first on the long channel, spending the coyote grace to
	# make the strongest possible late first jump at full running speed.
	var off_ground := 0
	for i in 90:
		await step()
		if not player.is_on_floor(): off_ground += 1
		if (long_gap and off_ground == 9) or (not long_gap and player.position.x >= edge - 5): break
	var from := player.position
	var before := jumps
	jump()
	var highest := from.y
	var furthest_high := from.x
	var receiver = level.boats.bugambilia if long_gap else level.quays[2]
	var previous_music: AudioStreamPlayback = level.music.get_stream_playback()
	for i in 200:
		await step()
		highest = minf(highest, player.position.y)
		if player.position.y <= receiver.position.y: furthest_high = maxf(furthest_high, player.position.x)
		if level.retrying: break
	run_direction(0)
	if not check(level.retrying and jumps == before + 1, "A single ordinary jump must fall short"): return
	if long_gap:
		if not check(furthest_high + 14 < 2091, "One sprint jump cannot reach even the closest moving bow"): return
	else:
		if not check(highest > receiver.position.y + 35, "The mirador must sit well above a single jump apex"): return
	for i in 50:
		await step()
		if not level.retrying: break
	if not check(level.checkpoint == 1 and level.music.get_stream_playback() == previous_music, "Return to the same mooring and running song"): return
	print("[Campaign] Single jump from ", from.round(), ": apex y=", snappedf(highest,.1), ", last x at landing height=", snappedf(furthest_high,.1), ".")
