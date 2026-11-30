extends "res://scripts/salta_flying_foe.gd"
## Calabrija dips her sombrero twice, sweeps a single gap, then drifts back
## grinning. In the fiesta her marigold garland marks a harmless dance partner.
const PORTRAIT := preload("res://assets/calabrija-sombrero.webp")
const WIDTH := 81.0
const FRAME_WIDTH := 256.0
const TELL_AT := .8
const SWOOP_AT := 1.7
const RECOVER_AT := 2.4
const CYCLE := 4.0

var home: Vector2
var home_lane := 0.0
var direction := 1.0
var phase := 0.0
var state: StringName = &"hover"
var brim_tilt := 0.0
var stretch := Vector2.ONE
var ink := Color.WHITE
var encore := false:
	set(value):
		encore = value
		_pose()
		previous_position = position
var _opening_phase := 0.0
var _face := Sprite2D.new()

func configure(center: Vector2, lane: float, opening: float, toward: float) -> void:
	home = center
	home_lane = lane
	direction = -1.0 if toward < 0 else 1.0
	_opening_phase = fposmod(opening, CYCLE)
	reset_flight()

func _init() -> void:
	_face.texture = PORTRAIT
	_face.hframes = 2
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_face)

func reset_flight() -> void:
	phase = _opening_phase
	_pose()
	super()

func advance(delta: float) -> void:
	if defeated: return
	previous_position = position
	phase = fposmod(phase + delta, CYCLE)
	_pose()

func _pose() -> void:
	var x := -60.0
	var y := -28.0
	var tilt := 0.0
	var squash := 0.0
	ink = Color.WHITE
	if encore:
		state = &"encore"
		x = 13.0 * sin(TAU * phase / CYCLE)
		y = -9.0 * cos(TAU * phase / 2.0)
		tilt = .17 * sin(TAU * phase / 2.0)
	elif phase < TELL_AT:
		state = &"hover"
		y -= 5.0 * sin(PI * phase / TELL_AT)
		tilt = .07 * sin(TAU * phase / TELL_AT)
	elif phase < SWOOP_AT:
		state = &"tell"
		var t := (phase - TELL_AT) / (SWOOP_AT - TELL_AT)
		# Two accented nods over the launch spot. The lane stays fixed.
		var nod := pow(sin(TAU * t), 2.0)
		y += 8.0 * nod
		tilt = -.42 * nod
		squash = .13 * nod
		ink = Color.WHITE.lerp(Color(1.0, .74, .42), nod)
	elif phase < RECOVER_AT:
		state = &"swoop"
		var t := (phase - SWOOP_AT) / (RECOVER_AT - SWOOP_AT)
		var arc := sin(PI * t)
		x = lerpf(-60.0, 60.0, smoothstep(0.0, 1.0, t))
		y += 48.0 * arc
		tilt = .35 * arc
		squash = -.09 * arc
	else:
		state = &"recover"
		var t := (phase - RECOVER_AT) / (CYCLE - RECOVER_AT)
		x = lerpf(60.0, -60.0, smoothstep(.15, 1.0, t))
		y -= 9.0 * sin(PI * t)
		tilt = .34 * sin(TAU * t) * (1.0 - t)
	position = home + Vector2(direction * x, y)
	brim_tilt = direction * tilt
	stretch = Vector2(1.0 + squash, 1.0 - squash)
	_face.frame = int(encore)
	_face.flip_h = direction < 0
	_face.rotation = brim_tilt
	_face.scale = stretch * (WIDTH / FRAME_WIDTH)
	_face.modulate = ink

func contact(previous_feet: Vector2, feet: Vector2, falling: bool) -> Contact:
	var result := super(previous_feet, feet, falling)
	return Contact.NONE if encore and result == Contact.HIT else result
