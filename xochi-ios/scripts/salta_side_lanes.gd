extends Node2D
## Side-on projection of the same canal that the rear camera looks down.
## Only the canvas items are mounted in these rows. The collision bodies,
## their children and the canonical transforms used by the rear view stay put.
const Boat := preload("res://scripts/salta_boat.gd")
const Crow := preload("res://scripts/salta_crow.gd")
const Nameboard := preload("res://scripts/salta_boat_name.gd")
const Performer := preload("res://scripts/canal_performer.gd")
const Papel := preload("res://scripts/salta_papel.gd")
const CEDAR := preload("res://assets/canal-cedar.webp")
const STONE := preload("res://assets/canal-flagstone.webp")
const TrafficArt := preload("res://scripts/canal_passing_art.gd")

var level
var slices: Dictionary[Node2D, Node2D] = {}
var _lane_sources: Dictionary[Node2D, Node2D] = {}
var _offsets: Dictionary[Node2D, float] = {}
var _along: Dictionary[Node2D, float] = {}
var _tops: Array[DeckTop] = []
var _warnings: Array[CrowWarning] = []
var _traffic: Array[Sprite2D] = []
var shadow := FootShadow.new()
var splash := WaterMiss.new()
var occluding_material := ShaderMaterial.new()
var _can_occlude: Dictionary[Node2D, bool] = {}

static func scale_at(lane: float) -> float:
	return 1.0 - lane / 760.0

static func sort_order(lane: float) -> int:
	return roundi(-lane * 4.0)

func project_point(point: Vector2, lane: float) -> Vector2:
	var pivot := Vector2(level.camera.position.x, 548.0)
	return pivot + (point - pivot) * scale_at(lane) - Vector2.DOWN * .56 * lane

# Compare the painted rider and flier in one plane while preserving each
# actor's existing local contact shapes (including the kite and pollen).
func feet_in_foe_row(feet: Vector2, rider_lane: float, foe: Node2D) -> Vector2:
	var lane: float = level.depth.lane_at(foe)
	var pivot := Vector2(level.camera.position.x, 548.0)
	return pivot + (project_point(feet, rider_lane) - project_point(pivot, lane)) / scale_at(lane)

# Counterclockwise around a horizontal patch from its far left corner.
func surface_polygon(body: Node2D, roof := false) -> PackedVector2Array:
	var center: float = level.depth.lane_at(body)
	var half: float = level.depth.half_width(body)
	var x: float = body.position.x
	var y: float = body.position.y
	var span := Vector2(x, x + body.width)
	if body is Boat:
		span = Vector2(x - body.width * .5, x + body.width * .5)
		if roof:
			span = Vector2(x, x) + body.roof_span
			y += body.roof_y
			half *= level.depth.CANOPY_WIDTH
	return PackedVector2Array([
		project_point(Vector2(span.x, y), center + half),
		project_point(Vector2(span.y, y), center + half),
		project_point(Vector2(span.y, y), center - half),
		project_point(Vector2(span.x, y), center - half)])

func build(game) -> void:
	level = game
	process_priority = 10
	occluding_material.shader = preload("res://scripts/salta_occluding_art.gdshader")
	for boat in game.canal_traffic.boats:
		var painting := Sprite2D.new()
		painting.texture = TrafficArt.FLOTILLA
		painting.vframes = TrafficArt.ROWS
		painting.frame = boat.kind
		painting.centered = false
		var frame_size := TrafficArt.FLOTILLA.get_size() / Vector2(1, TrafficArt.ROWS)
		painting.offset = -frame_size * Vector2(.5, TrafficArt.WATERLINE)
		painting.flip_h = boat.facing > 0
		painting.material = TrafficArt.paint(false, game.flower_delivery and game.delivery_index == 2)
		# A spectator in the near bank may enter the bottom of the frame. Keep
		# its painted silhouette behind the decks, footing and airborne foes.
		painting.z_index = -2000 if boat.lane < 0 else -2001
		add_child(painting)
		_traffic.append(painting)
	for boat: Boat in game.boats.values(): _surface(boat)
	for quay in game.quays: _surface(quay)
	for foe in game.flyers.get_children(): _mount(foe, foe)
	for crow in game.crows:
		var warning := CrowWarning.new()
		warning.crow = crow
		crow.project_warning = true
		add_child(warning)
		_warnings.append(warning)
	_mount(game.player, game.player)
	for item in game.world.get_children():
		if item is Papel:
			for quay in game.quays:
				if item.position.x >= quay.position.x and item.position.x <= quay.position.x + quay.width:
					_mount(item, quay, game.depth.half_width(quay) * .65)
					break
		elif item.name == &"FlowerBuoy":
			_mount(item, null, game.buoy_position.y)
	for i in game.reunion.get_child_count():
		var friend = game.reunion.get_child(i)
		if friend is Sprite2D:
			_mount(friend, game.quays.back(), -44 if i == 0 else 44)
	shadow.name = "LandingShadow"
	add_child(shadow)
	splash.level = level
	splash.name = "ProjectedMiss"
	add_child(splash)
	sync()

