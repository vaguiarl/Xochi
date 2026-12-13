extends "res://tests/jade_route_spec.gd"
## One tap, the roof, three marigolds in the chorus and the final leap.
## Leave out each water jump in turn, keeping the same side view and vocal.

const TAKEOFFS := [1140, PALMA_JUMP, LUCERO_JUMP, NUBE_JUMP, 8004]

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	change_scene_to_file("res://jade_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	for i in 8: await step()
	tap("CanalView", 1)
	if not check(not level.depth.active and not player.canal_controls and level.delivery_elapsed == 0,
			"Switch to flat controls before starting the florist clock"): return
	await wait_at_florist()
	var vocal: AudioStreamPlayback = level.music.get_stream_playback()
	if not await play_crossing(): return
	if not await replay_from_fiesta(vocal): return
	if not await play_crossing(-1, true): return
	if not await replay_from_fiesta(vocal): return
	for skipped in range(1, TAKEOFFS.size()):
		if skipped > 1:
			press(ANCHOR, true)
			lift()
		if not await play_crossing(skipped): return
		if not await check_retry(vocal, skipped): return
	if not await play_helmet_line(vocal): return
	print("[SideDelivery] PASS ", root.size, " five-flick delivery, optional flowers, four retries, two-helmet line")
	vocal = null
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()

func play_crossing(skipped := -1, late := false) -> bool:
	var departures := [level.boats.sol, level.boats.palma, level.boats.lucero, level.boats.nube, level.boats.azucena]
	var arrivals := [level.boats.amor, level.quays[3], level.boats.cielo, level.quays[4], level.quays.back()]
	var launches := TAKEOFFS.duplicate()
	# Rescue a step off La Palma's bow from below the first marigold.
	if late: launches[1] = 3550
	var launch := 0
	var landed: Array[Node] = []
	for tick in 1700:
		if launch < launches.size() and player.position.x >= launches[launch]:
			if late and launch == 1:
				if not check(not player.is_on_floor(), "Catch the fall after leaving La Palma"): return false
			elif not check(standing_on(departures[launch]), "Read the jump from %s" % departures[launch].name): return false
			if launch != skipped: flick()
			launch += 1
		await step()
		var deck: Node = level.depth.standing_surface()
		if deck and not landed.has(deck): landed.append(deck)
		if level.finished or level.retrying: break
	if not check(landed.has(level.boats.lirio) and landed.has(level.boats.sol) and level.delivery_leg >= 3,
			"Automatic opening hops must lead to the dahlias on Amor"): return false
	for i in (skipped if skipped >= 0 else launches.size()):
		if not check(landed.has(arrivals[i]), "Reach %s with one vertical flick" % arrivals[i].name): return false
	if skipped >= 0:
		return check(launch == skipped + 1 and level.retrying and level._miss_kind == &"water"
				and not landed.has(arrivals[skipped]) and level.delivery_leg == 3,
				"Running off %s should land in the water" % departures[skipped].name)
	print("[SideDelivery] Five flicks, ", level.bloom_count, " flowers in ", snappedf(level.delivery_elapsed, .01), " s")
	return check(launch == launches.size() and level.finished and level.misses == 0 and level.delivery_leg == 4
			and level.bloom_count == (2 if late else 3) and level.gathered == [not late, true, true],
			"Each high crossing earns one marigold and a late rescue still delivers the dahlias")

func check_retry(vocal: AudioStreamPlayback, misses: int) -> bool:
	var before: float = level.music.get_playback_position()
	var frames := 0
	while level.retrying and frames < 36:
		OS.delay_msec(7)
		await step()
		frames += 1
	print("[SideDelivery] Skipped crossing ", misses, ", water retry in ", frames, " ticks")
	return check(not level.retrying and not level.depth.active and not level.auto_run_started
			and absf(frames / 60.0 - level.RETRY_SECONDS) < .035
			and level.music.get_stream_playback() == vocal and level.music.get_playback_position() > before
			and level.misses == misses and level.delivery_leg == 2 and level.bloom_count == 0
			and player.position.distance_to(level.respawns[0]) < 10,
			"The miss should return to the florist in side view on the same advancing vocal")

func play_helmet_line(vocal: AudioStreamPlayback) -> bool:
	# Double-jump onto each fast crow, spend the first rebound on Amor,
	# then flick late off Lucero’s high canopy to skim the second flower.
	var takeoffs := [280, 385, 1015, PALMA_JUMP, 3900, 4130, 5185, NUBE_JUMP, 8004]
	var next := 0
	press(ANCHOR, true)
	lift()
	for tick in 1600:
		if next < takeoffs.size() and player.position.x >= takeoffs[next]:
			flick()
			next += 1
		await step()
		if level.finished or level.retrying: break
	print("[SideDelivery] Two helmets and ", level.bloom_count, " flowers in ", snappedf(level.delivery_elapsed, .01), " s")
	return check(level.finished and level.delivery_leg == 4 and level.bloom_count == 3
			and level.crows[0].defeated and level.crows[1].defeated and next == takeoffs.size()
			and level.music.get_stream_playback() == vocal and not level.depth.active,
			"The side-view helmet route can still collect all three flowers on the same song")
