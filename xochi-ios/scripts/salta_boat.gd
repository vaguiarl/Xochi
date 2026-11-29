extends "res://scripts/trajinera.gd"
## The deck follows the gunwale in the painting. A second one-way ledge follows
## the canopy. Both move in the same physics body, so Xochi rides either one.
# Canal-only deliveries show two painted details on the 3D hull and canopy.
# Keep the side paintings' original dimensions for the shared physics course.
const PAINTING_SIZES := [Vector2i(1330, 603), Vector2i(1262, 599), Vector2i(1262, 598)]
const STERN_UV := Rect2(.30, .80, .58, .13)
const BROCADE_UV := Rect2(.48, .36, .28, .082)
const MOTIF_ATLAS := "res://assets/canal-boat-motifs.webp"
const MOTIF_ATLAS_SIZE := Vector2i(1152, 246)
const MOTIF_ROW := 82
const BROCADE_COLUMN := 776
var arch_frame := 0
var motif_painting: Texture2D
var stern_uv := STERN_UV
var brocade_uv := BROCADE_UV

var frequency := 0.85
var phase_offset := 0.0
# A ferry can sweep across the canal while it poles forward and back.
var cross_drift := 0.0
var cross_frequency := 0.0
var cross_phase := 0.0
var roof_y := 0.0
var painted_roof_y := 0.0
var separate_awnings := false
var roof_span := Vector2.ZERO
var has_flower := false
var flower_taken := false
var painted_size := Vector2.ZERO
var painted_origin := Vector2.ZERO
const PLANT_SECONDS := 0.34
const PUSH_SECONDS := 0.78
const COAST_SECONDS := 0.22
const RETURN_SECONDS := 2.30
const STROKE_END := PLANT_SECONDS + PUSH_SECONDS + COAST_SECONDS + RETURN_SECONDS
const PUSH_DISTANCE := 76.0
const LAUNCH_CARRY := 185.0

var can_stroke: bool:
	get: return boat_id == "fiesta"
var _stroke_at := -100.0
var _last_board_at := -100.0

