extends "res://scripts/salta_flying_foe.gd"
## A crow watches visible movement, picks a line, then follows through even
## when Xochi changes her mind. The painted flight and its helmet stay physical.
signal shortcut_changed(enabled: bool)

const PATROL_SECONDS := 2.30
const WARNING_SECONDS := .85
const DIVE_SECONDS := .76
const RECOVER_SECONDS := 2.10
const WARNING_AT := PATROL_SECONDS
const DIVE_AT := WARNING_AT + WARNING_SECONDS
const RECOVER_AT := DIVE_AT + DIVE_SECONDS
const CYCLE_SECONDS := RECOVER_AT + RECOVER_SECONDS
const PATROL_HEIGHT := 132.0

const NOTICE_RANGE := 440.0
const WATCH_SECONDS := .30
const LANE_LEAD_SECONDS := .24
const FOOLED_SECONDS := .65

# The flight clock supplies the authored vertical arcs. The decision clock
# supplies lateral movement and the gesture that advertises the next pass.
var home_lane := 0.0
var lane_offset := 0.0
var target_lane := 0.0
var tactic: StringName = &""
var pose: StringName = &"patrol"
var pose_time := 0.0
var _decision: StringName = &""
var _decision_time := 0.0
var _entry_offset := 0.0
var _first_heading := 0.0
var _read_x := 0.0
var _approach_direction := 1.0
var _passed := false
var project_warning := false
var _lead_along := 0.0
var _windup_from := Vector2.ZERO

var left_x := 0.0
var right_x := 0.0
var flight_y := 430.0
var phase := 0.0
var state: StringName = &"patrol"
var state_time := 0.0
var facing := -1.0
var _start_phase := 0.0
var _reverse := false
var shortcut := false:
	set(value):
		if shortcut == value: return
		shortcut = value
		if is_instance_valid(_art): _art.set_shortcut(value)
		shortcut_changed.emit(value)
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
	if draws_side_pose: ensure_side_pose()

func ensure_side_pose() -> void:
	if _art != null: return
	_art = load("res://scripts/salta_crow_art.gd").new()
	_art.set_shortcut(shortcut)
	add_child(_art)
	_update_flight()

func reset_flight() -> void:
	phase = _start_phase
	lane_offset = 0.0
	target_lane = home_lane
	_lead_along = 0.0
	tactic = &""
	_passed = false
	_enter_decision(&"")
	_update_flight()
	super()

func _enter_decision(next: StringName) -> void:
	_decision = next
	_decision_time = 0.0

# Sample Xochi's body in world coordinates; a camera cut or a second finger
# cannot give the bird privileged information about the next thumb gesture.
func observe(delta: float, x: float, lane: float, lane_speed: float, running_speed: float, airborne: bool) -> void:
	if defeated: return
	var middle := (left_x + right_x) * .5
	var gap := middle - x
	_decision_time += delta
	_read_x = x
	var near := absf(gap) <= NOTICE_RANGE
	if not near or (_decision == &"" and absf(gap) > 110 and gap * running_speed > 0):
		_passed = false
	elif _decision != &"" and gap * _approach_direction < -65:
		_passed = true
	match _decision:
		&"":
			if state == &"patrol" or state == &"recover":
				lane_offset = move_toward(lane_offset, 0.0, delta * 95.0)
			target_lane = home_lane + lane_offset
			if near and not _passed and gap * running_speed >= 0 and (shortcut or state == &"patrol"):
				_approach_direction = -1.0 if gap < 0 else 1.0
				_first_heading = lane_speed
				_enter_decision(&"watch")
		&"watch":
			if not near or _passed:
				_enter_decision(&"")
				return
			# Gold crows keep time with the canal's swoop. A jade crow offers
			# its helmet as soon as a runner approaches its shortcut.
			if absf(_first_heading) <= 55 and absf(lane_speed) > 55:
				_first_heading = lane_speed
			var ready := shortcut or (state == &"patrol" and phase + delta >= WARNING_AT)
			if ready and _decision_time >= WATCH_SECONDS:
				_commit_line(x, lane, lane_speed, running_speed, airborne)
			elif not shortcut and state != &"patrol":
				_enter_decision(&"")
		&"warning", &"bait":
			var glide := smoothstep(0.0, .55, _decision_time)
			lane_offset = lerpf(_entry_offset, target_lane - home_lane, glide)
			if _decision == &"bait":
				# A little sidestep in the opposite direction before presenting
				# the helmet. It ends exactly on the line that was advertised.
				var sign_to_runner := signf(target_lane - home_lane)
				if is_zero_approx(sign_to_runner): sign_to_runner = 1.0 if _reverse else -1.0
				lane_offset -= sign_to_runner * 14.0 * sin(PI * glide)
			if _decision_time >= WARNING_SECONDS: _enter_decision(&"dive")
		&"dive":
			var slipped_past := absf(lane - target_lane) > 65.0 and absf(gap) < 90.0
			if _passed or slipped_past or _decision_time >= DIVE_SECONDS:
				if _passed or slipped_past or absf(lane - target_lane) > 48.0:
					_enter_decision(&"fooled")
				else:
					_enter_decision(&"")
		&"fooled":
			if _decision_time >= FOOLED_SECONDS:
				_enter_decision(&"")
				target_lane = home_lane + lane_offset

