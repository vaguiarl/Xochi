extends "res://tests/jade_route_spec.gd"
## Replay the same shipping control sequence and compare every physics tick.
## The phase table is also checked by tests/physics/Perspective.lean.
var reference: Array[Array] = []
var trial := ""
var frame := 0
var flipped := {}
var trace_failed := false

func _initialize() -> void:
	open_test_profile("Xochi-QA-camera-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()], true)
	run.call_deferred()

func enter(scene_path: String) -> void:
	change_scene_to_file(scene_path)
	await scene_changed
	level = current_scene
	player = level.player
	for i in 10: await step()

func state() -> Array:
	var support: Node = level.depth.standing_surface()
	var foes: Array = []
	for crow in level.crows:
		foes.append([crow.position, crow.state, crow.defeated, crow.pose, crow.target_lane,
				level.depth.lane_at(crow), crow.tactic])
	return [player.position, player.velocity, level.depth.lateral, level.depth.lateral_velocity,
			support.name if support else &"", player._air_jump_available, player.hyper_charges,
			player._jump_buffer, player.jade_boost_fraction, level.checkpoint, level.misses,
			level.auto_run_started, level.delivery_started, level.delivery_leg, level.delivery_elapsed,
			level.finished, level.retrying, foes, player._touch_index, player._secondary_index,
			player.canal_gesture_axis, level.hud.stick_finger]

func camera_tap() -> bool:
	var before := state()
	var was_canal: bool = level.depth.active
	var song: AudioStreamPlayback = level.music.get_stream_playback() if level.music.playing else null
	var position: float = level.music.get_playback_position()
	tap("CanalView", 2)
	var shows_canal: bool = level.depth.active
	return check(was_canal != shows_canal and level.manual_view and before == state()
			and level.rear_layer.visible == shows_canal
			and level.world.visible != shows_canal and level.scenery.visible != shows_canal
			and level.music.playing == (song != null)
			and (not song or (level.music.get_stream_playback() == song
					and absf(level.music.get_playback_position() - position) < .1)),
			"A camera touch must switch exactly once without a new stride, jump, lane, score, clock or playback")

func camera_touch(point: Vector2, pressed: bool, canceled := false, finger := 2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event, true)

func check_cancelled_touch() -> bool:
	var center: Vector2 = level.hud.view_button.get_global_rect().get_center()
	var before := state()
	var was_canal: bool = level.depth.active
	camera_touch(center, true)
	camera_touch(center, false, false, 3)
	if not check(level.depth.active == was_canal and state() == before,
			"Only the finger that pressed the camera may release it"): return false
	camera_touch(center, true, false, 3)
	camera_touch(center, false, true)
	camera_touch(center, false, false, 3)
	if not check(level.depth.active == was_canal and state() == before,
			"A canceled camera tap cannot transfer ownership to a second finger"): return false
	camera_touch(center, true)
	var motion := InputEventScreenDrag.new()
	motion.index = 2
	motion.position = center + Vector2.DOWN * 135
	motion.relative = motion.position - center
	root.push_input(motion, true)
	camera_touch(motion.position, false)
	return check(level.depth.active == was_canal and state() == before,
			"A finger that starts on the camera and releases off it cannot jump or toggle")

func override_trenza_turn() -> bool:
	level.change_delivery_view(false)
	press(ANCHOR, true)
	drag(ANCHOR + Vector2.RIGHT * 70)
	for i in 4: await step()
	var feet := player.position
	var speed := player.velocity
	var lane_position: float = level.depth.lateral
	var forward: float = player._touch_direction
	if not check(forward > 0 and level._view_dissolve != null, "Catch the authored turn with a planted running thumb"): return false
	tap("CanalView", 2)
	if not check(level.depth.active and level.rear_layer.visible and not level.world.visible
			and level._view_dissolve == null and player._touch_index == 0
			and player.canal_gesture_axis == Vector2(0, forward)
			and player.position == feet and player.velocity == speed and level.depth.lateral == lane_position,
			"Override a Trenza dissolve mid-stride and keep the runner's forward input"): return false
	for i in 18: await step()
	lift()
	level.change_delivery_view(false)
	return check(level.manual_view and level.depth.active and level.rear_layer.visible
			and not level.world.visible and player.position.x > feet.x and player._touch_index == -1,
			"A later authored cue and the canceled dissolve must respect the player's chosen view")

func phase_table() -> void:
	var cells := PackedStringArray()
	for phase in ["ready", "playing", "paused", "splash", "result", "leaving"]:
		for canal in [true, false]:
			if level.depth.active != canal: level.toggle_canal_view()
			level.player.auto_run_started = phase == "playing"
			level.menu_open = phase == "paused"
			level.retrying = phase == "splash"
			level.finished = phase == "result"
			level._opening_route = phase == "leaving"
			level.toggle_canal_view()
			cells.append("canal" if level.depth.active else "side")
			level.menu_open = false
			level.retrying = false
			level.finished = false
			level._opening_route = false
	await enter("res://corrientes.tscn")
	level.toggle_canal_view()
	if not check(level.depth == null and not level.manual_view and level.hud.view_button == null,
			"A course without canal geometry has no second camera"): return
	cells.append("side")
	print("[ViewTable] ", " ".join(cells))

func step() -> void:
	if trial == "":
		await super()
		return
	if trial == "mixed" and not trace_failed:
		# Some taps land while the world thumb is down and others after a
		# flick has lifted it. Enter both views on the roof and in flight.
		var moment := ""
		if frame == 12 and player._touch_index == 0: moment = "steer"
		elif not player.is_on_floor() and not player._air_jump_available: moment = "air"
		elif level.crows[0].defeated and not player.is_on_floor(): moment = "stomp"
		elif level.delivery_leg == 3 and level.depth.standing_surface() == level.boats.amor: moment = "roof"
		elif frame == 1340: moment = "approach"
		if moment != "" and not flipped.has(moment):
			flipped[moment] = true
			if not camera_tap(): trace_failed = true
	await super()
	var sample := state()
	if trial == "reference": reference.append(sample)
	elif not trace_failed and (frame >= reference.size() or sample != reference[frame]):
		trace_failed = true
		check(false, "The %s camera trial diverged from the canal run at physics tick %d" % [trial, frame])
	frame += 1

func helmet_race(mode: String) -> bool:
	await enter("res://jade_run.tscn")
	if not check(level.depth.active and not level.manual_view, "Fresh Jade Run starts in canal view"): return false
	if mode == "side":
		if not check_cancelled_touch() or not camera_tap(): return false
		if not check(not level.auto_run_started and not level.music.playing, "The camera cannot start the race"): return false
	await wait_at_florist()
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	frame = 0
	trial = mode
	var elapsed := await race(true)
	trial = ""
	if trace_failed or elapsed <= 0: return false
	return check(reference.size() == frame and level.finished and level.crows[1].defeated,
			"Both helmets and the delivery must finish on the same tick in " + mode)

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	await enter("res://jade_run.tscn")
	await phase_table()
	for mode in ["reference", "side", "mixed"]:
		if not await helmet_race(mode): return
	if not check(flipped.size() == 5, "Exercise a held steer, spent air jump, stomp, flower roof and final approach: %s" % flipped): return
	if not check(not level.hud.view_button.is_visible_in_tree(), "The fiesta keeps the result buttons in front"): return
	tap("Replay", 0)
	await step()
	var chosen: bool = level.depth.active
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	if not check(not chosen and level.auto_run_started and level.manual_view, "One-tap replay keeps the chosen side view"): return
	await miss_and_return(song)
	if not check(level.manual_view and level.depth.active == chosen, "A real water miss preserves the view and music"): return
	tap("Menu", 0)
	await step()
	if not check(level.menu_open and not level.hud.view_button.is_visible_in_tree(), "Pause owns the screen"): return
	tap("Resume", 0)
	await step()
	if not camera_tap(): return
	for path in ["flower_run", "market_canal", "lantern_canal", "trenza_canal"]:
		await enter("res://" + path + ".tscn")
		if not check(level.depth.active and level.hud.view_button.is_visible_in_tree(), "Discover the switch on " + path): return
		if level.mixed_delivery and not await override_trenza_turn(): return
		if not camera_tap() or not camera_tap(): return
	print("[SwitchReplay] PASS %d identical physics ticks on each of three two-helmet deliveries, plus splash, replay and four other routes." % reference.size())
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
