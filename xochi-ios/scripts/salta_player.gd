extends "res://scripts/player.gd"
## The feet in the atlas are registered to the collision body's deck contact.
## Animation follows distance underfoot, so the stride stops on a drifting boat.

const STRIDE_ATLAS := preload("res://assets/xochi-salta.png")
const PolingBoat := preload("res://scripts/salta_boat.gd")
const CELL_SCALE := 86.0 / 224.0
const IDLE := 8
const TUCK := 9
const REACH := 10
const RIPPLE_POSE := 11
const SHAKE_DURATION := 0.38
const STEER_RADIUS := 70.0
const STEER_DEADZONE := 8.0
const FLICK_WINDOW := 0.11
const REPLANT_TIME := 0.25
const FLICK_RESET_DISTANCE := 24.0
const DECK_HOP_SPEED := -170.0
const FIRST_BOARDING_HOP_SPEED := -235.0
const JADE_BOOST_SECONDS := 0.70
const JADE_BOOST_SPEED := RUN_SPEED * 0.45

var draws_side_pose := true
var _pose: Sprite2D
var _feathers: ShaderMaterial
var _cycle := 0.0
var _pad_axis := 0.0
var one_hand_controls := true
# Jade keeps its own starting tap and flick controls in both movement modes.
var auto_run := false
var auto_run_started := false
var autorun_enabled := false
var jump_on_press := false
var waiting_for_tap := false
var run_pace := 1.0
var landing_speed := INF
var _jade_boost_left := 0.0
var jade_boost_fraction: float:
	get: return smoothstep(0.0, JADE_BOOST_SECONDS, _jade_boost_left) if active else 0.0
var canal_gesture_axis := Vector2.ZERO
# One sample per physics tick. The time check also handles slower tick rates.
var _stroke_samples := PackedVector3Array()
var _sample_index := 0
var _flick_peak_y := 0.0
var _replant_axis := Vector2.ZERO
var _lifted_at := -1.0
var _shake_left := 0.0
var _pollen_left := 0.0
var _launch_age := 1.0
var moved_since_reset := false
var supporting_boat: PolingBoat
var _pole_carry := 0.0
var dance_phase := -1.0


func _ready() -> void:
	super()
	_stroke_samples.resize(ceili(FLICK_WINDOW * Engine.physics_ticks_per_second) + 1)
	jumped.connect(_on_salta_jump)
	if draws_side_pose: ensure_side_pose()


func ensure_side_pose() -> void:
	if _pose != null: return
	_pose = Sprite2D.new()
	_pose.name = "SaltaPose"
	_pose.texture = STRIDE_ATLAS
	_pose.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pose.hframes = 4
	_pose.vframes = 3
	_pose.centered = false
	_pose.offset = Vector2(-134, -209)
	_feathers = ShaderMaterial.new()
	_feathers.shader = load("res://scripts/salta_feathers.gdshader")
	_pose.material = _feathers
	add_child(_pose)
	_update_pose(0.0)


func set_pad_direction(direction: float) -> void:
	_pad_axis = clampf(direction, -1.0, 1.0)


func auto_stride(axis: float) -> float:
	if auto_run and not auto_run_started: return 0.0
	if not autorun_enabled: return axis
	if waiting_for_tap: return 0.0
	if axis > -0.4: return 1.0
	if axis >= -0.8: return 0.0
	return -inverse_lerp(0.8, 1.0, -axis)


func _side_drive() -> float:
	if not auto_run:
		return auto_stride(_touch_direction if one_hand_controls and _pad_axis == 0.0 else _pad_axis)
	var steering_touch := _touch_index != -1 and (one_hand_controls or _touch_swiped)
	return auto_stride(canal_gesture_axis.x if steering_touch else _pad_axis)


func clear_input() -> void:
	_pad_axis = 0.0
	canal_gesture_axis = Vector2.ZERO
	_replant_axis = Vector2.ZERO
	_lifted_at = -1.0
	super()


func change_gesture_view(rear: bool) -> void:
	if rear == canal_controls: return
	var forward := canal_gesture_axis.y if canal_controls else _touch_direction
	if auto_run and not canal_controls: forward = canal_gesture_axis.x
	canal_controls = rear
	_pad_axis = 0.0
	canal_gesture_axis = Vector2.ZERO
	_replant_axis = Vector2.ZERO
	if _touch_index == -1 or not (one_hand_controls or auto_run): return
	var reach := signf(forward) * lerpf(STEER_DEADZONE, STEER_RADIUS, absf(forward))
	# Rotate the gesture's origin with the course. A thumb that stays down
	# keeps its current forward drive while the camera dissolves around it.
	if rear:
		canal_gesture_axis = Vector2(0, forward)
		_touch_origin = _touch_position + Vector2.DOWN * reach
		_touch_direction = 0
	else:
		if auto_run: canal_gesture_axis.x = forward
		_touch_direction = forward
		_touch_running = not is_zero_approx(forward)
		_touch_origin = _touch_position - Vector2.RIGHT * reach
	_flick_peak_y = _touch_position.y
	_reset_stroke_samples()


