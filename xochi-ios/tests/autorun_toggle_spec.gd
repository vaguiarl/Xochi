extends "res://tests/jade_route_spec.gd"
## godot --headless --fixed-fps 60 --script res://tests/autorun_toggle_spec.gd

var button: Button

func layout(opening: bool) -> bool:
	var bounds := button.get_global_rect()
	var hud: Control = level.hud
	var screen := hud.get_global_rect()
	if not check(button.is_visible_in_tree() and screen.encloses(bounds)
			and bounds.size.y >= 60 and bounds.size.x >= 90,
			"Auto-run needs a reachable touch target on %s at %s" % [level.name, screen.size]): return false
	var center := bounds.get_center() / screen.size
	if not check(center.distance_to(Vector2(.5, .33)) < .05 if opening else center.y < .30,
			"Center the start and move the switch up during play"): return false
	for other in [hud.menu, hud.view_button, hud.lane_key, hud.race.strip, hud.race.guide, hud.jump, hud.stick]:
		if other.is_visible_in_tree() and bounds.intersects(other.get_global_rect()):
			return check(false, "Auto-run %s overlaps %s %s on %s (%s), %s, canal %s" % [
					bounds, other.name, other.get_global_rect(), level.name, level.locale, screen.size, level.depth.active])
	return true

func state() -> Array:
	return [player.position, player.velocity, player._touch_index, player._secondary_index,
			player._air_jump_available, player._jump_buffer, player.hyper_charges, level.hud.stick_finger,
			level.depth.active, level.depth.lateral, level.depth.lateral_velocity, level.auto_run_started,
			level.delivery_started, level.delivery_elapsed, level.delivery_leg,
			level.music.get_stream_playback() if level.music.playing else null]

func toggle(enabled: bool) -> bool:
	var before := state()
	tap("AutoRun", 1)
	return check(player.autorun_enabled == enabled and state() == before,
			"Only the drive mode may change on a live switch tap")

func cancel_start() -> bool:
	var center := button.get_global_rect().get_center()
	var before := state()
	touch_button("AutoRun", 1, true)
	var cancel := InputEventScreenTouch.new()
	cancel.index = 1
	cancel.position = center
	cancel.canceled = true
	root.push_input(cancel, true)
	press(center, true)
	drag(ANCHOR)
	lift()
	return check(state() == before and player.autorun_enabled == level.auto_run,
			"Canceled taps and releases outside the start target cannot move Xochi")

