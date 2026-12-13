extends Node2D
## A single pass over a gap, timed from the takeoff ledge. The player can
## read the same line on every attempt, even when retrying halfway up.
const Flyer := preload("res://scripts/salta_flying_foe.gd")
const Crow := preload("res://scripts/salta_crow.gd")
const Skull := preload("res://scripts/salta_calabrija.gd")

var foe: Flyer
var ledge: int
var skull: bool
var age := -1.0
var rate := 1.0
var _exit := -1.0
var _direction := 1.0
var _origin := Vector2.ZERO
var _end: Node2D
var _out := Vector2.ZERO
var _perch_y := 0.0
var _chasing := false

func configure(index: int, start: Vector2, end: Node2D, is_skull: bool, speed: float) -> void:
	ledge = index
	skull = is_skull
	rate = speed
	_origin = start
	_direction = signf(end.position.x - start.x)
	_end = end
	if skull:
		var mask := Skull.new()
		mask.configure(Vector2(end.position.x - 60 * _direction, start.y - 153), 0, Skull.TELL_AT, -_direction)
		foe = mask
	else:
		var bird := Crow.new()
		# The extended warning arc crosses above the player's approach.
		_chasing = index == 14
		var far := start.x + _direction * (380 if _chasing else 347)
		var near := start.x - _direction * 18
		bird.shortcut = _chasing
		var depth := 103 if _chasing else (111 if index == 10 else 134)
		bird.configure(near, far, start.y - depth, Crow.WARNING_AT, (_direction < 0) != _chasing)
		foe = bird
	_perch_y = foe.position.y
	add_child(foe)
	z_index = 3
	reset(0)

func reset(checkpoint: int) -> void:
	age = -1.0
	_exit = -1.0
	foe.reset_flight()
	foe.modulate = Color.WHITE
	visible = false
	process_mode = PROCESS_MODE_DISABLED
	if ledge < checkpoint: foe.defeat()

func _leave() -> void:
	_exit = 0.0
	_out = foe.position

func _perch_x() -> float:
	# Leave room for a second tap even at the near end of the boat's drift.
	return _origin.x + _direction * maxf(270, absf(_end.position.x - _origin.x))

func advance(delta: float, tier: int, clock: float, spring_to: int) -> void:
	if foe.defeated: return
	if age < 0:
		if tier < ledge - 1 and spring_to != ledge: return
		visible = true
		process_mode = PROCESS_MODE_INHERIT
		if tier < ledge:
			# The foe is in view a landing early, before the clock starts.
			foe.position.y = _perch_y + 4 * sin(clock * 5)
			if skull: foe.position.x = _perch_x()
			foe.previous_position = foe.position
			return
		age = 0.0
	if _exit < 0 and tier > ledge: _leave()
	if _exit >= 0:
		_exit += delta
		foe.position = _out + Vector2((_direction if skull or _chasing else -_direction) * 480, -180) * _exit
		foe.modulate.a = 1 - smoothstep(0, .34, _exit)
		if _exit >= .34:
			visible = false
			foe.defeat()
			process_mode = PROCESS_MODE_DISABLED
		return
	age += delta
	if skull:
		var mask := foe as Skull
		mask.advance(delta * rate)
		# Loop out over the gap and back to the moving landing, presenting
		# the brim to a falling player as the sombrero comes back up.
		var t := clampf(inverse_lerp(Skull.SWOOP_AT, Skull.RECOVER_AT, mask.phase), 0, 1)
		mask.position.x = lerpf(_perch_x(), _end.position.x, smoothstep(.45, 1, t)) - _direction * 51 * pow(sin(PI * t), 2)
		# The low point must last through the airborne kick. A sharp
		# upstroke here used to hit Xochi's feet as she reached the apex.
		mask.position.y -= 14 * smoothstep(.8, 1, t)
		if mask.phase >= Skull.RECOVER_AT + 1.22: _leave()
	else:
		var bird := foe as Crow
		bird.advance(delta * rate)
		if bird.phase >= Crow.RECOVER_AT: _leave()

func attacking() -> bool:
	return not foe.defeated and _exit < 0

func can_pass_below() -> bool:
	return skull and age >= .86

func contact(previous: Vector2, feet: Vector2, falling: bool) -> Flyer.Contact:
	if age < 0 or _exit >= 0: return Flyer.Contact.NONE
	# The painted sombrero extends beyond the face. Count its brim only
	# when both Xochi and her feet relative to the brim cross downward.
	if skull and falling and feet.y > previous.y:
		var a := previous - foe.previous_position
		var b := feet - foe.position
		if a.y <= Flyer.TOP and b.y >= Flyer.TOP and b.y > a.y:
			var x := lerpf(a.x, b.x, inverse_lerp(a.y, b.y, Flyer.TOP))
			if absf(x) <= 39: return Flyer.Contact.STOMP
	return foe.contact(previous, feet, falling)

func stomp() -> void:
	foe.defeat()
	hide()
	process_mode = PROCESS_MODE_DISABLED
