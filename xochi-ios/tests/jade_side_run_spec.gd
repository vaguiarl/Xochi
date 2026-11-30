extends "res://tests/jade_route_spec.gd"
## Play the full side-view delivery with one starting tap and two upward flicks.
## A second run walks off the final boat, keeping the view and song on retry.

func run() -> void:
	root.size = Vector2i(1560,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280,720)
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
	for attempt in 2:
		var jumped_roof := false
		var jumped_arrival := false
		var landed: Array[Node] = []
		for tick in 1700:
			if not jumped_roof and player.position.x >= 1140:
				flick()
				jumped_roof = true
			if attempt == 0 and not jumped_arrival and player.position.x >= 8004:
				flick()
				jumped_arrival = true
			await step()
			var deck: Node = level.depth.standing_surface()
			if deck and not landed.has(deck): landed.append(deck)
			if level.finished or level.retrying: break
		if not check(landed.has(level.boats.lirio) and landed.has(level.boats.sol) and landed.has(level.boats.amor)
				and landed.has(level.boats.azucena) and level.delivery_leg >= 3,
				"Two-dimensional running must reach the flower roof and the last boat"): return
		if attempt == 0:
			if not check(jumped_arrival and level.finished and level.misses == 0 and level.delivery_leg == 4,
					"Two upward flicks must deliver the dahlias in side view"): return
			print("[SideDelivery] Two-flick delivery in ", snappedf(level.delivery_elapsed,.01), " s")
			if not await replay_from_fiesta(vocal): return
		else:
			if not check(level.retrying and level._miss_kind == &"water" and player.position.x > 8000,
					"Running off Azucena must still cost the crossing"): return
			for frame in 36:
				await step()
				if not level.retrying: break
			if not check(not level.retrying and not level.depth.active and level.music.get_stream_playback() == vocal
					and level.misses == 1 and player.position.distance_to(level.respawns[0]) < 10,
					"The miss should return to the florist in side view on the same vocal"): return
	print("[SideDelivery] PASS ", root.size, " two-flick roof delivery, open-water miss, same-song retry")
	level.queue_free()
	vocal = null
	for i in 5: await step()
	quit()
