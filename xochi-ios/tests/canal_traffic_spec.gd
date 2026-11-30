extends "res://tests/side_rows_spec.gd"
## Follow a real opening pickup, then survey an entire Jade Run's worth of
## outer-bank traffic. The six logical boats and their painters must be reused.

var greeted_at_pickup := false

func step() -> void:
	var leg: int = level.delivery_leg if is_instance_valid(level) else -1
	await super()
	if is_instance_valid(level) and leg == 0 and level.delivery_leg == 1:
		for boat in level.canal_traffic.boats:
			greeted_at_pickup = greeted_at_pickup or boat.greeting > .9

func check_traffic() -> bool:
	var traffic = level.canal_traffic
	var rear = level.rear_layer.get_child(0)
	var sprites: Array = level.side_stage._traffic
	if not check(traffic.boats.size() == 6 and sprites.size() == 6 and rear._traffic.size() == 6,
			"Both views use the same six occupied boats"): return false
	var ids := {}
	for i in traffic.boats.size():
		var craft = traffic.boats[i]
		ids[craft.kind] = true
		if not check(sprites[i].texture == rear._traffic[i].texture
				and sprites[i].frame == craft.kind and rear._traffic[i].frame == craft.kind,
				"Both painters must use the same crew and cargo"): return false
		if not check(absf(craft.lane) > level.depth.BANK and craft.water_y > 575.0
				and level.depth.ground_y_at(craft.along, craft.lane) >= level.WATER_LINE,
				"A passing hull must lie in the outer water, away from every landing"): return false
	return check(ids.size() == 3, "The flower, elote and music boats share this canal")

func run() -> void:
	root.size = Vector2i(1560,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	await trial_start()
	if not check_traffic(): return
	var traffic = level.canal_traffic
	var boat = traffic.boats[0]
	var channel: float = boat.along
	var rear = level.rear_layer.get_child(0)
	var first_player: Vector2 = player.position
	for i in 60: await step()
	if not check(boat.along > channel + 18 and first_player == player.position
			and level.delivery_elapsed == 0.0, "The florist can pass the waiting player before the clock starts"): return
	var clock_time: float = traffic.elapsed
	var positions: Array = traffic.boats.map(func(craft): return Vector2(craft.along, craft.lane))
	tap("CanalView", 2)
	if not check(not level.depth.active and traffic.elapsed == clock_time and
			traffic.boats.map(func(craft): return Vector2(craft.along, craft.lane)) == positions,
			"Each neighbor keeps their water position across the camera cut"): return
	tap("Menu", 2)
	if not check(level.menu_open, "Pause must consume the touch"): return
	for i in 25: await step()
	if not check(traffic.elapsed == clock_time and is_equal_approx(boat.along, positions[0].x), "Pause freezes passing boats"): return
	tap("Resume", 2)
	await climb_aboard()
	if failed or not check(greeted_at_pickup and level.delivery_leg == 1 and level.misses == 0,
			"A nearby crew answers the marigold pickup on La Fiesta"): return
	var audio: AudioStreamPlayback = level.music.get_stream_playback()
	var before: float = traffic.elapsed
	level.replay()
	if not check(traffic.elapsed == before and audio == level.music.get_stream_playback(),
			"Replaying the route must preserve the flotilla and the live recording"): return
	var pool: Array = traffic.boats.duplicate()
	var side_pool: Array = level.side_stage._traffic.duplicate()
	var rear_pool: Array = rear._traffic.duplicate()
	# Walk the display window beyond two full boat spacings in either
	# direction; a pool slot may wrap only outside the visible stretch.
	for tick in 1800:
		var along: float = 100 + mini(tick, 1800-tick) * 11.0
		traffic.advance(1.0/60.0, along, tick / 32.0)
		for i in pool.size():
			var craft = pool[i]
			var distance: float = craft.along - along
			if not check(craft == traffic.boats[i] and absf(craft.lane) > level.depth.BANK
					and distance >= -traffic.BEHIND and distance < traffic.LOOP - traffic.BEHIND,
					"Recycled outer-bank boat left its display window"): return
	if not check(side_pool == level.side_stage._traffic and rear_pool == rear._traffic,
			"Crossing the canal cannot allocate an additional painter"): return
	print("[CanalTraffic] PASS: three crews, six persistent boats, both views, idle, pause, actual flower pickup and seamless replay.")
	await shutdown()
