extends "res://tests/salta_perspective_spec.gd"
## Two touches drive the entire delivery. The same held thumb crosses both
## camera seams; the wide run also drops a jump in each of the last two legs.
var playback: AudioStreamPlayback
var wide := false

func aim(forward_x: float, lane: float) -> void:
	if level.depth.active:
		super(forward_x, lane)
	else:
		var distance := forward_x - player.position.x - player.velocity.x * .1
		stick(signf(distance) if absf(distance) > 7.0 else 0.0, 0)

func florist_turn() -> void:
	var fiesta = level.boats.fiesta
	var quay = level.quays[1]
	await walk(322, level.depth.lane_at(fiesta))
	await land(fiesta, -50)
	await step()
	if not check(level.delivery_leg == 1 and level.depth.active, "Take the marigolds in rear view"): return
	await walk(fiesta.position.x + 33, -46)
	await land(quay, 38)
	await walk(850, 14)
	stick(0, 1)
	for i in 24:
		await step()
		if level.camera_leg == 1: break
	if not check(level.camera_leg == 1 and level.checkpoint == 1 and level.delivery_leg == 2
			and standing_on(quay) and not level.depth.active and level.hud.stick_finger == 0,
			"The florist accepts the basket and turns the view with the left thumb held"): return
	await follow_through("florist")

func follow_through(seam: String) -> void:
	var begin := player.position.x
	var elapsed: float = level.delivery_elapsed
	for i in 12: await step()
	if not check(player.position.x > begin + 45 and level.delivery_elapsed > elapsed
			and level.music.playing and level.music.get_stream_playback() == playback,
			"Keep running on the held thumb and song through the " + seam + " turn"): return
	mark(seam + " camera turn")
	stick(0, 0)

func approach_big_gap() -> void:
	await walk_side(1050)
	await land(level.boats.lirio, 24)
	await land(level.boats.sol, 21)
	# Stop on the painted roof to test the short, braked miss first.
	# The separate Auto route crosses the same water with a single tap.
	await walk_side(level.boats.sol.position.x + 33)

func walk_side(x: float) -> void:
	for i in 185:
		aim(x, 0)
		await step()
		if absf(x - player.position.x) < 15 and absf(player.velocity.x) < 45:
			stick(0, 0)
			return
	check(false, "Could not settle on the side-scroll takeoff")

func water_retry(next_quay: Node2D, rear: bool, leg: int) -> void:
	if not check(level.retrying and level._miss_kind == &"water", "Miss the landing in water"): return
	var head: float = level.music.get_playback_position()
	var age: float = level.delivery_elapsed
	# The retry countdown runs in physics. A slow render can span several physics ticks.
	var remaining: float = level._retry_left
	var start_tick := Engine.get_physics_frames()
	stick(0, 0)
	while level.retrying and Engine.get_physics_frames() - start_tick < 35:
		if DisplayServer.get_name() == "headless": OS.delay_msec(8)
		await physics_frame
	var ticks := Engine.get_physics_frames() - start_tick
	var seconds := float(ticks) / Engine.physics_ticks_per_second
	if not check(not level.retrying and remaining <= level.RETRY_SECONDS
			and absf(seconds - remaining) < .035,
			"Water recovery took %d physics ticks with %.3f seconds left" % [ticks, remaining]): return
	for i in 10:
		await step()
		if standing_on(next_quay): break
	if not check(standing_on(next_quay) and level.depth.active == rear and level.delivery_leg == leg,
			"Water recovery expected %s, rear=%s, leg=%d. Feet=%s, rear=%s, leg=%d" % [
			next_quay.name, rear, leg, player.position, level.depth.active, level.delivery_leg]): return
	if not check(level.music.playing and playback == level.music.get_stream_playback()
			and level.music.get_playback_position() > head and level.delivery_elapsed > age,
			"Water recovery must keep playing the same song and advance the delivery clock"): return
	mark("retry in %d physics ticks" % ticks)

func bridge_turn() -> void:
	var bridge = level.quays[2]
	await land(bridge, 16)
	stick(1, 0)
	for i in 30:
		await step()
		if level.camera_leg == 2: break
	if not check(level.checkpoint == 2 and level.camera_leg == 2 and level.depth.active
			and standing_on(bridge) and level.hud.stick_finger == 0, "Turn downstream on the bridge with the dahlias"): return
	await follow_through("bridge")

func configure_run() -> void:
	wide = "--wide" in OS.get_cmdline_user_args()
	movie = "--film" in OS.get_cmdline_user_args()
	root.size = Vector2i(1560, 720) if wide else Vector2i(1280, 720)


