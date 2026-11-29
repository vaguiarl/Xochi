extends Node2D
## A frightened reflection repeats a visible phrase. Shelter is always safe.
## Bring back each knot by landing on the marigold after the phrase.

signal cue(id: StringName)
signal released(count: int)
signal echo_launched

const Reflection := preload("res://scripts/boss.gd")
const Runner := preload("res://scripts/salta_player.gd")
const FLOWERS := [Vector2(1068,427), Vector2(1446,359), Vector2(1434,332)]
const LEFT_EDGES := [951.0,1325.0,1325.0]
const RIGHT_EDGES := [1167.0,1552.0,1552.0]
const GATE := Vector2(1846,544)
const GOLD := Color("#ffd46b")
const ROSE := Color("#f4a5c8")
const INK := Color("#392947")
const WARNING := 0.92
const SWEEP := 0.88
const PLUNGE := 0.79
const OPEN_WINDOWS := [2.45, 2.05, 1.82]
const REST := 0.43
const ECHO_BANKS := Vector2(1378.0, 1502.0)
const ECHO_TRAVEL := 1.15
const ECHO_WINDOW := 1.70

var knots := 0
var state: StringName = &"waiting"
var pattern: StringName = &"sweep"
var elapsed := 0.0
var shadow := Reflection.new()
var gate_shape := CollisionShape2D.new()
var _clock := 0.0
var _last_feet := Vector2.ZERO
var _plunge_x := 0.0
var _gate_reminded := false
var _last_flower := Vector2.ZERO
var _release_age := 1.0
var _next_echo_right := false
var _echo_right := false


func _ready() -> void:
	shadow.character_texture = preload("res://assets/xochi.png")
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://scripts/espejo_silver.gdshader")
	shadow.material = glass
	shadow.set_physics_process(false)
	add_child(shadow)
	var barrier := StaticBody2D.new()
	barrier.name = "MirrorGate"
	barrier.position = GATE
	add_child(barrier)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16,1190)
	gate_shape.shape = shape
	gate_shape.position = Vector2(0,-586)
	barrier.add_child(gate_shape)
	reset_duel()


func reset_duel() -> void:
	knots = 0
	_clock = 0.0
	_release_age = 1.0
	_gate_reminded = false
	_next_echo_right = false
	_echo_right = false
	gate_shape.set_deferred("disabled", false)
	resume_from_shelter()


func resume_from_shelter() -> void:
	if knots == 3:
		return
	_enter(&"waiting")
	shadow.hp = 3 - knots
	shadow.facing = -1
	shadow.position = flower_position() + Vector2(0, 99)
	shadow.home = Vector2(shadow.position.x, 572)
	shadow.state = "idle"
	shadow.queue_redraw()
	queue_redraw()


func _enter(value: StringName) -> void:
	state = value
	elapsed = 0.0


func _warn(kind: StringName, player: CharacterBody2D) -> void:
	pattern = kind
	if knots == 2 and kind == &"sweep":
		_echo_right = _next_echo_right
		_next_echo_right = not _next_echo_right
	_plunge_x = clampf(player.position.x + player.velocity.x * 0.17, FLOWERS[knots].x - 61.0, FLOWERS[knots].x + 61.0)
	_enter(&"warning")
	cue.emit(&"pair" if knots == 2 and kind == &"sweep" else kind)


func _opened() -> void:
	_enter(&"open")
	cue.emit([&"flower", &"high", &"echo"][knots])


func _petal_arc(t: float) -> Vector2:
	var start_x := ECHO_BANKS.y if _echo_right else ECHO_BANKS.x
	var end_x := ECHO_BANKS.x if _echo_right else ECHO_BANKS.y
	return Vector2(lerpf(start_x, end_x, t), FLOWERS[2].y + 10.0*t - sin(PI*t)*31.0)


func flower_position() -> Vector2:
	if knots == 3:
		return _last_flower
	if knots < 2:
		return FLOWERS[knots]
	return _petal_arc(smoothstep(0, ECHO_TRAVEL, elapsed) if state == &"chase" else 0.0)


