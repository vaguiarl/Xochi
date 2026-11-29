extends Node2D
## Each column contains one performer's three registered, full-body poses.
enum Role { TRUMPET, VIOLIN, BASS, DANCER, FLORIST }
const BAND := preload("res://assets/mariachi.webp")
const NEIGHBORS := preload("res://assets/chinampa-friends.webp")
const PETALS := [Color("#ffb823"), Color("#ff851e"), Color("#ffda64")]
var role: Role
var portrait := Sprite2D.new()
var height_scale := 0.48
var facing := 1.0
var offset_beats := 0.0
var response_age := 3.0
var throwing := false

func prepare(part: Role, height: float, face_right: bool, phase: float) -> void:
	role = part
	height_scale = height / 200.0
	facing = 1.0 if face_right else -1.0
	offset_beats = phase
	z_index = -1
	portrait.texture = BAND if role <= Role.BASS else NEIGHBORS
	portrait.hframes = 3 if role <= Role.BASS else 2
	portrait.vframes = 3
	portrait.centered = false
	portrait.offset = Vector2(-128,-244)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(portrait)
	pose(0.0, 0.0, false)

func salute() -> void:
	response_age = 0.0
	throwing = role == Role.FLORIST

func settle() -> void:
	response_age = 3.0
	throwing = false
	queue_redraw()

func pose(beats: float, delta: float, near_xochi: bool) -> void:
	var previously_throwing := throwing
	response_age += delta
	if response_age >= 1.18: throwing = false
	if previously_throwing or throwing: queue_redraw()
	var beat := beats + offset_beats
	var swing := sin(beat * PI)
	var accent := maxf(0.0, 1.0 - response_age / 1.15)
	var row := 0
	var step_x := 0.0
	var lift := 0.0
	var tilt := swing * 0.018
	match role:
		Role.TRUMPET:
			# Players take a breath before lifting the bell into the next phrase.
			var bar := fposmod(beat, 8.0)
			row = 2 if bar >= 6.0 or accent > .25 else (1 if bar >= 2.0 else 0)
		Role.VIOLIN:
			var stroke := fposmod(beat, 2.0)
			row = 1 if stroke < 0.85 else 0
			if accent > .25 or fposmod(beat,8) > 6.0: row = 2
			tilt = swing * .034
		Role.BASS:
			row = 0 if fposmod(beat,1.0) < .28 else 1
			if accent > .25 or fposmod(beat,4.0) > 3.35: row = 2
		Role.DANCER:
			row = [0,1,0,2][posmod(floori(beat),4)]
			step_x = 6.0 * swing
			lift = 3.8 * absf(swing)
			if accent > .2: lift += sin(response_age * PI / 1.15) * 6.0
			tilt = -.053 * swing
		Role.FLORIST:
			row = 2 if throwing else (1 if near_xochi else 0)
			tilt = swing * .009
	var col := int(role) if role <= Role.BASS else int(role) - int(Role.DANCER)
	portrait.frame = row * portrait.hframes + col
	portrait.position = Vector2(step_x, -lift)
	portrait.rotation = facing * tilt
	var tap := .014 * sin(beat * TAU)
	portrait.scale = Vector2(height_scale * facing * (1.0 - tap * .45), height_scale * (1.0 + tap))

func _draw() -> void:
	if not throwing: return
	# Petals leave the vendor's raised hand and float down behind the deck.
	for i in 12:
		var t := response_age - float(i % 4) * .037
		if t < 0: continue
		var origin := Vector2(42 * facing, -153) * height_scale
		var flight := Vector2(facing * (34.0 + i * 4.0) * t, (-64.0 - (i * 17) % 39) * t + 100.0*t*t)
		var point := origin + flight + Vector2(sin(t*8+i)*3.4,0)
		var color: Color = PETALS[i % PETALS.size()]
		color.a = clampf((1.18 - response_age) * 3.0, 0.0, 1.0)
		draw_set_transform(point, t*4 + i, Vector2(1,.58))
		draw_circle(Vector2.ZERO, 2.8 + (i % 2), color, true, -1, true)
	draw_set_transform(Vector2.ZERO)
