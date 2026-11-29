extends Node2D
## One committed pass across a fixed strip of canal. The level advances this
## clock with the boats and decides whether Xochi has safe footing.
const PATROL_SECONDS := 2.30
const WARNING_SECONDS := .85
const DIVE_SECONDS := .76
const RECOVER_SECONDS := 2.10
const WARNING_AT := PATROL_SECONDS
const DIVE_AT := WARNING_AT + WARNING_SECONDS
const RECOVER_AT := DIVE_AT + DIVE_SECONDS
const CYCLE_SECONDS := RECOVER_AT + RECOVER_SECONDS
const PATROL_HEIGHT := 132.0
const HIT_RADII := Vector2(30, 23)
const PLAYER_CENTER := Vector2(0, -25)

var left_x := 0.0
var right_x := 0.0
var flight_y := 430.0
var phase := 0.0
var state: StringName = &"patrol"
var state_time := 0.0
var facing := -1.0
var _start_phase := 0.0
var _reverse := false
var draws_side_pose := true
var _art: Node2D

func configure(left: float, right: float, lowest_y: float, phase_seconds: float, reverse := false) -> void:
	left_x = minf(left, right)
	right_x = maxf(left, right)
	flight_y = lowest_y
	_start_phase = fposmod(phase_seconds, CYCLE_SECONDS)
	_reverse = reverse
	reset_flight()

func _ready() -> void:
	if draws_side_pose:
		_art = load("res://scripts/salta_crow_art.gd").new()
		add_child(_art)
	_update_flight()

func reset_flight() -> void:
	phase = _start_phase
	_update_flight()

func advance(delta: float) -> void:
	phase = fposmod(phase + maxf(0.0, delta), CYCLE_SECONDS)
	_update_flight()

func threatens(feet: Vector2) -> bool:
	if state != &"dive": return false
	# Stay generous around feathers and sword. Only the central body can catch
	# a player. Use local lane coordinates so the scene can move as a unit.
	var local_feet := to_local(feet)
	var lane_x := local_feet.x + position.x
	if lane_x < left_x or lane_x > right_x: return false
	var separation := (local_feet + PLAYER_CENTER) / HIT_RADII
	return separation.length_squared() <= 1.0

func _point(along: float, height: float) -> Vector2:
	# Normalized lane runs from the far (right) end toward the near end.
	return Vector2(lerpf(left_x, right_x, along if _reverse else 1.0 - along), height)

func _dive_point(along: float) -> Vector2:
	var high := flight_y - PATROL_HEIGHT
	var y := high - 15 * (1 - along) + (PATROL_HEIGHT + 7.5) * sin(PI * along)
	return _point(lerpf(.02, .98, along), y)

func _update_flight() -> void:
	var attack_facing := 1.0 if _reverse else -1.0
	var high := flight_y - PATROL_HEIGHT
	facing = attack_facing
	var pitch := 0.0
	if phase < WARNING_AT:
		state = &"patrol"
		state_time = phase
		var angle := state_time / PATROL_SECONDS * TAU
		position = _point(.50 - .36 * cos(angle), high - 13 * sin(angle))
		facing *= 1.0 if angle < PI else -1.0
	elif phase < DIVE_AT:
		state = &"warning"
		state_time = phase - WARNING_AT
		var windup := smoothstep(0, WARNING_SECONDS * .75, state_time)
		position = _point(lerpf(.14, .02, windup), high - 15 * windup)
	elif phase < RECOVER_AT:
		state = &"dive"
		state_time = phase - DIVE_AT
		var along := smoothstep(0, DIVE_SECONDS, state_time)
		position = _dive_point(along)
		pitch = facing * .14 * cos(along * PI)
	else:
		state = &"recover"
		state_time = phase - RECOVER_AT
		var t := state_time / RECOVER_SECONDS
		var return_progress := smoothstep(0, 1, t)
		position = _point(lerpf(.98, .14, return_progress), high - 36 * sin(PI * t))
		facing = -attack_facing
	if is_instance_valid(_art):
		_art.rotation = pitch
		_art.set_pose(state, facing)
	queue_redraw()

func _draw() -> void:
	if state != &"warning": return
	# Short blade glints trace the actual swoop. The growing flight line reads
	# against bright water while the bird winds up; the playfield stays clear
	# during the jump itself.
	var reveal := clampf(state_time / (WARNING_SECONDS * .48), 0, 1)
	for i in 8:
		var t := (float(i) + 1) / 9.0
		var opacity := clampf((reveal - t) * 5, 0, 1)
		if opacity <= 0: continue
		var at := _dive_point(t) - position
		var direction := (_dive_point(t + .012) - _dive_point(t - .012)).normalized()
		var half := 5.0 if i % 2 == 0 else 3.0
		draw_line(at - direction * half, at + direction * half, Color(.25, .14, .20, .7 * opacity), 4.8, true)
		draw_line(at - direction * half, at + direction * half, Color(1, .77, .50, .95 * opacity), 2.5, true)