func prepare(id: String, title: String, center: Vector2, drift: Vector2, span: float, art: int, phase: float, flower: bool, paint_side := true) -> void:
	width = span
	phase_offset = phase
	has_flower = flower
	configure(id, title, center - drift, center + drift, art, Color("f8d18a"), paint_side)
	arch_frame = art - 1
	var painting_size := Vector2(PAINTING_SIZES[arch_frame]) if not paint_side else texture.get_size()
	if paint_side:
		motif_painting = texture
		stern_uv = STERN_UV
		brocade_uv = BROCADE_UV
	else:
		motif_painting = load(MOTIF_ATLAS)
		stern_uv = _atlas_uv(STERN_UV, painting_size, 0)
		brocade_uv = _atlas_uv(BROCADE_UV, painting_size, BROCADE_COLUMN)
	var scale_factor := width / (painting_size.x * 0.97)
	painted_size = painting_size * scale_factor
	painted_origin = Vector2(-painted_size.x / 2, -472.0 * scale_factor)
	var roof := CollisionShape2D.new()
	roof.name = "Canopy"
	roof.shape = RectangleShape2D.new()
	roof.one_way_collision = true
	add_child(roof)
	painted_roof_y = -305.0 * scale_factor
	set_canopy(Vector2(-0.042, 0.255) * painted_size.x, -painted_roof_y)
	position = at_time(0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if can_stroke:
		# La Fiesta passes in the near lane, below El Sol's deck.
		z_index = 1
		var boatman := preload("res://scripts/salta_boatman.gd").new()
		boatman.position = Vector2(-width * .38, 0)
		add_child(boatman)

func set_canopy(span: Vector2, height: float) -> void:
	# The painted 3D roof, its supports and the physical landing all use these dimensions.
	roof_span = span
	roof_y = -height
	var roof: CollisionShape2D = get_node("Canopy")
	var shape: RectangleShape2D = roof.shape
	shape.size = Vector2(span.y - span.x, 8)
	roof.position = Vector2((span.x + span.y) * 0.5, roof_y + 4)

func _atlas_uv(region: Rect2, source_size: Vector2, column: int) -> Rect2:
	# One original neighboring texel on each side preserves bilinear samples at the edges.
	var start := region.position * source_size
	var in_cell := Vector2.ONE + start - start.floor()
	var origin := Vector2(column, arch_frame * MOTIF_ROW)
	return Rect2((origin + in_cell) / Vector2(MOTIF_ATLAS_SIZE), region.size * source_size / Vector2(MOTIF_ATLAS_SIZE))

func board() -> bool:
	if not can_stroke or frozen: return false
	# Accept a fresh landing. A rider maintaining contact never queues a stroke.
	var fresh_contact := clock - _last_board_at > 0.10
	_last_board_at = clock
	if fresh_contact and clock - _stroke_at >= STROKE_END:
		_stroke_at = clock
		return true
	return false

func reset_stroke() -> void:
	_stroke_at = -100.0
	_last_board_at = -100.0

func stroke_age() -> float:
	return clock - _stroke_at

func takeoff_carry() -> float:
	if not can_stroke or frozen: return 0.0
	var push_time := stroke_age() - PLANT_SECONDS
	return LAUNCH_CARRY * smoothstep(0, 0.11, push_time) * (1.0 - smoothstep(PUSH_SECONDS - 0.11, PUSH_SECONDS, push_time))

func cross_offset_at(t: float) -> float:
	return cross_drift * sin(t * cross_frequency + cross_phase)

func at_time(t: float) -> Vector2:
	var center := (start + end) * 0.5
	var drift := (end - start) * 0.5
	var x := center.x + drift.x * sin(t * frequency + phase_offset)
	var elapsed := t - _stroke_at - PLANT_SECONDS
	if can_stroke and elapsed >= 0 and elapsed < PUSH_SECONDS + COAST_SECONDS + RETURN_SECONDS:
		# The pole tip stays planted in the canal bed during the push. Blend back
		# onto the ordinary moving route when the pole leaves the water.
		var planted_x := center.x + drift.x * sin((_stroke_at + PLANT_SECONDS) * frequency + phase_offset)
		var forward := planted_x + PUSH_DISTANCE * smoothstep(0, PUSH_SECONDS, elapsed)
		x = lerpf(forward, x, smoothstep(0, RETURN_SECONDS, elapsed - PUSH_SECONDS - COAST_SECONDS))
	return Vector2(x, center.y + drift.y * sin(t * 1.6 + phase_offset))

func on_roof(feet: Vector2) -> bool:
	var local := to_local(feet)
	return absf(local.y - roof_y) < 6 and local.x >= roof_span.x - 14 and local.x <= roof_span.y + 14

# Render the painted arch and supports on the canopy's near edge. The hull
# front lives farther toward the camera, at the near edge of the full deck.
func draw_awning(art: Node2D) -> void:
	if not texture: return
	var full := texture.get_size()
	if is_equal_approx(roof_y, painted_roof_y):
		var height := -painted_origin.y
		var region := Rect2(0, 0, full.x, height * full.y / painted_size.y)
		art.draw_texture_rect_region(texture, Rect2(painted_origin, Vector2(painted_size.x, height)), region)
	else:
		for x: float in [roof_span.x + 6, roof_span.y - 6]:
			art.draw_line(Vector2(x, roof_y + 7), Vector2(x, 0), Color("#794037"), 6, true)
			art.draw_line(Vector2(x - 1, roof_y + 7), Vector2(x - 1, 0), Color("#dcaa6a"), 2, true)
		var cloth := Rect2(.43, .277, .38, .22)
		art.draw_texture_rect_region(texture, Rect2(roof_span.x, roof_y, roof_span.y - roof_span.x, painted_size.y * cloth.size.y),
				Rect2(cloth.position * full, cloth.size * full))
		var arch := Rect2(.215, 0, .214, .655)
		var arch_at := painted_origin + arch.position * painted_size + Vector2(0, roof_y - painted_roof_y)
		art.draw_texture_rect_region(texture, Rect2(arch_at, arch.size * painted_size),
				Rect2(arch.position * full, arch.size * full))
	art.draw_line(Vector2(roof_span.x, roof_y), Vector2(roof_span.y, roof_y), Color("fff0b6"), 2, true)
	if has_flower and not flower_taken:
		var p := Vector2((roof_span.x + roof_span.y) * .5, roof_y - 29 + 3 * sin(clock * 3))
		for i in 8:
			art.draw_circle(p + Vector2.from_angle(i * TAU / 8) * 6, 4.7, Color("ffab48"))
		art.draw_circle(p, 5, Color("ffdb73"))
		art.draw_circle(p, 2, Color("8c5831"))

func _draw_hull() -> void:
	var full := texture.get_size()
	var start := -painted_origin.y / painted_size.y
	draw_texture_rect_region(texture, Rect2(painted_origin.x, 0, painted_size.x, painted_size.y * (1.0 - start)),
			Rect2(0, full.y * start, full.x, full.y * (1.0 - start)))

func _draw() -> void:
	if not texture: return
	var water_y := painted_origin.y + painted_size.y - 2
	draw_set_transform(Vector2(0, water_y), 0, Vector2(1, .085))
	draw_circle(Vector2.ZERO, width * .42, Color("163d456b"))
	draw_set_transform(Vector2(0, water_y), 0, Vector2(1, -.72))
	draw_texture_rect_region(texture,
		Rect2(painted_origin.x, -painted_size.y * .24, painted_size.x, painted_size.y * .24),
		Rect2(0, texture.get_height() * .76, texture.get_width(), texture.get_height() * .24),
		Color(.62, .84, .83, .22))
	draw_set_transform(Vector2.ZERO)
	_draw_hull()
	if not separate_awnings: draw_awning(self)
	draw_line(Vector2(-width * .49, 0), Vector2(width * .49, 0), Color("ffe0a0"), 3, true)
	for i in 3:
		var x := sin(clock * .85 + i * 3.0) * 7
		var p := Vector2(-width * .44 + i * width * .35 + x, painted_origin.y + painted_size.y + i * 3)
		draw_line(p, p + Vector2(width * .19, 0), Color(.82, 1.0, .92, .52 - i * .11), 2, true)