func _surface(body: Node2D) -> void:
	var half: float = level.depth.half_width(body)
	# The source painting is the near facade. The deck extends behind it
	# to the opposite gunwale. Passengers stand at their own lateral positions.
	_mount(body, body, -half)
	_can_occlude[body] = true
	var top := DeckTop.new()
	top.body = body
	top.stage = self
	top.name = str(body.name) + "Deck"
	add_child(top)
	_tops.append(top)
	for child in body.get_children():
		if not child is Node2D or child is CollisionShape2D: continue
		var dz := float(child.get_meta(&"side_lane_offset", 0.0))
		if child is Nameboard:
			child.z_index = 1
			_can_occlude[child as Node2D] = true
			dz = -half * level.depth.CANOPY_WIDTH
		if child is Performer:
			dz = half * (-.73 if child.role in [0, 3] else .73)
			if level.flower_delivery and ((child.role == Performer.Role.FLORIST and body == level.quays[1])
					or (child.role == Performer.Role.DANCER and body == level.quays.back())):
				var i := 0 if child.role == Performer.Role.FLORIST else 1
				var counter: Rect2 = level.delivery_counters[i]
				dz = counter.end.y - 4 - level.depth.lane_at(body)
				var basket_x := counter.position.x + minf(20 if i == 0 else 15, counter.size.x * .25)
				if level.auto_run and i == 1:
					basket_x = clampf(level.reunion.position.x - 16, counter.position.x, counter.end.x - 25)
				_along[child as Node2D] = minf(basket_x + 22, counter.end.x - 3) - child.global_position.x
		_mount(child, body, dz)
	if body is Boat:
		body.separate_awnings = true
		body.queue_redraw()
		var face := Awning.new()
		face.boat = body
		face.name = "PaintedCanopy"
		body.add_child(face)
		_mount(face, body, -half * level.depth.CANOPY_WIDTH)
		_can_occlude[face] = true

func _mount(source: Node2D, support: Node2D, offset := 0.0) -> void:
	var mount := Node2D.new()
	mount.name = str(source.name) + "Row"
	add_child(mount)
	slices[source] = mount
	_lane_sources[source] = support
	_offsets[source] = offset
	RenderingServer.canvas_item_set_parent(source.get_canvas_item(), mount.get_canvas_item())

func _process(_delta: float) -> void:
	if is_visible_in_tree(): sync()

func sync() -> void:
	if level == null: return
	var feet: Vector2 = level.player.position
	var across: float = level.depth.lateral
	var rider_scale := scale_at(across)
	var center := project_point(feet + Vector2.UP * 33, across)
	if not level.player.visible: center = Vector2(-10000, -10000)
	occluding_material.set_shader_parameter(&"rider_center", center)
	occluding_material.set_shader_parameter(&"rider_radius", Vector2(40, 52) * rider_scale)
	for source: Node2D in slices:
		var mount: Node2D = slices[source]
		var support: Node2D = _lane_sources[source]
		var lane: float = level.depth.lateral if source == level.player else _offsets[source]
		if support != null and support != level.player:
			lane += level.depth.lane_at(support)
		var s := scale_at(lane)
		var parent := source.get_parent() as Node2D
		var origin := parent.global_position if parent else Vector2.ZERO
		origin.x += _along.get(source, 0.0)
		mount.transform = Transform2D(0.0, Vector2(s, s), 0.0, project_point(origin, lane))
		mount.z_index = sort_order(lane)
		if _can_occlude.has(source):
			source.material = occluding_material if lane < across - 3.0 else null
	# The ink lies in the committed row while the bird is still banking into it.
	for warning in _warnings:
		var crow := warning.crow
		warning.visible = not crow.defeated and crow.pose == &"warning"
		if warning.visible:
			warning.position = project_point(crow.global_position, crow.target_lane)
			warning.scale = Vector2.ONE * scale_at(crow.target_lane)
			warning.z_index = sort_order(crow.target_lane) + 1
			warning.queue_redraw()
	var half_screen := get_viewport_rect().size.x * .5
	for i in _traffic.size():
		var boat = level.canal_traffic.boats[i]
		var art := _traffic[i]
		var depth := scale_at(boat.lane)
		var at := project_point(Vector2(boat.along, boat.water_y), boat.lane)
		# The scenery plate fits both exterior banks into the visible water.
		# Match its gentler vertical perspective beyond the playable rows.
		at.y += boat.lane * .21
		art.visible = boat.active and absf(at.x - level.camera.position.x) < half_screen + boat.width * depth * .5
		if art.visible:
			art.position = at
			art.scale = Vector2.ONE * (boat.width * depth / TrafficArt.FLOTILLA.get_width())
			art.rotation = boat.roll
			TrafficArt.gesture(boat, art.material)
	for top in _tops:
		var lane: float = level.depth.lane_at(top.body)
		var far_edge: float = lane + level.depth.half_width(top.body)
		var x: float = top.body.position.x if top.body is Boat else top.body.position.x + top.body.width * .5
		# Perspective makes a distant deck narrower around the camera center.
		# Cull its full longitudinal span before allocating the paint polygons.
		top.visible = absf(x - level.camera.position.x) < half_screen / scale_at(far_edge) + top.body.width * .5 + 24.0
		if top.visible:
			top.z_index = sort_order(far_edge) - 2
			top.material = occluding_material if far_edge < across - 3.0 else null
			top.queue_redraw()
	var floor_y: float = level.depth.ground_y_at(feet.x, across, feet.y)
	shadow.visible = level.player.visible
	shadow.position = project_point(Vector2(feet.x, floor_y), across)
	shadow.z_index = sort_order(across) + 1
	shadow.on_water = floor_y >= level.WATER_LINE
	var size_factor := scale_at(across) * clampf(1.0 - (floor_y - feet.y) / 520.0, .60, 1.0)
	shadow.scale = Vector2(size_factor, size_factor * .27)
	shadow.queue_redraw()
	splash.visible = level._splash_left > 0
	if splash.visible:
		splash.position = project_point(level._splash_at, level._splash_lane)
		splash.scale = Vector2.ONE * scale_at(level._splash_lane)
		splash.z_index = sort_order(level._splash_lane) + 2
		splash.queue_redraw()

