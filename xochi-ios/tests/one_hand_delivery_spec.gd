extends "res://tests/flower_run_spec.gd"
## Use the shipping entry scene and a single finger. The flower-run driver
## checks both pickups, both handoffs, a real water retry and the sung recording.

const FINGER := 0
const STEER_RADIUS := 76.0
var anchor := Vector2.ZERO
var contact := Vector2.ZERO
var desired := Vector2.ZERO
var down := false
var jump_anchor := Vector2.ZERO
var steering_anchor := Vector2.ZERO

func _initialize() -> void:
	open_test_profile("Xochi-QA-one-hand-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()], true)
	run.call_deferred()

func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = FINGER
	event.position = at
	event.pressed = pressed
	root.push_input(event, true)
	down = pressed
	contact = at
	if pressed: anchor = at

func drag(at: Vector2) -> void:
	var motion := at - contact
	if motion.is_zero_approx(): return
	var event := InputEventScreenDrag.new()
	event.index = FINGER
	event.position = at
	event.relative = motion
	event.screen_relative = motion
	event.velocity = motion * Engine.physics_ticks_per_second
	event.screen_velocity = event.velocity
	root.push_input(event, true)
	contact = at

func release_thumb() -> void:
	if down: touch(contact, false)

func stick(strafe: float, forward: float) -> void:
	desired = Vector2(strafe, -forward).limit_length(1.0)
	if level.retrying: release_thumb()

func aim(forward_x: float, lane: float) -> void:
	# Ease off near a boat's moving target, just as a thumb rolls towards neutral.
	var along := (forward_x - player.position.x - player.velocity.x * .13) / 35.0
	var across: float = (lane - level.depth.lateral - strafe_speed * .13) / 28.0
	stick(clampf(across, -1, 1), clampf(along, -1, 1))

func step() -> void:
	if is_instance_valid(level) and player.active and not level.retrying:
		if not down and not desired.is_zero_approx():
			touch(steering_anchor, true)
		if down:
			# A slow steering adjustment travels under five logical pixels per tick.
			drag(contact.move_toward(anchor + desired * STEER_RADIUS, 4.0))
	await super()

func jump() -> void:
	# Lift the steering thumb, plant it anywhere, and draw one short, brisk upstroke.
	release_thumb()
	touch(jump_anchor, true)
	drag(jump_anchor + Vector2.UP * 62)

func connect_jumps() -> void:
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)

func mixed_view_turn() -> void:
	release_thumb()
	desired = Vector2.ZERO
	tap("NextStage", FINGER)
	await scene_changed
	level = current_scene
	player = level.player
	connect_jumps()
	for i in 30: await step()
	if not check(level.mixed_delivery and level.depth.active, "Continue onto Trenza in canal view"): return
	# Play this course right-handed, still steering and jumping under the same thumb.
	steering_anchor = Vector2(950, 460)
	jump_anchor = steering_anchor
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	var fiesta: Node2D = level.boats.fiesta
	await walk(322, level.depth.lane_at(fiesta))
	await land(fiesta, -50)
	await step()
	await walk(fiesta.position.x + 33, -46)
	await land(level.quays[1], 38)
	await walk(850, 14)
	stick(0, 1)
	for i in 60:
		await step()
		if level.camera_leg == 1: break
	if not check(level.camera_leg == 1 and level.delivery_leg == 2 and down,
			"The florist takes the flowers with a single thumb still planted"): return
	var at_turn := player.position.x
	for i in 12:
		await physics_frame
		await process_frame
	if not check(player.position.x > at_turn + 40 and level.music.get_stream_playback() == song,
			"A motionless thumb keeps Xochi running through the automatic camera turn"): return
	# Verify that an ordinary second flick is available immediately after the seam.
	var previous := jumps
	jump()
	for i in 10:
		await physics_frame
		await process_frame
	jump()
	await physics_frame
	await process_frame
	if not check(jumps == previous + 2 and not player.is_on_floor(),
			"Two single-finger upstrokes cross into the side view with the normal air kick"): return
	release_thumb()
	print("[OneHand] PASS: held forward through the florist turn; double-jumped on the same song.")

func run() -> void:
	root.size = Vector2i(1280, 720)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	level = current_scene
	player = level.player
	connect_jumps()
	for i in 36: await step()
	steering_anchor = level.hud.stick.get_global_rect().get_center()
	jump_anchor = level.hud.jump.get_global_rect().get_center()
	if not check(level.depth.active and not level.hud.stick.is_visible_in_tree()
			and not level.hud.jump.is_visible_in_tree(), "A fresh install opens on the button-free canal"): return
	tap("Menu", FINGER)
	await step()
	if not check(level.menu_open and jumps + hyper_jumps == 0, "Pause consumes the tap above the playfield"): return
	tap("Resume", FINGER)
	await step()
	if not check(not level.menu_open and jumps + hyper_jumps == 0, "Resume cannot spend a hyper-jump"): return
	# A stationary tap at the former Salta position must arrive as a world hyper-jump.
	touch(jump_anchor, true)
	touch(jump_anchor, false)
	await step()
	if not check(hyper_jumps == 1 and jumps == 0, "Quick playfield tap uses one hyper-jump"): return
	for i in 145:
		if player.is_on_floor(): break
		await step()
	# Complete both deliveries inside one thumb's reach at the former left stick.
	jump_anchor = steering_anchor
	# Count only the jumps used in the scored delivery from here on.
	hyper_jumps = 0
	with_miss = true
	movie = true
	await deliver()
	if failed: return
	release_thumb()
	print("[OneHand] PASS: one finger, two bouquets, double jump, water recovery, continuous Salta.")
	await mixed_view_turn()
	if failed: return
	await shutdown()