func _landed_on_flower(previous: Vector2, feet: Vector2, before: Vector2, now: Vector2) -> bool:
	var from_height := previous.y - before.y
	var to_height := feet.y - now.y
	if feet.y <= previous.y or from_height > 1.0 or to_height < 0 or to_height <= from_height:
		return false
	var t := clampf(-from_height / (to_height - from_height), 0, 1)
	return absf(lerpf(previous.x - before.x, feet.x - now.x, t)) <= 31.0


func advance(delta: float, player: Runner, checkpoint: int, over_water: bool) -> bool:
	var before_flower := flower_position()
	_clock += delta
	elapsed += delta
	_release_age += delta
	var feet := player.position
	var previous := _last_feet
	_last_feet = feet
	if knots == 3:
		shadow.visual_time = _clock
		shadow.queue_redraw()
		queue_redraw()
		return false
	var flower := flower_position()
	var near_arena := absf(feet.x - flower.x) < 430.0
	if state == &"waiting":
		var ready_for_phrase := checkpoint >= (2 if knots == 2 else 1) and near_arena
		if ready_for_phrase and elapsed >= REST:
			_warn(&"plunge" if knots == 1 else &"sweep", player)
	elif state == &"warning" and elapsed >= WARNING:
		_enter(&"attack")
	elif state == &"attack" and elapsed >= (SWEEP if pattern == &"sweep" else PLUNGE):
		if knots == 2 and pattern == &"sweep":
			_warn(&"plunge", player)
		else:
			_opened()
	elif state == &"open" or state == &"chase":
		var chasing := state == &"chase"
		if player.velocity.y > 0.0 and (not chasing or elapsed > 0.25):
			if _landed_on_flower(previous, feet, before_flower, flower):
				if knots == 2 and not chasing:
					_enter(&"chase")
					echo_launched.emit()
					queue_redraw()
					return false
				_release_flower(flower)
				return false
		if elapsed >= (ECHO_WINDOW if chasing else OPEN_WINDOWS[knots]) or (chasing and player.is_on_floor()):
			_enter(&"waiting")
	if feet.x > GATE.x - 55 and not _gate_reminded:
		_gate_reminded = true
		cue.emit(&"locked")
	elif feet.x < GATE.x - 150:
		_gate_reminded = false

	var resting := flower + Vector2(0, 99)
	var from := Vector2(RIGHT_EDGES[knots] + 4, 504) if pattern == &"sweep" else Vector2(_plunge_x, 288)
	var to := Vector2(LEFT_EDGES[knots] - 3, 486) if pattern == &"sweep" else Vector2(_plunge_x, 548)
	match state:
		&"waiting":
			shadow.position = resting + Vector2(0,sin(_clock*3)*3)
		&"warning":
			shadow.position = resting.lerp(from, smoothstep(0.0,0.28,elapsed))
		&"attack":
			var t := clampf(elapsed / (SWEEP if pattern == &"sweep" else PLUNGE),0.0,1.0)
			if pattern == &"sweep":
				shadow.position = from.lerp(to, t)
				shadow.position.y -= sin(t*PI)*28
			else:
				shadow.position = from.lerp(to, smoothstep(0,1,t))
		&"open":
			shadow.position = to.lerp(resting, smoothstep(0.0,0.18,elapsed))
		&"chase":
			shadow.position = resting
	shadow.state = "exposed" if state == &"open" or state == &"chase" else "idle"
	shadow.facing = -1 if shadow.position.x > feet.x else 1
	shadow.home = Vector2(shadow.position.x, 572)
	shadow.visual_time = _clock
	shadow.queue_redraw()
	queue_redraw()
	return state == &"attack" and player.invulnerable <= 0 and over_water and (feet + Vector2(0,-27)).distance_to(shadow.position + Vector2(0,-33)) < 36.0


