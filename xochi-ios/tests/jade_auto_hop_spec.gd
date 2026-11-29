extends "res://tests/jade_route_spec.gd"
## Take the moving deck line only by steering. Flicks stay available at the lip and in the air.
var hops := 0
var flicks := 0
var hop_origins: Array[Vector2] = []

func _initialize() -> void:
	open_test_profile("Xochi-QA-deck-hop-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()], true)
	run.call_deferred()

func takeoff(_hyper: bool) -> void:
	if is_equal_approx(player.velocity.y, player.DECK_HOP_SPEED):
		hops += 1
		hop_origins.append(player.position)
	else:
		flicks += 1

func new_run() -> void:
	lift()
	level.replay()
	for i in 4: await step()
	press(ANCHOR, true)
	lift()
	hops = 0
	flicks = 0
	hop_origins.clear()

func reach_lip(at_x: float, z: float) -> bool:
	for i in 90:
		lane(z)
		if player.position.x >= at_x: return true
		await step()
	return check(false, "Reach the chosen point on the launch quay")

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	change_scene_to_file("res://jade_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	if not check(level.boats.lirio.display_name == "La Fiesta" and level.boats.sol.display_name == "El Sol",
			"The two passing boats should carry the names on their painted arches"): return
	player.jumped.connect(takeoff)
	var sequence: Array[String] = []
	var landed_on_sol := false
	await new_run()
	await step()
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	press(ANCHOR, true)
	drag(ANCHOR + Vector2.RIGHT * 67.0)
	for i in 30: await step()
	lift()
	for i in 200:
		await step()
		var surface: Node = level.depth.standing_surface()
		if surface != null and surface in level.boats.values():
			var id: String = surface.boat_id
			if sequence.is_empty() or sequence.back() != id: sequence.append(id)
			if not check(not surface.on_roof(player.position), "Steering alone boards the deck, below the canopy"): return
			if id == "sol":
				landed_on_sol = true
				break
		if level.retrying: break
	if not check(landed_on_sol and sequence == ["lirio", "sol"] and hops == 2 and flicks == 0
			and player.hyper_charges == 2 and level.delivery_leg == 2 and not level.crows[0].defeated,
			"Two aligned transfers reach the real moving decks with steering alone; got %s, %d hops" % [sequence, hops]): return
	print("[DeckHop] Steering alone boarded La Fiesta + El Sol, takeoffs ", hop_origins, ", t=", level.delivery_elapsed)

	await new_run()
	if not await reach_lip(330, 95): return
	for i in 30:
		await step()
		if hops == 1: break
	if not check(hops == 1 and not player.is_on_floor() and player._air_jump_available,
			"The first short transfer keeps the midair kick"): return
	flick()
	await step()
	if not check(flicks == 1 and not player._air_jump_available and player.velocity.y < -390
			and player.hyper_charges == 2, "A real upward flick extends the automatic arc"): return

	await new_run()
	if not await reach_lip(369, 95): return
	flick()
	await step()
	if not check(hops == 0 and flicks == 1 and player.velocity.y < -420 and player._air_jump_available,
			"A manual jump at the same lip takes priority"): return

	await new_run()
	if not await reach_lip(343, 95): return
	lift()
	press(ANCHOR, true)
	drag(ANCHOR + Vector2.DOWN * 82)
	for i in 32: await step()
	if not check(hops == 0 and flicks == 0 and player.velocity.x < 0 and level.misses == 0,
			"A downward pull at the edge brakes and reverses without an assisted hop"): return

	await new_run()
	if not await reach_lip(330, -85): return
	var splashed := false
	for i in 160:
		lane(-85)
		await step()
		if level.retrying:
			splashed = true
			break
	lift()
	if not check(splashed and hops == 0 and flicks == 0 and not level.crows[0].defeated,
			"Open water on the crow line gives no launch or airborne rescue"): return
	for i in 21: await step()
	if not check(not level.auto_run_started and level.music.playing and level.music.get_stream_playback() == song,
			"The miss returns to the florist with the same song"): return

	# Shift La Fiesta out of range while keeping its real movement in the right lane.
	await new_run()
	var boat = level.boats.lirio
	boat.start.x += 350.0
	boat.end.x += 350.0
	splashed = false
	for i in 150:
		lane(95)
		await step()
		if level.retrying:
			splashed = true
			break
	lift()
	if not check(splashed and hops == 0, "A distant hull in the chosen lane is still open water"): return
	print("[DeckHop] PASS: two near transfers; manual priority, air jump, brake, far and off-lane misses; continuous retry.")
	song = null
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
