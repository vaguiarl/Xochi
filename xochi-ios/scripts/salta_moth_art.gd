extends Node2D
## One marigold portrait, rigged at its petal roots. The moth's head, antennae,
## abdomen and feet are anchored while the tips of its wings sweep through an arc.

const ART := preload("res://assets/companion/farolilla.png")
const WIDTH := 76.0
const HINGE := Vector2(131.0, 174.0)
const REAR_OUTLINE := [
	Vector2(124,177), Vector2(134,96), Vector2(193,23), Vector2(232,0),
	Vector2(320,0), Vector2(328,95), Vector2(293,126), Vector2(234,132),
	Vector2(171,157), Vector2(138,181)
]
const PETAL_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform float downstroke;
uniform float lantern;
void vertex() {
	// FACE_Z's first UV row is at positive mesh Y. Canvas Y grows downward.
	VERTEX.y = -VERTEX.y;
	vec2 px = UV * vec2(344.0,312.0);
	// Distal orange petals move most. There is no displacement at the face,
	// green collar or belly. The lower petal fan bends later than the upper fan.
	float upper = smoothstep(115.0, 216.0, px.x) * (1.0 - smoothstep(120.0, 180.0, px.y));
	float lower = smoothstep(172.0, 273.0, px.x) * (1.0 - smoothstep(191.0, 227.0, px.y));
	float spread = max(upper, lower);
	float hinge_y = (174.0 - px.y) * 0.221;
	float hinge_x = (px.x - 131.0) * 0.221;
	VERTEX.y += spread * downstroke * (hinge_y * 0.43 + hinge_x * 0.10);
	VERTEX.x -= spread * downstroke * hinge_x * 0.17;
}
void fragment() {
	vec2 bulb = (UV * vec2(344.0,312.0) - vec2(224.0,239.0)) / vec2(57.0,45.0);
	float warm = smoothstep(0.10,0.39,COLOR.g - COLOR.b);
	float glow = (1.0 - smoothstep(0.33,1.04,length(bulb))) * warm * lantern;
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0,0.97,0.69), glow * 0.88);
}
"""

var _rear := Polygon2D.new()
var _front := MeshInstance2D.new()
var _material := ShaderMaterial.new()
var _phase := 0.0
var _gather := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var unit := WIDTH / ART.get_width()
	var vertices := PackedVector2Array()
	for point: Vector2 in REAR_OUTLINE:
		vertices.append((point - HINGE) * unit)
	_rear.polygon = vertices
	_rear.uv = PackedVector2Array(REAR_OUTLINE)
	_rear.texture = ART
	_rear.position = (HINGE - ART.get_size() * 0.5) * unit
	_rear.modulate = Color(0.80, 0.65, 0.58)
	add_child(_rear)
	var plane := PlaneMesh.new()
	plane.orientation = PlaneMesh.FACE_Z
	plane.size = ART.get_size() * unit
	plane.subdivide_width = 20
	plane.subdivide_depth = 16
	var shader := Shader.new()
	shader.code = PETAL_SHADER
	_material.shader = shader
	_front.mesh = plane
	_front.texture = ART
	_front.material = _material
	add_child(_front)
	_update_wings()


func set_pose(phase_seconds: float, gather: float) -> void:
	_phase = phase_seconds
	_gather = clampf(gather, 0.0, 1.0)
	if is_node_ready():
		_update_wings()


func _update_wings() -> void:
	# Exactly twenty strokes fit one 5.6-second pollen cycle.
	var angle := TAU * _phase / 0.28
	var stroke := -cos(angle) + 0.12 * _gather * sin(2.0 * angle)
	var downstroke := 0.38 + 0.76 * stroke
	_material.set_shader_parameter("downstroke", downstroke)
	_material.set_shader_parameter("lantern", _gather)
	var rear_beat := 0.5 + 0.5 * cos(angle - 0.92)
	_rear.rotation = lerpf(-0.68, -0.15, rear_beat)
	_rear.scale = Vector2(0.83, lerpf(0.91, 0.62, rear_beat))
