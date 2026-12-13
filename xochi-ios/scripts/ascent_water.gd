extends Node2D

# Surface is local y = 0. The rise itself belongs to the level.
const WATER := preload("res://scripts/ascent_water.gdshader")
const HALF_WIDTH := 1152.0
const BUBBLES := 162
const SPRAY := 44
var _ink := ShaderMaterial.new()
var _sheet := ArrayMesh.new()
var _clock := Vector2.ZERO
var _impact := Vector3(0, 0, -10)


func _ready() -> void:
	_ink.shader = WATER
	_ink.set_shader_parameter(&"half_width", HALF_WIDTH)
	_ink.set_shader_parameter(&"bubbles", float(BUBBLES))
	_ink.set_shader_parameter(&"grain", _make_grain())
	_ink.set_shader_parameter(&"impact", _impact)
	_ink.set_shader_parameter(&"clock", _clock)
	material = _ink
	_build_sheet()


func update_surface(elapsed: float, danger: float) -> void:
	if elapsed < _clock.x:
		_impact.z = -10.0
		_ink.set_shader_parameter(&"impact", _impact)
	_clock = Vector2(elapsed, clampf(danger, 0.0, 1.0))
	_ink.set_shader_parameter(&"clock", _clock)


func splash(at: Vector2) -> void:
	var hit := to_local(at)
	_impact = Vector3(hit.x, clampf(hit.y, -8.0, 8.0), _clock.x)
	_ink.set_shader_parameter(&"impact", _impact)


# Bilinear filtering the same small, repeatable noise tile at different
# scales gives both long reflections and the flecks that break them up.
func _make_grain() -> ImageTexture:
	var random := RandomNumberGenerator.new()
	random.seed = 261201
	var pixels := PackedByteArray()
	pixels.resize(64 * 64 * 4)
	for i in 64 * 64:
		pixels.encode_u32(i * 4, random.randi())
	return ImageTexture.create_from_image(Image.create_from_data(
			64, 64, false, Image.FORMAT_RGBA8, pixels))


# One static mesh, including the tiny quads for bubbles and spray.
# A negative UV outside the unit square identifies the main sheet.
func _build_sheet() -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var triangles := PackedInt32Array()
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var indices := [0, 1, 2, 0, 2, 3]
	for i in 1 + BUBBLES + SPRAY:
		for corner: Vector2 in corners:
			if i == 0:
				points.append(Vector2(HALF_WIDTH * corner.x, 630.0 + 650.0 * corner.y))
				uvs.append(Vector2(-2, -2))
			else:
				# Carry the particle number in x. Include the tallest
				# possible splash in the canvas item's culling bounds.
				points.append(Vector2(i - 1, -148) + corner)
				uvs.append(corner)
		for index: int in indices:
			triangles.append(i * 4 + index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = triangles
	_sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _draw() -> void:
	draw_mesh(_sheet, null)
