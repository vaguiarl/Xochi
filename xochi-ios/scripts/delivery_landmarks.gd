extends Node3D
## A striped mooring buoy marks the ferry's takeoff. The night deliveries
## use hand-built hexagonal faroles on the roof and terrace as landing cues.

const BRASS := Color("#ad783d")
const GOLD := Color("#f3bb60")
const GLASS := Color("#ffdb78")
const SideMark := preload("res://scripts/delivery_side_landmark.gd")
var ferry
var buoy: Node3D
var _lantern: ArrayMesh
var papers: Dictionary[Sprite3D, Sprite2D] = {}
const Papel := preload("res://scripts/salta_papel.gd")


func build(game, models: Dictionary) -> void:
	if game.delivery_index == 1:
		buoy = Node3D.new()
		buoy.name = "MooringBuoy"
		add_child(buoy)
		var mark: Vector2 = game.buoy_position
		buoy.position = Vector3(mark.y, 0, -mark.x)
		ferry = game.boats.fiesta
		var flat := SideMark.new()
		flat.name = "FlowerBuoy"
		flat.ferry = ferry
		flat.mark_x = mark.x
		flat.position = Vector2(mark.x, 584)
		flat.z_index = 2
		game.world.add_child(flat)
		var hull := _mesh_surface()
		# The water cuts across a weighted red float; the cream bands and
		# short swallowtail are visible beyond La Fiesta's port gunwale.
		_course(hull, -8, 10, 4, 14, Color("#ad4939"))
		_course(hull, 4, 14, 9, 12, Color("#fff0c5"))
		_course(hull, 9, 12, 14, 5, Color("#d44d36"))
		_course(hull, 14, 3, 29, 2, Color("#fff0c5"))
		_course(hull, 29, 2.6, 40, 2, Color("#c44331"))
		_course(hull, 40, 2.0, 44, .3, GOLD)
		var a := Vector3(0, 40, 0)
		var b := Vector3(22, 36, 0)
		var c := Vector3(14, 32, 0)
		var d := Vector3(20, 27, 0)
		var e := Vector3(0, 29, 0)
		_triangle(hull, a, b, c, Color("#d95532"))
		_triangle(hull, a, c, e, Color("#e96539"))
		_triangle(hull, c, d, e, Color("#dd482d"))
		# A cempasúchil rosette crowns the spar, facing the approaching ferry.
		var center := Vector3(0, 46, 1.4)
		for i in 24:
			var a0 := i * TAU / 24
			var a1 := (i + 1) * TAU / 24
			var p := center + Vector3(cos(a0), sin(a0), 0) * (11 if i % 2 == 0 else 8)
			var q := center + Vector3(cos(a1), sin(a1), 0) * (8 if i % 2 == 0 else 11)
			_triangle(hull, center + Vector3.BACK*2, p, q, Color("#ffbd35") if i%2 == 0 else Color("#e87b18"))
			_triangle(hull, center + Vector3.BACK*3, center.lerp(p, .32) + Vector3.BACK*2,
				center.lerp(q, .32) + Vector3.BACK*2, Color("#ffdc62"))
		_instance(buoy, hull.commit())
	elif game.mixed_delivery or game.auto_run:
		# Each visible cord belongs to the quay that carries its poles.
		for cord in game.world.get_children():
			if not cord is Papel: continue
			cord.pulse_seconds = game.reunion.beat_seconds
			cord.pulse_origin = game.reunion.song_accent
			for quay in game.quays:
				var center: float = cord.position.x - quay.position.x
				if center >= 0 and center <= quay.width:
					_fiesta_gate(models[quay], center, cord)
					break
	elif game.delivery_index == 2:
		_lantern = _make_lantern()
		var roof_boat = game.boats[game.roof_pickups[0]]
		var roof: Node3D = models[roof_boat].canopy
		var half: float = game.depth.half_width(roof_boat) * .78
		for side in [-1, 1]:
			_hang(roof, Vector3(half * side, -roof_boat.roof_y, -roof_boat.roof_span.y + 3), side, side == -1, roof_boat)
		var quay: Node2D = game.quays.back()
		var terrace: Node3D = models[quay]
		var edge: float = game.depth.half_width(quay) - 4
		_hang(terrace, Vector3(-edge, 0, -8), -1, true, quay)
		_hang(terrace, Vector3(edge, 0, -8), 1, false, quay)
		var counter: Rect2 = game.delivery_counters[1]
		_hang(terrace, Vector3(edge, 0, quay.position.x - counter.end.x), 1, true, quay)


func pose(_clock: float) -> void:
	for paper in papers:
		var flat: Sprite2D = papers[paper]
		paper.rotation.z = flat.skew
		paper.scale.y = flat.scale.y / .44
	if buoy:
		buoy.position.y = -34.0 + 1.65 * sin(ferry.clock * 2.45)
		buoy.rotation.z = .07 * sin(ferry.clock * 1.63)


func _mesh_surface() -> SurfaceTool:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(material)
	return mesh


