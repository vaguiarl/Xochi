extends Node2D
## Papalote Pícaro follows a returning gust. Its cane spar springs Xochi upward;
## its side tassel unfurls into the wind, then curls back out of the crossing.
const DRIFT_SECONDS := 2.40
const WARNING_SECONDS := .85
const SNARE_SECONDS := .92
const RECOVER_SECONDS := 1.65
const SNARE_AT := DRIFT_SECONDS + WARNING_SECONDS
const RECOVER_AT := SNARE_AT + SNARE_SECONDS
const CYCLE_SECONDS := RECOVER_AT + RECOVER_SECONDS
const SPAR_Y := -30.0
const HALF_SPAR := 42.0
const SAIL := preload("res://assets/companion/papalote-picaro.png")

var left_x := 0.0
var right_x := 0.0
var flight_y := 455.0
var phase := 0.0
var state: StringName = &"drift"
var state_time := 0.0
var _start_phase := 0.0
var _previous_position := Vector2.ZERO
var _previous_spring := 0.0
var _bounce_age := 10.0
var _bounce_armed := true

func configure(left: float, right: float, center_y: float, phase_seconds: float) -> void:
	left_x = minf(left, right)
	right_x = maxf(left, right)
	flight_y = center_y
	_start_phase = fposmod(phase_seconds, CYCLE_SECONDS)
	reset_flight()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func reset_flight() -> void:
	phase = _start_phase
	_bounce_age = 10.0
	_bounce_armed = true
	_previous_spring = 0
	_update_wind()
	_previous_position = position

func advance(delta: float) -> void:
	_previous_position = position
	_previous_spring = _spring_offset()
	var step := maxf(delta, 0)
	phase = fposmod(phase + step, CYCLE_SECONDS)
	_bounce_age += step
	_update_wind()

func _update_wind() -> void:
	var angle := phase / CYCLE_SECONDS * TAU
	# Wind carries the sail toward the right end as the left ribbon opens,
	# leaving room for the snare to unfurl even in a narrow boat gap.
	position = Vector2(lerpf(left_x, right_x, .5 - .27 * sin(angle)),
		flight_y + 10 * sin(angle * 2.0 + .4))
	if phase < DRIFT_SECONDS:
		state = &"drift"
		state_time = phase
	elif phase < SNARE_AT:
		state = &"warning"
		state_time = phase - DRIFT_SECONDS
	elif phase < RECOVER_AT:
		state = &"snare"
		state_time = phase - SNARE_AT
	else:
		state = &"recover"
		state_time = phase - RECOVER_AT
	queue_redraw()

func _spring_offset() -> float:
	return 8.0 * sin(_bounce_age * 19) * exp(-_bounce_age * 7)

func can_bounce(previous_feet: Vector2, feet: Vector2) -> bool:
	var after := to_local(feet)
	var before := to_local(previous_feet) + position - _previous_position
	var before_height := before.y - (SPAR_Y + _previous_spring)
	var after_height := after.y - (SPAR_Y + _spring_offset())
	# A ceiling can interrupt the lift. Rearm after she clears the spar in
	# height or sideways, so a low overhang cannot repeatedly bounce her.
	if not _bounce_armed:
		if minf(before_height, after_height) < -27 or absf(after.x) > HALF_SPAR + 13:
			_bounce_armed = true
		else: return false
	if _bounce_age < .42 or feet.y <= previous_feet.y:
		return false
	if before_height > 2 or after_height < -1 or after_height <= before_height: return false
	var crossing := clampf(-before_height / (after_height - before_height), 0, 1)
	return absf(lerpf(before.x, after.x, crossing)) <= HALF_SPAR + 5

func bounced() -> void:
	_bounce_armed = false
	_bounce_age = 0.0
	queue_redraw()

func _ribbon_reach() -> float:
	match state:
		&"warning": return 19 + 13 * smoothstep(0, WARNING_SECONDS, state_time)
		&"snare": return 32 + 39 * smoothstep(0, .16, state_time)
		&"recover": return lerpf(71, 19, smoothstep(0, .40, state_time))
	return 19

func _ribbon_point(u: float) -> Vector2:
	var flick := sin(state_time * 20.0 - u * 4.0) * 8 if state == &"warning" else 0.0
	var reach := _ribbon_reach()
	var sideways := minf(reach, maxf(8, position.x - left_x - 37.0))
	var x := -35.0 - sideways * u
	var y := -5.0 + (20 + .45 * (reach - sideways)) * u + sin(u * TAU * .86 - phase * TAU / CYCLE_SECONDS) * u * 8 + flick * u
	return Vector2(x, y)

func threatens(feet: Vector2) -> bool:
	if state != &"snare" or state_time < .10: return false
	var local := to_local(feet)
	var x_in_lane := position.x + local.x
	if x_in_lane < left_x or x_in_lane > right_x: return false
	# The ribbon alone can snare. The face, high spar and spaces between tails
	# remain safe. Use the same segments for rendering and contact.
	var torso := local + Vector2(0,-25)
	var previous := _ribbon_point(0)
	for i in range(1, 9):
		var next := _ribbon_point(i / 8.0)
		var closest := Geometry2D.get_closest_point_to_segment(torso, previous, next)
		if torso.distance_squared_to(closest) < 14.0 * 14.0: return true
		previous = next
	return false

func _draw() -> void:
	var ribbon := PackedVector2Array()
	for i in 9: ribbon.append(_ribbon_point(i / 8.0))
	var bright := state == &"warning" or state == &"snare"
	draw_polyline(ribbon, Color("62324c"), 7 if bright else 5.5, true)
	draw_polyline(ribbon, Color("e84b69") if bright else Color("cf7399"), 5.2 if bright else 3.6, true)
	draw_set_transform(Vector2(-1, -.6))
	draw_polyline(ribbon, Color("ffd785") if bright else Color("edb0c1"), 1.4, true)
	draw_set_transform(Vector2.ZERO)
	for i in [3, 6, 8]:
		var knot := ribbon[i]
		var tail_color := Color("ffd482") if bright else Color("dc80a3")
		draw_colored_polygon(PackedVector2Array([knot, knot+Vector2(-5,-5), knot+Vector2(2,-5)]), tail_color)
		draw_colored_polygon(PackedVector2Array([knot, knot+Vector2(5,6), knot+Vector2(-2,5)]), tail_color)

	# The illustrated crossbar runs across the top of the source at y=11.
	# Rotate about that spar: its visible ends stay within a pixel of contact.
	var painted := SAIL.get_size() * (94.0 / SAIL.get_width())
	var tilt := sin(phase * TAU / CYCLE_SECONDS) * .022
	draw_set_transform(Vector2(0, SPAR_Y + _spring_offset()), tilt)
	draw_texture_rect(SAIL, Rect2(-painted.x*.5, -11.0 * 94 / SAIL.get_width(),
		painted.x, painted.y), false)
	draw_set_transform(Vector2.ZERO)