class CrowWarning extends Node2D:
	var crow: Crow

	func _draw() -> void:
		crow.draw_warning(self)

class WaterMiss extends Node2D:
	var level

	func _draw() -> void:
		level.draw_miss(self, Vector2.ZERO)

class Awning extends Node2D:
	var boat: Boat

	func _ready() -> void:
		set_process(boat.has_flower)

	func _process(_delta: float) -> void:
		if is_visible_in_tree(): queue_redraw()

	func _draw() -> void:
		boat.draw_awning(self)

class DeckTop extends Node2D:
	var stage
	var body: Node2D
	var white := PackedColorArray([Color.WHITE])

	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _draw() -> void:
		var deck: PackedVector2Array = stage.surface_polygon(body)
		var boat := body as Boat
		var length: float = body.width / (240.0 if boat else 160.0)
		var breadth: float = stage.level.depth.half_width(body) * 2.0 / 160.0
		var uv := PackedVector2Array([Vector2.ZERO, Vector2(length, 0), Vector2(length, breadth), Vector2(0, breadth)])
		draw_polygon(deck, white, uv, CEDAR if boat else STONE)
		if boat:
			# The bow and stern continue around the footprint to the other bank.
			for i in [0, 1]:
				var near: Vector2 = deck[3 - i]
				var far: Vector2 = deck[i]
				# An end aligns exactly with the camera center as it passes.
				# Two strokes retain the painted rim even when it is edge-on.
				draw_line(far + Vector2.DOWN * 3, near + Vector2.DOWN * 3, Color("#26596a"), 5, true)
				draw_line(far, near, Color("#ecb365"), 3, true)
		draw_line(deck[0], deck[1], Color("#e0c692"), 3, true)
		draw_line(deck[0], deck[3], Color("#c5a273"), 2, true)
		draw_line(deck[1], deck[2], Color("#c5a273"), 2, true)
		if not boat: return
		var roof: PackedVector2Array = stage.surface_polygon(body, true)
		var patch := boat.brocade_uv
		var cloth := PackedVector2Array([patch.position, Vector2(patch.end.x, patch.position.y),
			patch.end, Vector2(patch.position.x, patch.end.y)])
		draw_polygon(roof, white, cloth, boat.motif_painting)
		draw_line(roof[0], roof[1], Color("#ffe5ab"), 2, true)
		draw_line(roof[0], roof[3], Color("#edc279"), 2, true)
		draw_line(roof[3], roof[2], Color("#ffe8b8"), 3, true)

class FootShadow extends Node2D:
	var on_water := false

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 22, Color("#16363274"), true, -1, true)
		if on_water:
			draw_arc(Vector2.ZERO, 24, .20, 2.70, 16, Color("#c1e5dba8"), 3.5, true)
		else:
			draw_circle(Vector2.ZERO, 13, Color("#1d372652"), true, -1, true)
