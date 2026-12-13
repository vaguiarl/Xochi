extends AnimatableBody2D
## A slice of the canal quay. Local y = 0 is always the walkable lip.
const QUAY := preload("res://assets/garden-quay.png")
const CEDAR := preload("res://assets/canal-cedar.webp")

# Trace the mortar joints, fern tips and hanging ivy in the original painting.
# Each cut is between two stone courses, except where a leaf hangs over it.
const HEM := [
	Vector2(0,213), Vector2(37,267), Vector2(50,317), Vector2(64,300),
	Vector2(84,344), Vector2(106,282), Vector2(126,265), Vector2(147,309),
	Vector2(167,391), Vector2(184,348), Vector2(195,316), Vector2(211,344),
	Vector2(233,373), Vector2(247,314), Vector2(287,295), Vector2(309,309),
	Vector2(317,374), Vector2(326,308), Vector2(353,305), Vector2(372,340),
	Vector2(396,300), Vector2(448,313), Vector2(506,305), Vector2(520,279),
	Vector2(534,298), Vector2(579,295), Vector2(623,269), Vector2(653,297),
	Vector2(672,359), Vector2(685,386), Vector2(695,325), Vector2(708,344),
	Vector2(731,279), Vector2(755,259), Vector2(786,273), Vector2(814,246),
	Vector2(830,358), Vector2(841,271), Vector2(857,341), Vector2(882,332),
	Vector2(891,365), Vector2(923,324), Vector2(936,346), Vector2(968,313),
	Vector2(989,247), Vector2(1032,245), Vector2(1057,226), Vector2(1107,238),
	Vector2(1148,243), Vector2(1173,228), Vector2(1196,238), Vector2(1253,238),
	Vector2(1271,274), Vector2(1294,318), Vector2(1314,396), Vector2(1326,336),
	Vector2(1341,349), Vector2(1353,306), Vector2(1419,320), Vector2(1460,326),
	Vector2(1519,315), Vector2(1538,294), Vector2(1564,310), Vector2(1590,296),
	Vector2(1627,338), Vector2(1645,317), Vector2(1672,384), Vector2(1686,336),
	Vector2(1712,361), Vector2(1738,276), Vector2(1752,237), Vector2(1793,251),
	Vector2(1850,242), Vector2(1878,228), Vector2(1909,243), Vector2(1932,298),
	Vector2(1964,352), Vector2(1979,325), Vector2(2009,397), Vector2(2024,330),
	Vector2(2041,372), Vector2(2054,311), Vector2(2067,326), Vector2(2086,268),
	Vector2(2114,358), Vector2(2127,311), Vector2(2144,342), Vector2(2172,213)
]

var boat := false
var width: float
var tier: int
var _moving: bool
var _summit: bool
var _stone: ArrayMesh