func _triangle(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	for v in [a, b, c]:
		mesh.set_color(tint)
		mesh.add_vertex(v)


# A turned, six-sided section. Facets keep the metal rims and glass panes
# readable even with the compatibility renderer on a small phone screen.
func _course(mesh: SurfaceTool, y1: float, r1: float, y2: float, r2: float, color: Color) -> void:
	for i in 6:
		var a := Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6))
		var b := Vector3(cos((i+1) * TAU / 6), 0, sin((i+1) * TAU / 6))
		var low := Vector3.UP * y1
		var high := Vector3.UP * y2
		var tint := color.darkened(.12 * (1.0 - a.z))
		_triangle(mesh, a*r1+low, b*r1+low, b*r2+high, tint)
		_triangle(mesh, a*r1+low, b*r2+high, a*r2+high, tint)


func _make_lantern() -> ArrayMesh:
	var metal := _mesh_surface()
	_course(metal, -1, .1, 2, 3, GOLD)
	_course(metal, 2, 3, 6, 8, BRASS)
	_course(metal, 6, 8, 7, 8, GOLD)
	_course(metal, 7, 7.5, 19, 9, GLASS)
	_course(metal, 19, 9.5, 21, 10, GOLD)
	_course(metal, 21, 10, 25, 4, BRASS)
	_course(metal, 25, 4, 28, .8, GOLD)
	for i in 6:
		var dir := Vector3(cos(i*TAU/6), 0, sin(i*TAU/6))
		var across := dir.cross(Vector3.UP) * .52
		var base := dir*7.55 + Vector3.UP*7
		var top := dir*9.1 + Vector3.UP*19
		_triangle(metal, base-across, base+across, top+across, BRASS)
		_triangle(metal, base-across, top+across, top-across, BRASS)
	return metal.commit()


func _instance(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	parent.add_child(instance)
	return instance


func _hang(parent: Node3D, at: Vector3, side: int, casts_light: bool, support: Node2D) -> void:
	var flat := SideMark.new()
	flat.name = "Farol"
	flat.set_meta(&"side_lane_offset", at.x)
	flat.arm = side
	flat.glow = casts_light
	flat.position = Vector2(-at.z, -at.y)
	flat.z_index = 1
	support.add_child(flat, true)
	flat.set_process(false)
	var bracket := Node3D.new()
	bracket.position = at
	parent.add_child(bracket)
	var iron := _mesh_surface()
	_course(iron, 0, 3.2, 3, 3.2, GOLD)
	_course(iron, 3, 1.7, 42, 1.3, BRASS)
	_course(iron, 42, 1.85, 45, .5, GOLD)
	var top := Vector3(0, 42, 0)
	var end := Vector3(13.0 * side, 42, 0)
	var drop := Vector3.DOWN * 1.7
	_triangle(iron, top, end, end+drop, GOLD)
	_triangle(iron, top, end+drop, top+drop, BRASS)
	_instance(bracket, iron.commit())
	var lamp := _instance(bracket, _lantern)
	lamp.position = end + Vector3.DOWN * 29
	if casts_light:
		var light := OmniLight3D.new()
		light.light_color = Color("#ffb344")
		light.light_energy = 1.65
		light.omni_range = 110
		light.position = lamp.position + Vector3.UP * 14
		bracket.add_child(light)


func _fiesta_gate(parent: Node3D, center: float, cord: Papel) -> void:
	var gate := Node3D.new()
	gate.name = "PapelPicado"
	gate.position.z = -center
	parent.add_child(gate)
	var wood := _mesh_surface()
	var left := Vector3(-80, 0, 86)
	var right := Vector3(80, 0, -86)
	for base: Vector3 in [left, right]:
		# A sunlit facing and three bindings keep the posts visible against the plaza.
		var along := Vector3.RIGHT * 2.6
		var post := Vector3.UP * 141
		_triangle(wood, base-along, base+along, base+along+post, Color("#a86840"))
		_triangle(wood, base-along, base+along+post, base-along+post, Color("#bf8752"))
		for h: float in [6.0, 18.0, 133.0]:
			var tie := base + Vector3.UP * h + Vector3.BACK
			_triangle(wood, tie-along, tie+along, tie+along+Vector3.UP*3, Color("#ffd786"))
			_triangle(wood, tie-along, tie+along+Vector3.UP*3, tie-along+Vector3.UP*3, Color("#ffd786"))
	var prior := left + Vector3.UP*135
	for n in range(1, 17):
		var t := n / 16.0
		var knot := left.lerp(right,t) + Vector3.UP * (135.0 - 40.0 * t * (1.0-t))
		var drop := Vector3.DOWN * 1.6
		_triangle(wood, prior, knot, knot+drop, Color("#edb878"))
		_triangle(wood, prior, knot+drop, prior+drop, Color("#ab774e"))
		prior = knot
	_instance(gate, wood.commit())
	for n in Papel.PAPER_COLORS.size():
		var t := (n+.5) / float(Papel.PAPER_COLORS.size())
		var paper := Sprite3D.new()
		paper.texture = cord.flags[n].texture
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		paper.modulate = Papel.PAPER_COLORS[n]
		paper.centered = false
		paper.offset = Vector2(-32, -46)
		paper.pixel_size = .56
		paper.double_sided = true
		paper.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		paper.alpha_scissor_threshold = .36
		paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paper.rotation.y = atan2(172.0, 160.0)
		paper.position = left.lerp(right, t) + Vector3.UP * (135.0 - 40.0*t*(1.0-t))
		gate.add_child(paper)
		papers[paper] = cord.flags[n]
