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

var draws_side_pose := true
var _pose: Sprite2D
var _feathers: ShaderMaterial
var _cycle := 0.0
var _pad_axis := 0.0
var _shake_left := 0.0
var _pollen_left := 0.0
var _launch_age := 1.0
var supporting_boat: PolingBoat
var _pole_carry := 0.0
var dance_phase := -1.0


func _ready() -> void:
	super()
	jumped.connect(_on_salta_jump)
	if not draws_side_pose: return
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


func clear_input() -> void:
	_pad_axis = 0.0
	super()


func shake_off_water() -> void:
	_shake_left = SHAKE_DURATION
	_cycle = 0.0
	_launch_age = 1.0
	queue_redraw()


func bounce_from_kite() -> void:
	velocity.y = JUMP_SPEED * 1.04
	_air_jump_available = true
	_jump_buffer = 0.0
	_guided_jump_buffer = false
	_launch_age = 0.0
	_air_jump_flash = 0.28


func brush_pollen(direction: float) -> void:
	# A sneeze nudges the current flight. Xochi can steer and jump immediately.
	velocity.x = direction * 170.0
	velocity.y = minf(velocity.y, -115.0)
	_pollen_left = 0.38


func _on_salta_jump(_hyper: bool) -> void:
	_launch_age = 0.0
	if is_on_floor():
		_pole_carry = supporting_boat.takeoff_carry() if supporting_boat != null else 0.0
		supporting_boat = null


func reset_at(pos: Vector2, has_reserve: bool = false) -> void:
	dance_phase = -1.0
	_pollen_left = 0.0
	supporting_boat = null
	_pole_carry = 0.0
	super(pos, has_reserve)


func _horizontal_target(direction: float, running: bool, delta: float) -> float:
	# Keep the boat's impulse through the airborne kick. Counter-steering brakes it.
	if is_on_floor() and velocity.y >= 0.0:
		_pole_carry = 0.0
	else:
		_pole_carry = move_toward(_pole_carry, 0.0, (1050.0 if direction < 0.0 else 26.0) * delta)
	return super(direction, running, delta) + _pole_carry


func _physics_process(delta: float) -> void:
	# Feed the dedicated pad through the same acceleration as a running swipe.
	# Keep the gesture recognizer's own direction so it resumes on pad release.
	var gesture_axis := _touch_direction
	var gesture_running := _touch_running
	var touch_generation := _touch_generation
	if _pad_axis != 0.0:
		_touch_direction = _pad_axis
		_touch_running = true
	super(delta)
	if is_on_floor() and velocity.y >= 0.0:
		_pole_carry = 0.0
	if _pad_axis != 0.0 and _touch_generation == touch_generation:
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
