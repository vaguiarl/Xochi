extends Node2D
## Articulates the approved transparent crow at its shoulder and sword arm.
## All attachment points below are in the 600 × 549 registration view.

const REGISTRATION := Vector2(600, 549)
const CENTER := Vector2(322, 318)
const SHOULDER := Vector2(299, 337)
const WRIST_ROOT := Vector2(401, 371)
const WORLD_SCALE := 0.147

# Retain the painted feather barbs, beak, armor and eyes. The gold tuft is
# replaced by the split standard mounted behind the same helmet.
const JADE_FEATHERS := """
shader_type canvas_item;
varying vec4 part_tint;
void vertex() { part_tint = COLOR; }
void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	if (UV.x < 0.51 && UV.y < 0.345 && ink.r - ink.b > 0.17) discard;
	float value = dot(ink.rgb, vec3(0.299, 0.587, 0.114));
	float cool = smoothstep(-0.025, 0.03, ink.b - ink.r);
	float feather = cool * (1.0 - smoothstep(0.46, 0.61, value));
	vec3 jade = mix(vec3(0.012, 0.12, 0.14), vec3(0.06, 0.83, 0.62),
			smoothstep(0.03, 0.36, value));
	jade = mix(jade, vec3(0.58, 1.0, 0.83), smoothstep(0.32, 0.65, value));
	COLOR = vec4(mix(ink.rgb, jade, feather), ink.a) * part_tint;
}
"""

const WING := [
	Vector2(-3,101), Vector2(87,100), Vector2(112,145), Vector2(147,178),
	Vector2(183,204), Vector2(227,227), Vector2(249,252), Vector2(265,276),
	Vector2(281,293), Vector2(302,305), Vector2(313,316), Vector2(320,333),
	Vector2(318,352), Vector2(311,365), Vector2(299,374), Vector2(286,378),
	Vector2(269,377), Vector2(249,385), Vector2(225,390), Vector2(206,393), Vector2(-3,393)
]
const TORSO := [
	Vector2(-3,-3), Vector2(605,-3), Vector2(605,260), Vector2(493,260),
	Vector2(494,340), Vector2(432,346), Vector2(399,339), Vector2(404,366),
	Vector2(397,391), Vector2(386,414), Vector2(372,426), Vector2(366,449),
	Vector2(391,457), Vector2(605,461), Vector2(605,552), Vector2(-3,552),
	Vector2(-3,393), Vector2(206,393), Vector2(225,390), Vector2(249,385),
	Vector2(269,377), Vector2(286,378), Vector2(299,374), Vector2(311,365),
	Vector2(318,352), Vector2(320,333), Vector2(313,316), Vector2(302,305),
	Vector2(281,293), Vector2(265,276), Vector2(249,252), Vector2(227,227),
	Vector2(183,204), Vector2(150,178), Vector2(139,159), Vector2(126,142),
	Vector2(116,122), Vector2(109,103), Vector2(106,80), Vector2(-3,80)
]
const HAND := [
	Vector2(399,339), Vector2(432,346), Vector2(494,340), Vector2(494,275),
	Vector2(560,275), Vector2(570,410), Vector2(473,451), Vector2(391,457),
	Vector2(366,449), Vector2(372,426), Vector2(386,414), Vector2(397,391), Vector2(404,366)
]