func tap_to_jump() -> bool:
	return jump_on_press and autorun_enabled and one_hand_controls


func _try_buffered_jump() -> void:
	# A tap just before touchdown belongs to the next deck. Over open water
	# there is no floor ahead, so the air kick remains immediate.
	if _jump_buffer > 0.0 and tap_to_jump() and not is_on_floor() and velocity.y > 80.0 \
			and _air_jump_available and test_move(global_transform, velocity * .10 + Vector2.DOWN * 8):
		return
	super()


func _takeoff(speed: float, hyper: bool) -> void:
	flight_rate = 1.68 if autorun_enabled and run_pace > 1.0 and not hyper else 1.0
	super(speed, hyper)


func _begin_touch(index: int, pos: Vector2) -> void:
	super(index, pos)
	if tap_to_jump():
		_touch_used = true
		_touch_jumped = true
		_hold_next_at = INF
		if waiting_for_tap: waiting_for_tap = false
		else: jump_normal()
	if auto_run and not auto_run_started:
		auto_run_started = true
		# The starting tap can still become a steering drag or a normal flick.
		_touch_used = true
	canal_gesture_axis = Vector2.ZERO
	_reset_stroke_samples()

func jump_normal(from_guidance := false) -> void:
	if auto_run and active and not from_guidance: auto_run_started = true
	super(from_guidance)


func _end_touch(released_on_world := false) -> void:
	_replant_axis = canal_gesture_axis if released_on_world and (canal_controls or auto_run) else Vector2.ZERO
	_lifted_at = _clock if not _replant_axis.is_zero_approx() else -1.0
	canal_gesture_axis = Vector2.ZERO
	super(released_on_world)


func _reset_stroke_samples() -> void:
	_stroke_samples.fill(Vector3(_touch_position.x, _touch_position.y, _clock))
	_sample_index = 0


func _advance_touch(delta: float) -> void:
	super(delta)
	if (auto_run or (one_hand_controls and canal_controls)) and _touch_index != -1:
		_stroke_samples[_sample_index] = Vector3(_touch_position.x, _touch_position.y, _clock)
		_sample_index = (_sample_index + 1) % _stroke_samples.size()


func _steer_from(displacement: Vector2) -> Vector2:
	if not canal_controls: displacement.y = 0.0
	var length := displacement.length()
	if length <= STEER_DEADZONE: return Vector2.ZERO
	var strength := minf(1.0, (length - STEER_DEADZONE) / (STEER_RADIUS - STEER_DEADZONE))
	return Vector2(displacement.x, -displacement.y) * (strength / length)


func _drag_touch(pos: Vector2) -> void:
	if not auto_run and not (one_hand_controls and canal_controls):
		var old_speed := velocity.x
		var had_jump := _touch_jumped
		super(pos)
		if one_hand_controls and _touch_jumped and not had_jump and signf(old_speed) == _touch_direction and absf(old_speed) > absf(velocity.x):
			# A short diagonal upstroke from a running deck must carry that speed.
			velocity.x = old_speed
			_touch_running = absf(old_speed) > WALK_SPEED
		return
	_touch_position = pos
	if auto_run and _touch_jumped:
		# Follow the rest of this upstroke. A pull is measured from its tip.
		if pos.y < _flick_peak_y:
			_touch_origin.y += pos.y - _flick_peak_y
			_flick_peak_y = pos.y
		elif pos.y - _flick_peak_y >= FLICK_RESET_DISTANCE:
			_touch_jumped = false
			_reset_stroke_samples()
	var displacement := pos - _touch_origin
	if displacement.length() >= TAP_DISTANCE:
		_touch_used = true
		_touch_swiped = true
	canal_gesture_axis = _steer_from(displacement) if _touch_swiped else Vector2.ZERO
	if _touch_jumped: return
	# A slow upward drag runs down the canal. A brisk upward stroke can
	# take off from rest or from the player's current steering position.
	for i in _stroke_samples.size():
		var sample := _stroke_samples[(_sample_index + i) % _stroke_samples.size()]
		var from := Vector2(sample.x, sample.y)
		var stroke := pos - from
		if _clock - sample.z > FLICK_WINDOW or -stroke.y < SWIPE_DISTANCE or -stroke.y < absf(stroke.x) * 0.65:
			continue
		var aim := _steer_from(from - _touch_origin)
		if aim.length() < 0.25 and _clock - _lifted_at <= REPLANT_TIME:
			aim = _replant_axis
		if auto_run or aim.length() >= 0.25:
			var radius := lerpf(STEER_DEADZONE, STEER_RADIUS, aim.length())
			var offset := Vector2(aim.x, -aim.y).normalized() * radius
			canal_gesture_axis = aim
			if auto_run:
				# Remove the upward jump stroke and keep the sideways aim.
				offset.x = clampf(offset.x + stroke.x, -STEER_RADIUS, STEER_RADIUS)
				canal_gesture_axis = _steer_from(offset)
				_flick_peak_y = pos.y
			_touch_origin = pos - offset
		_touch_used = true
		_touch_swiped = true
		_touch_jumped = true
		jump_normal()
		return


