extends Node2D
## A baby from the rescue chapter and Rabbitbrije wait facing the crossing.
## Their pivots sit on the quay so a bend or a hop has a visible point of contact.

const BABY_ATLAS := preload("res://assets/xochi-salta.png")
const RABBIT_ART := preload("res://assets/companion/rabbitbrije.png")
var beat_seconds := 60.0 / 102.5
var song_accent := 40.38
const BABY_X := -28.0
const RABBIT_X := 35.0
const BABY_SCALE := 0.224
const RABBIT_SCALE := 0.112
const IDLE := 8
const REACH := 11

var music: AudioStreamPlayer
var dance_phase := 0.0
var _baby := Sprite2D.new()
var _rabbit := Sprite2D.new()
var _greeting := false
var _clock := 0.0
var _output_latency := 0.0


func _ready() -> void:
	_output_latency = AudioServer.get_output_latency()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_baby.name = "Baby"
	_baby.texture = BABY_ATLAS
	_baby.hframes = 4
	_baby.vframes = 3
	_baby.centered = false
	_baby.offset = Vector2(-134, -209)
	add_child(_baby)
	_rabbit.name = "Rabbitbrije"
	_rabbit.texture = RABBIT_ART
	_rabbit.centered = false
	_rabbit.offset = Vector2(-690, -498)
	add_child(_rabbit)
	_pose()


func greet() -> void:
	if not _greeting:
		_greeting = true
		_clock = 0.0


func reset_greeting() -> void:
	_greeting = false
	_clock = 0.0
	dance_phase = 0.0
	if is_node_ready():
		_pose()
		queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	_pose()
	if _greeting and _clock < beat_seconds * 2.0:
		queue_redraw()


func _pose() -> void:
	if not _greeting:
		var breath := sin(_clock * 2.8) * 0.014
		_baby.frame = IDLE
		_baby.position = Vector2(BABY_X, 0)
		_baby.rotation = -0.025 + breath
		_baby.scale = Vector2(-1.0, 1.0 + breath) * BABY_SCALE
		_rabbit.position = Vector2(RABBIT_X, 0)
		_rabbit.rotation = breath * 0.55
		_rabbit.scale = Vector2(-1.0, 1.0 - breath) * RABBIT_SCALE
		return

	var elapsed_beats := _clock / beat_seconds
	var beats := elapsed_beats
	if is_instance_valid(music) and music.playing:
		var audible := music.get_playback_position() + AudioServer.get_time_since_last_mix() - _output_latency
		beats = (audible - song_accent) / beat_seconds
	dance_phase = fposmod(beats, 2.0)
	# First the baby runs two little steps toward Xochi, then reaches up.
	var approach := clampf(elapsed_beats, 0.0, 1.0)
	var phase := fposmod(beats, 1.0)
	var bounce := sin(phase * PI) * smoothstep(0.0, 0.7, elapsed_beats)
	_baby.position = Vector2(BABY_X - 19.0 * smoothstep(0.0, 1.0, approach), -5.5 * bounce)
	_baby.frame = floori(approach * 8.0) % 8 if elapsed_beats < 1.0 else (REACH if posmod(floori(beats), 2) == 1 else IDLE)
	_baby.rotation = -0.055 * sin(beats * PI)
	_baby.scale = Vector2(-1.0, 0.96 + 0.08 * bounce) * BABY_SCALE

	# Rabbitbrije answers a half beat later, compressing briefly on each landing.
	var rabbit_phase := fposmod(beats - 0.5, 2.0)
	var airborne := clampf((rabbit_phase - 0.22) / 1.12, 0.0, 1.0)
	var step := smoothstep(0.5, 1.5, elapsed_beats)
	var hop := 4.0 * airborne * (1.0 - airborne) * step
	var squash := maxf(0.0, 1.0 - absf(rabbit_phase - 1.42) / 0.15) * step
	_rabbit.position = Vector2(RABBIT_X - 10.0 * step, -13.0 * hop)
	_rabbit.rotation = -0.075 * hop
	_rabbit.scale = Vector2(-1.0 - 0.07 * squash, 1.0 - 0.12 * squash) * RABBIT_SCALE


func _draw() -> void:
	var shade := Color(0.10, 0.15, 0.15, 0.30)
	draw_set_transform(Vector2(_baby.position.x, 0), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, 15.0, shade, true, -1.0, true)
	draw_set_transform(Vector2(_rabbit.position.x, 0), 0.0, Vector2(1.0, 0.17))
	draw_circle(Vector2.ZERO, 23.0, shade, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
