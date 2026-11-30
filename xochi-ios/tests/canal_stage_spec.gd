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
		await ROUTES.reach_final_berth(self, stage_index)
		await try_old_double(stage_index)
		await ROUTES.finish_from_berth(self, stage_index, stage_index == 1)
		if not check(hyper_jumps == 0 and level.misses == 2, "Beat both gates without hyper or unintended misses"): return
		print("[Campaign] ", level.stage_title, " complete using two touch pads.")
		level.music.stop()
		level.effect.stop()
		level.queue_free()
		for i in 12:
			OS.delay_msec(12)
			await step()
	print("[Campaign] PASS. One-jump limits, wrong-way ferry, missed kite, successful transfer, actual rebound, music and checkpoints.")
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

func try_old_double(stage_index: int) -> void:
	var ferry := stage_index == 1
	if ferry:
		await ROUTES.board_amor(self)
		await ROUTES.await_ferry_pass(self, false)
	else:
		await walk_to(2618)
	var takeoff := player.position
	var previous_music := level.music.get_stream_playback() as AudioStreamPlayback
	var playhead: float = level.music.get_playback_position()
	var before := jumps
	var apex := takeoff.y
	var clearance := INF
	var receiver = level.boats.jacaranda if ferry else level.quays[4]
	run_direction(1)
	jump()
	for frame in 210:
		await step()
		if frame == (40 if ferry else 35): jump()
		apex = minf(apex, player.position.y)
		if ferry and player.position.y <= receiver.position.y:
			clearance = minf(clearance, receiver.position.x - receiver.width*.5 - player.position.x - 14)
		if level.retrying: break
		steer(receiver.position.x + 12)
	run_direction(0)
	if not check(level.retrying and level._miss_kind == &"water" and jumps == before + 2,
			"The previous double-jump pattern must actually miss in open water"): return
	if ferry:
		if not check(clearance > 30, "A westbound launch must leave daylight before the second bow"): return
		print("[Corrientes] Same two jump presses on the wrong pass from ", takeoff.round(),
				" fell at least ", snappedf(clearance,.1), "px short of the moving hull.")
	else:
		if not check(apex > receiver.position.y + 20, "An ordinary double bypassing the kite cannot gain the high gallery"): return
		print("[Faroles] Direct ordinary double peaked at y=", snappedf(apex,.1),
				", below the lantern gallery at y=", receiver.position.y, ".")
	for i in 40:
		# Let the dummy audio mixer run at least two blocks during the retry.
		OS.delay_msec(6)
		await step()
		if not level.retrying: break
	if not check(level.checkpoint == (2 if ferry else 3) and level.misses == 2
			and level.music.get_stream_playback() == previous_music and level.music.get_playback_position() > playhead,
			"Return to the compound crossing's berth while the same song plays on"): return
