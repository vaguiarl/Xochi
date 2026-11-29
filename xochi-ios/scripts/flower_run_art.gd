extends Node3D
## The flowers use one registered atlas from the stern to Xochi's sash to the
## wicker basket. Only the current errand flies its embroidered flower flag.

const PROPS := preload("res://assets/flower-run.webp")
const FRAME := 256.0
const CARRIED := Vector3(12, 17, 5)
const MARIGOLD := Color("#ffb72c")
const DAHLIA := Color("#ff83aa")

var pickups: Array[Sprite3D] = []
var baskets: Array[Sprite3D] = []
var deposited: Array[Sprite3D] = []
var receivers: Array[Vector2] = []
var landmarks
var carried: Sprite3D
var sash: MeshInstance3D
var pennant := Node3D.new()
var cloth := MeshInstance3D.new()
var petals := MultiMeshInstance3D.new()
var _leg := -1


func build(game, models: Dictionary, hero: Sprite3D) -> void:
	for i in game.delivery_boat_ids.size():
		var id: String = game.delivery_boat_ids[i]
		var boat = game.boats[id]
		var pickup := _prop(models[boat], i, 64)
		# At the open end of the trajinera, across the deck from its poleman.
		pickup.position = Vector3(game.depth.half_width(boat) * .32, 2, boat.width * .33)
		if id in game.roof_pickups:
			pickup.position = Vector3(0, -boat.roof_y + 1, -(boat.roof_span.x + boat.roof_span.y) * .5)
		pickups.append(pickup)
		var quay: Node2D = game.quays[1] if i == 0 else game.quays.back()
		var basket := _prop(models[quay], 2, 68)
		# Keep the basket close to the recipient's hand and clear of Xochi
		# when she comes straight in along the mooring's centerline.
		var counter: Rect2 = game.delivery_counters[i]
		var along := counter.position.x + minf(20 if i == 0 else 15, counter.size.x * .25)
		if game.auto_run and i == 1:
			# A short or long final jump can enter the same counter. Keep the
			# basket with the waiting family, visible beyond the landing ring.
			along = clampf(game.reunion.position.x - 16.0, counter.position.x, counter.end.x - 25.0)
		var across := counter.position.y + counter.size.y * .79
		basket.position = Vector3(across - game.depth.lane_at(quay), 0, quay.position.x - along)
		receivers.append(Vector2(minf(along + 22, counter.end.x - 3), counter.end.y - 4))
		baskets.append(basket)
		var flowers := _prop(models[quay], i, 54)
		flowers.position = basket.position + Vector3(0, 13, -2)
		deposited.append(flowers)
	if game.delivery_index > 0 or game.auto_run:
		landmarks = preload("res://scripts/delivery_landmarks.gd").new()
		add_child(landmarks)
		landmarks.build(game, models)
	if game.mixed_delivery:
		var side := preload("res://scripts/trenza_flowers.gd").new()
		game.world.add_child(side)
		side.build(game, pickups, baskets)
	carried = _prop(hero, 0, 37)
	carried.position = CARRIED
	sash = MeshInstance3D.new()
	var thread := _stitches()
	_quad(thread, Vector2(-16, 39), Vector2(-13, 44), Vector2(16, 23), Vector2(13, 18), Color("#733d2b"))
	_quad(thread, Vector2(-14.5, 39.5), Vector2(-13.4, 41.2), Vector2(14.6, 21.3), Vector2(13.5, 19.5), Color("#f6bd68"))
	sash.mesh = thread.commit()
	sash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sash.position.z = 3
	hero.add_child(sash)
	add_child(pennant)
	_make_pennant()
	_make_petals()


func _prop(parent: Node3D, frame: int, size: float) -> Sprite3D:
	var prop := Sprite3D.new()
	prop.texture = PROPS
	prop.hframes = 3
	prop.frame = frame
	prop.pixel_size = size / FRAME
	prop.centered = false
	prop.offset = Vector2(-FRAME * .5, 0)
	prop.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	prop.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	prop.alpha_scissor_threshold = .32
	prop.shaded = false
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(prop)
	return prop


func _stitches() -> SurfaceTool:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.set_material(material)
	return mesh