func check_course(course: String, locale: String) -> bool:
	change_scene_to_file("res://" + course + ".tscn")
	await scene_changed
	level = current_scene
	player = level.player
	button = level.find_child("AutoRun", true, false)
	var jade := course == "jade_run"
	if not check(button != null and player.autorun_enabled == jade and level.locale == locale,
			"Default drive on " + course + " in " + locale): return false
	for size in [Vector2i(1280, 960), Vector2i(1280, 720), Vector2i(1560, 720)]:
		root.size = size
		for view in 2:
			for i in 3: await step()
			if not layout(true): return false
			tap("CanalView", 1)
	var opening := button.size
	if not cancel_start(): return false
	if not check(not level.delivery_started and level.music.playing != jade and is_zero_approx(player.velocity.x),
			"Wait on the quay until a deliberate start"): return false
	tap("AutoRun", 1)
	for i in 14: await step()
	if not check(player.autorun_enabled and player.velocity.x == player.RUN_SPEED and level.depth.active
			and level.delivery_elapsed > 0 and level.music.playing and button.size.x < opening.x
			and player.hyper_charges == 2 and player.is_on_floor(), "Start hands-free on " + course): return false
	if not layout(false): return false
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	if not toggle(false): return false
	await step()
	if not check(player.velocity.x > 0 and player.velocity.x < player.RUN_SPEED,
			"Switching off in canal view lets the current stride slow down"): return false
	if not toggle(true): return false
	await step()
	if jade:
		await miss_and_return(song)
		await step()
		if not layout(true): return false
		press(ANCHOR, true)
		lift()
		for i in 14: await step()
		if not check(level.auto_run_started and player.velocity.x == player.RUN_SPEED,
				"A world tap still starts Jade after a splash"): return false
	tap("CanalView", 1)
	root.size = Vector2i(1280, 960)
	for i in 3: await step()
	if not layout(false) or not check(not level.depth.active and player.velocity.x == player.RUN_SPEED,
			"Keep running hands-free into side view"): return false
	var center := button.get_global_rect().get_center()
	tap("Menu", 1)
	await step()
	press(center, true)
	lift()
	if not check(level.menu_open and not button.is_visible_in_tree() and player.autorun_enabled,
			"Pause must block the switch"): return false
	tap("Resume", 1)
	await step()
	var elapsed: float = level.delivery_elapsed
	if not toggle(false): return false
	for i in 29: await step()
	if not check(is_zero_approx(player.velocity.x) and level.delivery_elapsed > elapsed,
			"Glide to a stop while the delivery clock runs"): return false
	press(ANCHOR, true)
	drag(ANCHOR + Vector2.RIGHT * 74)
	await step()
	if not check(player.velocity.x > 0 and player._touch_index == 0, "Manual steering after switch-off"): return false
	if not toggle(true): return false
	drag(touch_at + Vector2.UP * 68)
	await step()
	if not check(player.velocity.y < -400 and player._air_jump_available, "One flick with the same thumb"): return false
	if not toggle(false): return false
	lift()
	await step()
	return check(player.velocity.y < -400 and player.velocity.x > 0 and player._air_jump_available
			and player.hyper_charges == 2 and player._touch_index == -1 and level.music.get_stream_playback() == song,
			"An airborne switch preserves the flight, spare jump and recording")

func check_pickup(course: String, canal: bool) -> bool:
	change_scene_to_file("res://" + course + ".tscn")
	await scene_changed
	level = current_scene
	player = level.player
	for i in 18: await step()
	if not canal: tap("CanalView", 1)
	var boat: Node2D = level.boats[level.delivery_boat_ids[0]]
	tap("AutoRun", 1)
	for i in 120:
		await step()
		if level.delivery_leg == 1 or level.retrying: break
	if not check(level.depth.active == canal and level.delivery_leg == 1 and standing_on(boat)
			and level.misses == 0 and player.hyper_charges == 2 and player._air_jump_available,
			"One tap should pick up the first flowers on %s in %s view" % [course, "canal" if canal else "side"]): return false
	if course == "flower_run" and canal:
		var song: AudioStreamPlayback = level.music.get_stream_playback()
		var t: float = level.delivery_elapsed
		for i in 310: await step()
		if not check(level.misses == 1 and not player.autorun_enabled and standing_on(level.quays[0])
				and level.delivery_leg == 1 and level.delivery_elapsed > t and level.music.get_stream_playback() == song,
				"An unattended miss must leave Xochi safe with her bouquet and the music still playing"): return false
		tap("AutoRun", 1)
		for i in 120:
			await step()
			if standing_on(boat): break
		if not check(player.autorun_enabled and standing_on(boat) and level.delivery_leg == 1,
				"One tap after a miss boards La Fiesta again without repeating the pickup"): return false
	return true

func run() -> void:
	for locale in ["en", "es"]:
		# The inherited driver isolates user:// in a disposable QA profile.
		replace_record(preload("res://scripts/progress.gd").PATH,
				JSON.stringify({"version": 1, "checkpoint": 0, "locale": locale}))
		for course in ["flower_run", "market_canal", "lantern_canal", "trenza_canal", "jade_run"]:
			if not await check_course(course, locale): return
			if course != "jade_run" and not await check_pickup(course, locale == "en"): return
	print("[AutoRun] PASS five courses, two views, EN/ES, phone and tablet, eight pickups, held gestures, pause and Jade retry")
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