func configure(center: Vector2, span: float, level: int, moving: bool, summit: bool) -> void:
	sync_to_physics = false
	position = center
	width = span
	tier = level
	_moving = moving
	_summit = summit
	collision_layer = 1
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 14)
	var hit := CollisionShape2D.new()
	hit.position.y = 7
	hit.shape = shape
	hit.one_way_collision = true
	add_child(hit)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _cut_quay() -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var length := width * 4.7
	var start := (QUAY.get_width() - length) * fposmod(tier * 0.618034, 1.0)
	var flip := -1.0 if tier % 2 else 1.0
	var cut := [Vector2(start, 154), Vector2(start + 30, 201)]
	for point: Vector2 in HEM:
		if point.x > start + 42 and point.x < start + length - 42:
			cut.append(point)
	cut.append(Vector2(start + length - 30, 201))
	cut.append(Vector2(start + length, 154))
	for p: Vector2 in cut:
		var x := flip * ((p.x - start) / 4.7 - width * .5)
		var n := vertices.size()
		# Keep the cap warm. The lower course takes on the cool water color.
		for y: float in [90.0, 145.0, p.y]:
			vertices.append(Vector2(x, (y - 94.0) / 4.7))
			uvs.append(Vector2(p.x, y) / QUAY.get_size())
		colors.append(Color(1.28, 1.22, 1.1))
		colors.append(Color(1.1, 1.1, 1.12))
		colors.append(Color(.36, .62, .84))
		if n > 0:
			for i in [n - 3, n - 2]:
				indices.append_array(PackedInt32Array([i, i+1, i+3, i+1, i+4, i+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var face := ArrayMesh.new()
	face.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return face

func _ready() -> void:
	if not boat: _stone = _cut_quay()

func _draw() -> void:
	if boat:
		# A trajinera rocking on the spray. The open rail is the walking line.
		var hull := preload("res://assets/trajinera.png")
		var w := width * 1.13
		var h := w * hull.get_height() / hull.get_width()
		draw_texture_rect(hull, Rect2(-w*.5, -h*.56, w, h), false)
		draw_line(Vector2(-width*.5, 0), Vector2(width*.5, 0), Color("fff1b5"), 3)
		return
	draw_mesh(_stone, QUAY)
	var half := width * .5
	if _moving:
		# Turn the cedar grain along the rail, then bind it in verdigris.
		draw_texture_rect(CEDAR, Rect2(-half+4, 8, 18, width-8), false, Color.WHITE, true)
		draw_rect(Rect2(-half+4, 10, width-8, 12), Color("158887b3"))
		draw_rect(Rect2(-half+5, 22, width-10, 3), Color("512940"))
		draw_rect(Rect2(-half+5, 22, width-10, 1.5), Color("e0a960"))
		draw_rect(Rect2(-half+5, 10, width-10, 2), Color("77dccc"))
		for x in [-half+18, half-18]:
			draw_rect(Rect2(x-7, 4, 14, 24), Color("633737"))
			draw_rect(Rect2(x-6, 4, 10, 23), Color("cd7235"))
			draw_rect(Rect2(x-5, 4, 3, 22), Color("ffcc76"))
			draw_circle(Vector2(x, 16), 3.4, Color("75382a"))
			draw_circle(Vector2(x, 15), 2.3, Color("ffcd71"))
	if _summit:
		_garland()
	draw_line(Vector2(-half, 1), Vector2(half, 1), Color("fff1b5"), 2.4)

func _garland() -> void:
	# All fifteen pieces of papel picado share one set of canvas triangles.
	var dye := [Color("e34369"), Color("e99523"), Color("27af9f"), Color("be4886")]
	var flag := PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(9, 17),
		Vector2(6, 16), Vector2(5, 21), Vector2(0, 24), Vector2(-5, 21),
		Vector2(-6, 16), Vector2(-9, 17)])
	var cord := PackedVector2Array([Vector2(-13, -1), Vector2(13, -1), Vector2(13, 1), Vector2(-13, 1)])
	var cut := PackedVector2Array([Vector2(0, -2.5), Vector2(1.8, 0), Vector2(0, 2.5), Vector2(-1.8, 0)])
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in 15:
		var x := (i - 7) * 24.0
		var y := 26.0 + 11.0 * absf(sin(i * PI / 7))
		var color: Color = dye[i % dye.size()]
		var pose := Transform2D(.16 * sin((i+.5) * TAU / 7), Vector2(x, y))
		for k in range(-2, 5):
			var points: PackedVector2Array
			var ink: Color
			if k == -2:
				points = pose * flag
				ink = color
			elif k == -1:
				points = pose * cord
				ink = Color("ffd376")
			else:
				var petal := Transform2D(k * TAU / 5, Vector2(0, 10))
				points = pose * petal.translated_local(Vector2(0, -4.5)) * cut
				ink = color.darkened(.45)
			for index in Geometry2D.triangulate_polygon(points):
				indices.append(vertices.size() + index)
			vertices.append_array(points)
			for point in points:
				colors.append(ink)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, vertices, colors)
