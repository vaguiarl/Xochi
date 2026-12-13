extends "res://tests/jade_route_spec.gd"
## Play Trenza with one thumb. No steering, collision changes, teleports or
## reading the boats to time the main run. Each press lasts four real ticks.

var recording: AudioStreamPlayback
var landings: Array[String] = []

func step() -> void:
	await super()
	if not is_instance_valid(level) or not is_instance_valid(player): return
	var floor: Node = level.depth.standing_surface()
	if floor and (landings.is_empty() or landings.back() != floor.name):
		landings.append(str(floor.name))

func start_run(delay: int) -> void:
	change_scene_to_file("res://trenza_canal.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	landings.clear()
	for i in delay: await step()
	recording = level.music.get_stream_playback()
	tap("AutoRun", 0)

func play_beats(first: int, interval: int) -> bool:
	# Two beats per boat. The bridge gets one more beat for the turn.
	var tick := first
	var count := 0
	var release_tick := -1
	for frame in 610:
		if frame == tick and count < 7:
			press(ANCHOR, true)
			release_tick = frame + 4
			count += 1
			tick += interval + (28 if count == 4 else 0)
		if frame == release_tick: lift()
		await step()
		if level.finished or level.retrying: break
	lift()
	print("[Boarding] ", count, " taps, ", landings, " in ", snappedf(level.delivery_elapsed, .01), " s")
	return check(level.finished and level.delivery_leg == 4 and not level.delivery_timed_out
		and level.misses == 0 and level.camera_leg == 2 and player.hyper_charges == 2
		and level.music.get_stream_playback() == recording and level.delivery_elapsed < 9.0
		and landings == ["Launch", "Fiesta", "Mooring", "Sol", "Amor", "Mooring2", "Luna", "Cielo", "Arrival"],
		"Seven thumb taps should carry both bouquets over the actual decks on one song")

func tap_at(x: float, air := false) -> bool:
	for i in 160:
		if player.position.x >= x or level.retrying: break
		await step()
	if not check(not level.retrying and player.position.x >= x, "Reach jump at %d" % x): return false
	press(ANCHOR, true)
	await step()
	if not check(player.velocity.y < 0 and down and (not player._air_jump_available) == air,
			"Take off on touch-down at %d with the expected air jump" % x): return false
	for i in 3: await step()
	lift()
	return true

func splash_and_recover() -> bool:
	await start_run(115)
	# A deliberate jump at the launch edge must also reach the first boat.
	for x in [325, 612, 1030]:
		if not await tap_at(x): return false
	for i in 150:
		await step()
		if level.retrying: break
	print("[Boarding] Off El Sol: ", level._miss_kind, " at ", player.position.round(), " from ", landings)
	if not check(level.retrying and level._miss_kind == &"water" and level.checkpoint == 1
			and level.delivery_leg == 2 and "Sol" in landings, "Running off El Sol still misses"): return false
	var before: float = level.music.get_playback_position()
	var elapsed: float = level.delivery_elapsed
	for i in 32:
		if DisplayServer.get_name() == "headless": OS.delay_msec(6)
		await step()
	if not check(player.waiting_for_tap and standing_on(level.quays[1]) and player.autorun_enabled
			and is_zero_approx(player.velocity.x) and level.delivery_elapsed > elapsed
			and level.music.get_stream_playback() == recording and level.music.get_playback_position() > before,
			"A splash waits on the florist quay with Auto armed and the same song advancing"): return false
	press(ANCHOR, true)
	for i in 4: await step()
	lift()
	if not check(player.velocity.x > 0 and player.is_on_floor() and not player.waiting_for_tap,
			"A tap anywhere restarts the stride without jumping in place"): return false
	for x in [1020, 1535, 1695, 2020, 2640, 3060, 3490]:
		if not await tap_at(x, x == 1695): return false
	for i in 85:
		await step()
		if level.finished: break
	return check(level.finished and level.delivery_leg == 4 and level.misses == 1
			and player.hyper_charges == 2 and level.music.get_stream_playback() == recording,
			"Double jump to Amor and deliver on the original recording after one splash")

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	for timing in [[20, 82, 56], [75, 78, 55], [180, 82, 59]]:
		await start_run(timing[0])
		if not await play_beats(timing[1], timing[2]): return
	if not await splash_and_recover(): return
	print("[Boarding] PASS ", root.size, " three cadences, both views, early takeoff, splash, same-thumb restart and double jump")
	recording = null
	level.queue_free()
	for i in 14:
		OS.delay_msec(15)
		await step()
	quit()