func _release_flower(flower: Vector2) -> void:
	_last_flower = flower
	_release_age = 0.0
	knots += 1
	shadow.hp = 3 - knots
	_gate_reminded = false
	if knots == 3:
		_enter(&"free")
		shadow.state = "defeated"
		shadow.position = Vector2(GATE.x + 60, 518)
		gate_shape.set_deferred("disabled", true)
	else:
		resume_from_shelter()
	released.emit(knots)
	shadow.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if knots < 3:
		var flower := flower_position()
		if state == &"warning":
			var blink := 0.45 + 0.45 * absf(sin(elapsed * 10))
			var marker := Color(1.0,0.67,0.79,blink)
			if pattern == &"sweep":
				var a := Vector2(RIGHT_EDGES[knots],465)
				var b := Vector2(LEFT_EDGES[knots],450)
				draw_dashed_line(a,b,marker,3,11,true)
				for i in 3:
					var tip := b.lerp(a,0.18+i*.24)
					draw_polyline(PackedVector2Array([tip+Vector2(8,-6),tip,tip+Vector2(8,6)]),ROSE,2.4,true)
			else:
				draw_dashed_line(Vector2(_plunge_x,264),Vector2(_plunge_x,544),marker,3.0,10,true)
				draw_set_transform(Vector2(_plunge_x,550),0,Vector2(1,.27))
				draw_arc(Vector2.ZERO,24+10*blink,0,TAU,36,marker,4.3,true)
				draw_set_transform(Vector2.ZERO)
		elif state == &"open" or state == &"chase":
			if knots == 2:
				# Buds preview the complete passing arc, including its destination,
				# before the player commits. The same curve drives collision.
				for i in range(1, 11):
					var bud := _petal_arc(i / 10.0)
					draw_circle(bud, 2.8, Color("#543752"), true, -1, true)
					draw_circle(bud+Vector2(0,-1), 2.0, GOLD, true, -1, true)
				var end := _petal_arc(1.0)
				draw_arc(end, 10.0, 0, TAU, 22, Color("#ffe5ac"), 2, true)
				var direction := -1.0 if _echo_right else 1.0
				var tip := _petal_arc(.67)
				draw_polyline(PackedVector2Array([tip+Vector2(-direction*7,-6),tip,tip+Vector2(-direction*7,6)]),GOLD,2.5,true)
			draw_arc(flower + Vector2(0,3),34,-PI,0,40,Color(1,0.86,0.57,0.52),2,true)
			for side in [-1.0,1.0]:
				draw_colored_polygon(PackedVector2Array([flower+Vector2(side*32,2),
					flower+Vector2(side*16,13),flower+Vector2(0,15),flower+Vector2(side*7,5)]),Color("#387361"))
			draw_line(flower+Vector2(-28,1),flower+Vector2(28,1),GOLD,3.5,true)
			for bed in [-15.0,0.0,15.0]:
				var center := flower + Vector2(bed, 2.0)
				for petal in 6:
					var p := center + Vector2.from_angle(petal * TAU/6.0)*5.0
					draw_circle(p,5.2,Color("#ff9636"),true,-1,true)
				draw_circle(center,4.3,GOLD,true,-1,true)
	if _release_age < .52:
		var t := _release_age/.52
		for i in 9:
			var pos := _last_flower + Vector2.from_angle(i*TAU/9.0-PI/2)*(6+45*t) + Vector2(0,16*t*t)
			draw_circle(pos,3.3*(1-t),GOLD,true,-1,true)
	# The reflection holds the last quay shut until the three flowers return.
	# One physical barrier on solid ground lets the player turn back safely.
	var top := GATE + Vector2(0,-145)
	draw_line(GATE + Vector2(9,2), top+Vector2(9,0), INK, 7,true)
	draw_line(top+Vector2(9,0), top+Vector2(-21,0), INK, 6,true)
	for i in 3:
		var lantern := top + Vector2(-21+i*13,0)
		draw_circle(lantern,5.0,GOLD if i<knots else Color("#957ca0"),true,-1,true)
	if knots < 3:
		draw_line(GATE, Vector2(GATE.x,-10), Color(.82,.64,.99,.20),11,true)
		for i in 11:
			var h := -13 - 25*i
			draw_arc(GATE+Vector2(0,h),7.0,0,TAU,18,Color(.88,.75,1,.46),2,true)