func _quad(mesh: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, tint: Color, z := 0.0) -> void:
	for point: Vector2 in [a, b, c, a, c, d]:
		mesh.set_color(tint)
		mesh.add_vertex(Vector3(point.x, point.y, z))


func _make_pennant() -> void:
	var bamboo := _stitches()
	_quad(bamboo, Vector2(-1.3, 0), Vector2(1.3, 0), Vector2(1, 98), Vector2(-1, 98), Color("#97603c"))
	_quad(bamboo, Vector2(-1.1, 0), Vector2(-.25, 0), Vector2(-.1, 98), Vector2(-1, 98), Color("#ffd990"), .12)
	for h in [72, 94]:
		_quad(bamboo, Vector2(-2, h), Vector2(2, h), Vector2(2, h+2), Vector2(-2, h+2), Color("#ffe29d"), .2)
	var mast := MeshInstance3D.new()
	mast.mesh = bamboo.commit()
	mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pennant.add_child(mast)
	var flag := _stitches()
	# A swallowtail and a folded hem keep the little flag legible against sky.
	_quad(flag, Vector2(0, 0), Vector2(30, -3), Vector2(24, -13), Vector2(0, -21), Color("#096c70"))
	_quad(flag, Vector2(0, -21), Vector2(24, -13), Vector2(30, -25), Vector2(0, -22), Color("#06555c"))
	_quad(flag, Vector2(0, 0), Vector2(30, -3), Vector2(29, -4.2), Vector2(0, -1.4), Color("#ffe5a9"), .2)
	for i in 6:
		var center := Vector2(12, -11)
		var ray := Vector2.from_angle(i * TAU / 6)
		var tip := center + ray * 7
		var shoulder := center + ray * 4
		_quad(flag, center, shoulder + ray.orthogonal() * 2, tip, shoulder - ray.orthogonal() * 2, Color("#ffe7aa"), .3)
	cloth.mesh = flag.commit()
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.position.y = 96
	pennant.add_child(cloth)


func _make_petals() -> void:
	var silk := _stitches()
	_quad(silk, Vector2(-1.5, -3.5), Vector2(2.5, 0), Vector2(1, 4.1), Vector2(-2.3, 1.4), Color.WHITE)
	var swarm := MultiMesh.new()
	swarm.transform_format = MultiMesh.TRANSFORM_3D
	swarm.use_colors = true
	swarm.mesh = silk.commit()
	swarm.instance_count = 6
	petals.multimesh = swarm
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pennant.add_child(petals)


func pose(leg: int, clock: float, travel: float) -> void:
	if landmarks: landmarks.pose(clock)
	if leg != _leg:
		_leg = leg
		for i in 2:
			pickups[i].visible = leg <= i * 2
			deposited[i].visible = leg >= i * 2 + 2
		carried.visible = leg == 1 or leg == 3
		sash.visible = carried.visible
		carried.frame = 1 if leg == 3 else 0
		pennant.visible = leg < 4
		if pennant.visible:
			var i := floori(leg * .5)
			var anchor := pickups[i] if leg % 2 == 0 else baskets[i]
			pennant.reparent(anchor.get_parent(), false)
			pennant.position = anchor.position + Vector3(19, 0, -3)
			for n in petals.multimesh.instance_count:
				petals.multimesh.set_instance_color(n, Color("#fff0b0") if n % 3 == 0 else (MARIGOLD if i == 0 else DAHLIA))
	if carried.visible:
		carried.position = CARRIED + Vector3(0, sin(travel * .11) * .9, 0)
	if not pennant.visible: return
	cloth.rotation.y = .18 + .25 * sin(clock * 2.5)
	for n in petals.multimesh.instance_count:
		var t := fposmod(clock * .43 + n / 6.0, 1.0)
		var angle := clock * 1.8 + n * 2.4
		var width := sin(PI * t)
		var at := Vector3(-15 + cos(angle) * 14, 30 + 49 * t, 5 + 9 * sin(angle))
		var turn := Basis(Vector3.BACK, angle).scaled(Vector3.ONE * maxf(.01, width))
		petals.multimesh.set_instance_transform(n, Transform3D(turn, at))