func can_hop_to_deck() -> bool:
	if not active or not is_on_floor() or velocity.y < 0 or velocity.x < 145.0 or _jump_buffer > 0:
		return false
	var forward := _pad_axis if canal_controls else _side_drive()
	if not _keyboard_blocked:
		if canal_controls:
			if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S): return false
			if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W): forward = 1.0
		else:
			if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): return false
			if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): forward = 1.0
	return forward >= 0.45

func hop_to_deck(longer_boarding_hop := false) -> void:
	# Both arcs take off from the ground and leave the midair flick available.
	_takeoff(FIRST_BOARDING_HOP_SPEED if longer_boarding_hop else DECK_HOP_SPEED, false)

func shake_off_water() -> void:
	_shake_left = SHAKE_DURATION
	_cycle = 0.0
	_launch_age = 1.0
	queue_redraw()


func bounce_from_foe(jade_stomp := false) -> void:
	velocity.y = JUMP_SPEED * 1.04 * flight_rate
	_air_jump_available = true
	_jump_buffer = 0.0
	_guided_jump_buffer = false
	_launch_age = 0.0
	_air_jump_flash = 0.28
	if jade_stomp and auto_run_started and (_pad_axis if canal_controls else _side_drive()) > 0:
		_jade_boost_left = JADE_BOOST_SECONDS
		velocity.x = RUN_SPEED + JADE_BOOST_SPEED


func brush_pollen(direction: float) -> void:
	# A sneeze nudges the current flight. Xochi can steer and jump immediately.
	velocity.x = direction * 170.0
	velocity.y = minf(velocity.y, -115.0)
	_pollen_left = 0.38


func _on_salta_jump(_hyper: bool) -> void:
	landing_speed = INF
	_launch_age = 0.0
	if is_on_floor():
		_pole_carry = supporting_boat.takeoff_carry() if supporting_boat != null else 0.0
		supporting_boat = null


func reset_at(pos: Vector2, has_reserve: bool = false) -> void:
	moved_since_reset = false
	flight_rate = 1.0
	landing_speed = INF
	run_pace = 1.0
	auto_run_started = false
	_jade_boost_left = 0.0
	dance_phase = -1.0
	_pollen_left = 0.0
	supporting_boat = null
	_pole_carry = 0.0
	super(pos, has_reserve)
	# Respawns sit two pixels above a quay. A first-frame flick is a ground jump.
	if auto_run: _coyote = COYOTE_TIME


func _horizontal_target(direction: float, running: bool, delta: float) -> float:
	# Keep the boat's impulse through the airborne kick. Counter-steering brakes it.
	if is_on_floor() and velocity.y >= 0.0:
		flight_rate = 1.0
		_pole_carry = 0.0
	else:
		_pole_carry = move_toward(_pole_carry, 0.0, (1050.0 if direction < 0.0 else 26.0) * delta)
	# The course can set a stride for a single flight. Braking or switching
	# to manual cancels it, leaving the vertical arc intact.
	if not autorun_enabled or direction <= 0.0 or (is_on_floor() and velocity.y >= 0.0):
		landing_speed = INF
	var pace := run_pace if autorun_enabled and direction > 0.0 else 1.0
	var target := super(direction, running, delta) * pace + _pole_carry
	if landing_speed < INF:
		target = landing_speed
	if _jade_boost_left > 0.0:
		if direction <= 0:
			# Braking sheds the extra momentum on this tick, even in midair.
			velocity.x = minf(velocity.x, RUN_SPEED)
			_jade_boost_left = 0.0
		else:
			target += JADE_BOOST_SPEED * jade_boost_fraction
			_jade_boost_left = maxf(0.0, _jade_boost_left - delta)
	return target


func _physics_process(delta: float) -> void:
	# Feed the dedicated pad through the same acceleration as a running swipe.
	# Keep the gesture recognizer's own direction so it resumes on pad release.
	var gesture_axis := _touch_direction
	var gesture_running := _touch_running
	var touch_generation := _touch_generation
	var side_runner := (auto_run or autorun_enabled) and not canal_controls
	var using_drive := side_runner or _pad_axis != 0.0
	if using_drive:
		_touch_direction = _side_drive() if side_runner else _pad_axis
		_touch_running = true
	super(delta)
	if active: moved_since_reset = true
	if is_on_floor() and velocity.y >= 0.0:
		_pole_carry = 0.0
	if using_drive and _touch_generation == touch_generation:
		_touch_direction = gesture_axis
		_touch_running = gesture_running
	_update_pose(delta)


