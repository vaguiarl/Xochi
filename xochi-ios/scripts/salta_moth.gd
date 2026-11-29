extends "res://scripts/salta_flying_foe.gd"
## Farolilla gathers pollen in her lantern belly, then releases one hollow ring.
## Brushing the ring gives Xochi a nudge. The moth herself can be stomped from above.

const GATHER_AT := 2.20
const PUFF_AT := 3.10
const PUFF_TIME := 0.85
const CYCLE := 5.60
const MAX_RADIUS := 72.0
const GOLD := Color("#ffce63")

var home: Vector2
var phase := 0.0
var state: StringName = &"hover"
var ring_radius := 0.0
var _start_phase := 0.0
var _puffed := false
var draws_side_pose := true
var _art: Node2D
var _gather := 0.0

func configure(center: Vector2, phase_seconds: float) -> void:
	home = center
	_start_phase = fposmod(phase_seconds, CYCLE)
	reset_flight()

func _ready() -> void:
	if draws_side_pose: ensure_side_pose()

func ensure_side_pose() -> void:
	if _art != null: return
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_art = load("res://scripts/salta_moth_art.gd").new()
	add_child(_art)
	_pose()

func reset_flight() -> void:
	phase = _start_phase
	_puffed = false
	_pose()
	super()

func advance(delta: float) -> void:
	if defeated: return
	previous_position = position
	phase += delta
	if phase >= CYCLE:
		phase = fposmod(phase, CYCLE)
		_puffed = false
	_pose()

func _pose() -> void:
	state = &"hover"
	ring_radius = 0.0
	# Settle in place before releasing pollen, so the ring has a stable center.
	var drift := cos(TAU * phase / GATHER_AT) - 1.0 if phase < GATHER_AT else 0.0
	position = home + Vector2(drift * 15.0, -drift * 8.0)
	if phase >= PUFF_AT and phase < PUFF_AT + PUFF_TIME:
		state = &"puff"
		ring_radius = lerpf(12.0, MAX_RADIUS, (phase - PUFF_AT) / PUFF_TIME)
	elif phase >= GATHER_AT and phase < PUFF_AT:
		state = &"gather"
	_gather = (phase - GATHER_AT) / (PUFF_AT - GATHER_AT) if state == &"gather" else 0.0
	if _art != null:
		_art.set_pose(phase, _gather)
		queue_redraw()

func puff_reaches(feet: Vector2) -> bool:
	if defeated or _puffed or state != &"puff": return false
	var distance := global_position.distance_to(feet + Vector2(0, -25))
	return absf(distance - ring_radius) <= 12.0

func brush(feet: Vector2) -> float:
	_puffed = true
	return -1.0 if feet.x < global_position.x else 1.0

func _draw() -> void:
	if _gather > 0.0:
		draw_circle(Vector2.ZERO, 13 + 7 * _gather, Color(1,.71,.23, .12 + _gather * .13), true, -1, true)
		for i in 8:
			var at := Vector2.from_angle(i * TAU / 8 + phase) * lerpf(43.0, 16.0, _gather)
			draw_circle(at, 2.8, GOLD, true, -1, true)
	if state == &"puff":
		var fade := 1.0 - smoothstep(MAX_RADIUS - 12, MAX_RADIUS, ring_radius)
		draw_arc(Vector2.ZERO, ring_radius, 0, TAU, 48, Color(1,.79,.39,.60 * fade), 2.0, true)
		for i in 16:
			var at := Vector2.from_angle(i * TAU / 16 + .2) * ring_radius
			draw_circle(at, 3.4, Color(1,.66,.24,fade), true, -1, true)