func drive_delivery() -> void:
	configure_run()
	var loading_at := Time.get_ticks_usec()
	change_scene_to_file("res://trenza_canal.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	# The mixer runs while the canal finishes building, even with fixed physics ticks.
	var loaded_in := (Time.get_ticks_usec() - loading_at) / 1000000.0
	var head: float = level.music.get_playback_position()
	print("[Trenza] Fiesta at %.3f s after %.3f s loading" % [head, loaded_in])
	if not check(is_equal_approx(level.song_start, 100.72) and level.music.stream.loop
			and head >= level.song_start - .01 and head <= level.song_start + loaded_in + .1,
			"Enter the Fiesta call on the quay and allow the song to loop"): return
	var previous_best: int = level.delivery_best_ms
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in (66 if movie else 30): await step()
	playback = level.music.get_stream_playback()
	if not check("154a250c" in level.music.stream.tags.get("description", "") and level.music.playing
			and level.music.get_playback_position() >= level.song_start and level.delivery_index == 3
			and level.depth.active and not level.delivery_started, "Launch the hybrid delivery with the sung Fiesta"): return
	await florist_turn()
	if not wide and not movie:
		# Replay from the side view and return through the normal starting line.
		tap("Menu", 2)
		for i in 5: await step()
		if not check(level.menu_open, "Open the menu beside the florist"): return
		tap("Replay", 2)
		for i in 8: await step()
		if not check(level.camera_leg == 0 and level.depth.active and level.checkpoint == 0
				and not level.delivery_started and level.delivery_leg == 0
				and level.music.get_stream_playback() == playback, "Replay restarts in canal view on the same playing recording"): return
		jumps = 0
		await florist_turn()
	var amor = level.boats.amor
	await approach_big_gap()
	if wide:
		await next_cue(level.calabrijas[0], &"swoop")
		var takeoff_x := player.position.x
		var sol = level.boats.sol
		var short_x: float = sol.position.x + sol.width * .5 + 50.0
		stick(1, 0)
		jump()
		for i in 125:
			aim(short_x, 0)
			await step()
			if level.retrying: break
		print("[Trenza] Braked jump splashed at x", roundi(player.position.x), " from x", roundi(takeoff_x),
				"; Amor's stern was at ", roundi(amor.position.x - amor.width * .5))
		await water_retry(level.quays[1], false, 2)
		await approach_big_gap()
	# Follow the skull as it drifts back from its sweeping pass.
	await next_cue(level.calabrijas[0], &"recover")
	await land(amor, 18, true)
	await step()
	if not check(level.delivery_leg == 3 and amor.on_roof(player.position), "The optional double jump can still collect the dahlias on Amor’s roof"): return
	await bridge_turn()
	if wide:
		stick(1, 0)
		for i in 175:
			await step()
			if level.retrying: break
		await water_retry(level.quays[2], true, 3)
	if not movie:
		# Walking back from the second checkpoint within the bridge is reversible.
		await walk(2531, level.depth.lane_at(level.quays[2]))
		if not check(level.camera_leg == 2 and level.depth.active, "Backing over a camera trigger must not turn again"): return
	var luna = level.boats.luna
	var cielo = level.boats.cielo
	await walk(2700, -56)
	await land(luna, -42)
	await walk(luna.position.x + 44, -77)
	await land(cielo, 0, true)
	await walk(cielo.position.x + 46, 68)
	await land(level.quays.back(), 30)
	for i in 100:
		aim(3750, 39)
		await step()
		if level.finished: break
	var clear_ms := roundi(level.delivery_elapsed * 1000.0)
	var best_ms := mini(previous_best, clear_ms) if previous_best > 0 else clear_ms
	if not check(level.finished and not level.delivery_timed_out and level.delivery_leg == 4 and hyper_jumps == 0
			and level.misses == (2 if wide else 0) and level.delivery_best_ms == best_ms
			and level.music.get_stream_playback() == playback, "Deliver the dahlias to the mariachi on the original clock and song"): return
	mark("mariachi handoff")
	print("[Trenza] PASS ", root.size, ", ", roundi(level.delivery_elapsed * 1000.0), " ms; ", jumps, " jumps, ", level.misses, " misses.")
	for i in (68 if movie else 12): await step()
	if not movie:
		tap("NextStage", 2)
		await scene_changed
		level = current_scene
		player = level.player
		if not check(level.scene_file_path == "res://market_canal.tscn" and level.depth.active
				and level.delivery_leg == 0 and level.music.playing, "Continue to Mercado flotante from the results card"): return
		print("[Trenza] Results button opened Mercado flotante.")

func run() -> void:
	await drive_delivery()
	if not is_instance_valid(level): return
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