func _commit_line(x: float, lane: float, lane_speed: float, running_speed: float, airborne: bool) -> void:
	var reversed := absf(_first_heading) > 55 and _first_heading * lane_speed < -1800
	var coast := absf(running_speed) < 45 or absf(lane - home_lane) > 75
	var lining_up := absf(lane - home_lane) < 22.0 and absf(lane_speed) < 50.0
	tactic = &"bait" if reversed or coast or (shortcut and (airborne or lining_up)) else &"intercept"
	var reach := 38.0 if shortcut else 64.0
	var lead := lane_speed * LANE_LEAD_SECONDS
	# A feint stops partway toward the runner. A dash leads the
	# observed heading. Steering after this point can fool either.
	var offered := (lane - home_lane) * .52 if tactic == &"bait" else lane - home_lane + lead
	target_lane = home_lane + clampf(offered, -reach, reach)
	var middle := (left_x + right_x) * .5
	var predicted_x := x + running_speed * (WARNING_SECONDS + DIVE_SECONDS * .5)
	var longitudinal := clampf((predicted_x - middle) / maxf(right_x - left_x, 1.0), -.12, .12)
	_lead_along = longitudinal * (1.0 if _reverse else -1.0) if tactic == &"intercept" else 0.0
	_entry_offset = lane_offset
	if shortcut and tactic == &"intercept":
		# Brake from the actual patrol position into the opening of
		# the advertised arc. Its dive now starts on this read.
		_windup_from = position
		phase = WARNING_AT
	_enter_decision(&"bait" if tactic == &"bait" else &"warning")

func advance(delta: float) -> void:
	if defeated: return
	previous_position = position
	phase = fposmod(phase + maxf(0.0, delta), CYCLE_SECONDS)
	_update_flight()

func _point(along: float, height: float) -> Vector2:
	# Normalized lane runs from the far (right) end toward the near end.
	return Vector2(lerpf(left_x, right_x, along if _reverse else 1.0 - along), height)

func _dive_point(along: float) -> Vector2:
	var high := flight_y - PATROL_HEIGHT
	var y := high - 15 * (1 - along) + (PATROL_HEIGHT + 7.5) * sin(PI * along)
	return _point(lerpf(.02, .98, along + _lead_along * sin(PI * along)), y)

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
		var start := _windup_from if shortcut and _decision == &"warning" else _point(.14, high)
		position = start.lerp(_dive_point(0.0), windup)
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
	pose = state if _decision == &"" else _decision
	pose_time = state_time if _decision == &"" else _decision_time
	if _decision == &"bait" and not shortcut and pose_time > .24:
		pose = &"warning"
	if _decision == &"dive":
		if shortcut and tactic == &"bait":
			# Keep presenting a genuine landing through the runner's jump.
			pose = &"bait"
			pose_time += WARNING_SECONDS
		else:
			pose = state
			pose_time = state_time
	if pose == &"watch" or pose == &"fooled" or pose == &"bait":
		var look := signf(_read_x - position.x)
		if not is_zero_approx(look): facing = look
	if is_instance_valid(_art):
		_art.rotation = pitch
		_art.set_pose(pose, facing, pose_time)
	queue_redraw()

func _draw() -> void:
	if not project_warning: draw_warning(self)

func draw_warning(canvas: Node2D) -> void:
	if pose != &"warning": return
	# Short blade glints trace the actual swoop. The growing flight line reads
	# against bright water while the bird winds up; the playfield stays clear
	# during the jump itself.
	var reveal := clampf(pose_time / (WARNING_SECONDS * .48), 0, 1)
	for i in 8:
		var t := (float(i) + 1) / 9.0
		var opacity := clampf((reveal - t) * 5, 0, 1)
		if opacity <= 0: continue
		var at := _dive_point(t) - position
		var direction := (_dive_point(t + .012) - _dive_point(t - .012)).normalized()
		var half := 5.0 if i % 2 == 0 else 3.0
		canvas.draw_line(at - direction * half, at + direction * half, Color(.25, .14, .20, .7 * opacity), 4.8, true)
		canvas.draw_line(at - direction * half, at + direction * half, Color(1, .77, .50, .95 * opacity), 2.5, true)