@onready var _art: Texture2D = load("res://assets/companion/crowquistador.png")
var _shortcut := false
var _plume: Node2D
var _torso: Polygon2D
var _jade: ShaderMaterial
var _motion: StringName = &"patrol"
var _facing := 1.0
var _age := 0.0
var _wing_phase := 0.0
var _rig := Node2D.new()
var _near: Polygon2D
var _far: Polygon2D
var _sword: Polygon2D
var _glint := Polygon2D.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_rig)
	_far = _cutout(WING, SHOULDER)
	_far.position += Vector2(48,-4)
	_far.modulate = Color(0.70,0.72,0.82)
	# A patch sampled from the bird's own dark ruff fills the area underneath
	# the near shoulder when the raised wing sweeps down.
	var cover := [Vector2(280,280),Vector2(323,300),Vector2(350,343),Vector2(310,385),
		Vector2(271,406),Vector2(235,401),Vector2(229,380),Vector2(236,350),Vector2(253,312)]
	var ruff := [Vector2(320,263),Vector2(339,267),Vector2(354,281),Vector2(344,297),
		Vector2(324,295),Vector2(308,284),Vector2(299,277),Vector2(302,270),Vector2(308,266)]
	_cutout(cover, CENTER, ruff)
	_torso = _cutout(TORSO, CENTER)
	_near = _cutout(WING, SHOULDER)
	_sword = _cutout(HAND, WRIST_ROOT)
	_glint.polygon = PackedVector2Array([Vector2(0,-13),Vector2(2,-2),Vector2(11,0),
		Vector2(2,2),Vector2(0,13),Vector2(-2,2),Vector2(-11,0),Vector2(-2,-2)])
	_glint.color = Color("#fff2a5")
	_sword.add_child(_glint)
	_glint.position = Vector2(542,302) - WRIST_ROOT
	if _shortcut: _apply_livery()
	_pose()


func set_shortcut(value: bool) -> void:
	_shortcut = value
	if is_node_ready(): _apply_livery()


func _apply_livery() -> void:
	if _shortcut and _plume == null:
		var shader := Shader.new()
		shader.code = JADE_FEATHERS
		_jade = ShaderMaterial.new()
		_jade.shader = shader
		_plume = Node2D.new()
		_rig.add_child(_plume)
		_rig.move_child(_plume, _torso.get_index())
		_plume.position = Vector2(283, 116) - CENTER
		_feather(Vector2(-105,-150), 28)
		_feather(Vector2(-221,-65), 34)
	for part in _rig.get_children():
		if part is Polygon2D: part.material = _jade if _shortcut else null
	if _plume: _plume.visible = _shortcut


# Two lance-shaped, notched feathers grow from one clasp on the rear brim.
# The dark outline and open space between tips survive the phone-sized bake.
func _feather(tip: Vector2, width: float) -> void:
	var feather := Polygon2D.new()
	var length := tip.length()
	var edge := PackedVector2Array([
		Vector2.ZERO, Vector2(.20, -.68), Vector2(.54, -1.0), Vector2(.82, -.58),
		Vector2(1, 0), Vector2(.72, .18), Vector2(.79, .44), Vector2(.48, .83),
		Vector2(.24, .60)])
	for i in edge.size(): edge[i] *= Vector2(length, width)
	feather.polygon = edge
	var gold := Color("#ffca51")
	var ivory := Color("#fff2b0")
	var ochre := Color("#b36a20")
	feather.vertex_colors = PackedColorArray([ochre, gold, ivory, ivory, ivory, gold, gold, ochre, ochre])
	feather.rotation = tip.angle()
	_plume.add_child(feather)
	var rim := Line2D.new()
	rim.points = edge
	rim.closed = true
	rim.width = 5.5
	rim.default_color = Color("#51391d")
	rim.antialiased = true
	feather.add_child(rim)
	var shaft := Line2D.new()
	shaft.points = PackedVector2Array([Vector2.ZERO, Vector2(.44 * length, -.20 * width), Vector2(.87 * length, -.14 * width)])
	shaft.width = 5.0
	shaft.default_color = ochre
	shaft.antialiased = true
	feather.add_child(shaft)


func _cutout(points: Array, pivot: Vector2, surface: Array = []) -> Polygon2D:
	var part := Polygon2D.new()
	var shape := PackedVector2Array()
	var texels := PackedVector2Array()
	var ratio := _art.get_size() / REGISTRATION
	for i in points.size():
		shape.append(points[i] - pivot)
		texels.append((points[i] if surface.is_empty() else surface[i]) * ratio)
	part.texture = _art
	part.polygon = shape
	part.uv = texels
	part.position = pivot - CENTER
	_rig.add_child(part)
	return part