func _update_pose(delta: float) -> void:
	_pollen_left = maxf(0.0, _pollen_left - delta)
	_shake_left = maxf(0.0, _shake_left - delta)
	_launch_age += delta
	if _pose == null: return
	var grounded := is_on_floor() and velocity.y >= 0.0
	var speed := absf(velocity.x)
	var pace := clampf(speed / RUN_SPEED, 0.0, 1.0)
	var compression := 0.0
	if grounded:
		var landing := clampf(1.0 - _landing_squash / 0.18, 0.0, 1.0)
		compression = sin(landing * PI) * (1.0 - landing) * 0.23
		if active and speed > 10.0:
			var stride_length := lerpf(100.0, 128.0, pace)
			_cycle = fposmod(_cycle + speed * delta / stride_length, 1.0)

	var tilt := 0.0
	var stretch := 0.0
	var dance_hop := 0.0
	if dance_phase >= 0.0:
		var step_phase := fposmod(dance_phase, 1.0)
		dance_hop = 5.5 * sin(PI * step_phase)
		tilt = 0.045 * sin(PI * dance_phase)
		_pose.frame = IDLE if step_phase < 0.30 else (1 if dance_phase < 1.0 else 5)
	elif attack_time > 0.0:
		_pose.frame = RIPPLE_POSE
	elif not grounded and _launch_age < 0.085:
		# Toe release for the first jump and a full scissor kick for the second.
		_pose.frame = 7 if _air_jump_flash > 0.0 else 2
		stretch = 0.045
	elif not grounded and velocity.y < 120.0:
		_pose.frame = TUCK
		tilt = clampf(velocity.y / 7000.0, -0.085, 0.025)
	elif not grounded:
		_pose.frame = REACH
		tilt = clampf(velocity.y / 7200.0, 0.0, 0.08)
	elif speed > 10.0:
		_pose.frame = floori(_cycle * 8.0)
	else:
		_pose.frame = IDLE
		stretch = sin(visual_time * 3.6) * 0.012

	var shake := _shake_left / SHAKE_DURATION
	var shiver := sin((SHAKE_DURATION - _shake_left) * 52.0) * shake
	tilt += shiver * 0.105
	_pose.position = Vector2(facing * shiver * 1.5, -dance_hop)
	_pose.rotation = tilt * facing
	_pose.scale = CELL_SCALE * Vector2(facing * (1.0 + compression - stretch * 0.45), 1.0 - compression + stretch)

	var stride_lag := sin(_cycle * TAU * 2.0 - 0.7) * pace if grounded else 0.0
	var breath := sin(visual_time * 4.2) * 0.003
	var tail_lift := breath + stride_lag * 0.016 - compression * 0.10
	if not grounded:
		tail_lift += clampf(velocity.y / 13000.0, -0.035, 0.04)
	var gill_lift := breath - stride_lag * 0.010 + shiver * 0.034
	_feathers.set_shader_parameter("tip_lift", Vector2(tail_lift, gill_lift))


func _draw() -> void:
	if _pollen_left > 0.0:
		var t := 1.0 - _pollen_left / .38
		for i in 8:
			var at := Vector2(0,-34) + Vector2.from_angle(i * TAU / 8.0 + t) * (12.0 + 26.0*t)
			draw_circle(at, 2.8 - 1.5*t, Color(1, .74, .30, 1.0-t), true, -1, true)
	if _air_jump_flash > 0.0:
		var life := _air_jump_flash / 0.28
		var radius := 7.0 + (1.0 - life) * 22.0
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1, 0.38))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.7, 1, 0.94, life * 0.85), 2.6, true)
		draw_set_transform(Vector2.ZERO)
	for mark in _trail:
		var life: float = mark["life"] / 0.3
		draw_circle(mark["position"] - global_position, 7.5 * life, Color(0.58, 0.98, 0.89, life * 0.36))
	if _shake_left > 0.0:
		var progress := 1.0 - _shake_left / SHAKE_DURATION
		for index in range(6):
			var side := -1.0 if index % 2 == 0 else 1.0
			var pair := floori(index / 2.0)
			var origin := Vector2(side * 13.0, -48.0 + pair * 3.0)
			var travel := Vector2(side * (24.0 + pair * 5.0) * progress, (-32.0 + pair * 8.0) * progress + 31.0 * progress * progress)
			draw_circle(origin + travel, 1.9 - progress, Color(0.68, 0.99, 1.0, 1.0 - progress), true, -1.0, true)