# The helmet stays centered over its contact surface. The crow cocks its
# neck to study Xochi, bows twice to bait her, and flares back if outwitted.
# Both the live side rig and the baked canal sprite perform the same beats.
static func lean_degrees(motion: StringName, age: float) -> float:
	match motion:
		&"watch":
			return 19.0 * smoothstep(0.0, .12, age) - 7.0 * smoothstep(.22, .32, age)
		&"bait":
			var bow := .5 - .5 * cos(minf(age, .48) * TAU / .24)
			return -12.0 + 40.0 * bow
		&"fooled":
			var recoil := smoothstep(0.0, .065, age) * (1.0 - smoothstep(.09, .35, age))
			return -28.0 * recoil + 6.0 * sin(15.0 * age) * exp(-2.5 * age)
	return 0.0


func set_pose(motion: StringName, facing: float, pose_time := -1.0) -> void:
	if motion != _motion:
		_motion = motion
		_age = 0.0
	if pose_time >= 0.0: _age = pose_time
	if not is_zero_approx(facing):
		_facing = signf(facing)
	if is_node_ready():
		_pose()


func _process(delta: float) -> void:
	_age += delta
	var rate := 3.0 if _motion == &"recover" else 2.15
	_wing_phase = fposmod(_wing_phase + delta * rate, 1.0)
	_pose()


func _pose() -> void:
	var beat := cos(_wing_phase * TAU)
	var lift := 0.5 + 0.5 * beat
	var wing_angle := lerpf(-66.0, 24.0, lift)
	var span := lerpf(0.83, 1.0, lift)
	var sword_angle := sin(_wing_phase * TAU - 0.8) * 5.0
	var body_angle := -3.0 + beat * 2.0
	var body_bob := beat * 1.25
	var far_lift := 0.90
	match _motion:
		&"watch":
			wing_angle = lerpf(-42.0, 16.0, lift)
			sword_angle = 16.0
			body_angle = lean_degrees(_motion, _age)
			body_bob *= .45
		&"bait":
			body_angle = lean_degrees(_motion, _age)
			wing_angle = -60.0 + body_angle
			sword_angle = 30.0 + body_angle
			far_lift = .95
		&"fooled":
			body_angle = lean_degrees(_motion, _age)
			wing_angle = lerpf(-78.0, 26.0, lift)
			sword_angle = 30.0
			span = 1.05
		&"warning":
			var brake := smoothstep(0.0, 0.13, _age)
			wing_angle = lerpf(wing_angle, 26.0 + sin(_age * 15.0) * 2.0, brake)
			sword_angle = lerpf(sword_angle, -36.0, brake)
			body_angle = lerpf(body_angle, -12.0, brake)
			span = 1.02
			far_lift = 0.99
		&"dive":
			wing_angle = -38.0
			span = 0.52
			sword_angle = 24.0
			body_angle = 11.0
			body_bob = 0.0
			far_lift = 0.62
		&"recover":
			wing_angle = lerpf(-78.0, 40.0, lift)
			sword_angle = -8.0 + 6.0 * beat
			body_angle = -9.0 + 3.0 * beat
			body_bob *= 1.6
	_rig.rotation = deg_to_rad(body_angle) * _facing
	_rig.scale = Vector2(_facing, 1.0) * WORLD_SCALE
	_rig.position.y = body_bob
	_near.rotation = deg_to_rad(wing_angle)
	_near.scale = Vector2(span, span * (0.78 + 0.22 * lift))
	_far.rotation = deg_to_rad(wing_angle + 15.0)
	_far.scale = Vector2(span * 0.82, span * far_lift)
	_sword.rotation = deg_to_rad(sword_angle)
	_glint.visible = _motion == &"warning"
	_glint.scale = Vector2.ONE * (0.7 + 0.55 * pow(sin(_age * 11.0), 2.0))
