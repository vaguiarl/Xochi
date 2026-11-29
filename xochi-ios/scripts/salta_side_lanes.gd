extends Node2D
## The band shows the usable width of the approaching landing, the gold pip
## Xochi's lane. An active roof or basket uses its own narrower interval.
var level

func _ready() -> void:
	z_index = 4

func _process(_delta: float) -> void:
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	# Draw behind the opaque canal during its one warm frame as well.
	if not level.player.canal_controls or (not level.manual_view and not level.depth.active): return
	var feet: Vector2 = level.player.position
	var landing: Node2D
	var nearest := 700.0
	var origin := Vector2.ZERO
	for boat in level.boats.values():
		var distance: float = boat.position.x - boat.width * .5 - feet.x
		if distance < -boat.width * .72 or distance >= nearest: continue
		nearest = distance
		landing = boat
		origin = boat.position + Vector2(0, 31)
	for quay in level.quays:
		var distance: float = quay.position.x - feet.x
		if distance < -quay.width * .45 or distance >= nearest: continue
		nearest = distance
		landing = quay
		origin = quay.position + Vector2(minf(94, quay.width * .5), 31)
	if level.flower_delivery and level.delivery_leg in [1, 3]:
		var counter_index: int = level.delivery_leg >> 1
		var counter: Rect2 = level.delivery_counters[counter_index]
		var quay = level.quays[1] if counter_index == 0 else level.quays.back()
		# A player can steer back into a missed basket while still on the quay.
		if quay == landing or (feet.x >= quay.position.x and feet.x <= quay.position.x + quay.width):
			origin = Vector2(counter.get_center().x, quay.position.y + 31)
			_draw_band(origin, counter.position.y, counter.end.y)
			return
	if not landing: return
	var lane: float = level.depth.lane_at(landing)
	var width: float = level.depth.half_width(landing)
	if level.flower_delivery and level.delivery_leg in [0, 2]:
		var id: String = level.delivery_boat_ids[level.delivery_leg >> 1]
		if id in level.roof_pickups and landing == level.boats[id]:
			width *= level.depth.CANOPY_WIDTH
			origin = landing.position + Vector2((landing.roof_span.x + landing.roof_span.y) * .5, landing.roof_y + 12)
	width += level.depth.FOOT_EDGE
	_draw_band(origin, lane - width, lane + width)

func _draw_band(origin: Vector2, left: float, right: float) -> void:
	var ruler := 68.0
	var scale_x: float = ruler / level.depth.BANK
	var a := origin + Vector2(left * scale_x, 0)
	var b := origin + Vector2(right * scale_x, 0)
	var pip := origin + Vector2(level.depth.lateral * scale_x, 0)
	draw_line(origin - Vector2(ruler, 0), origin + Vector2(ruler, 0), Color("#1c3c45"), 11, true)
	draw_line(a, b, Color("#84e1d0"), 8, true)
	draw_circle(pip, 7, Color("#403923"), true, -1, true)
	draw_circle(pip, 4.6, Color("#ffe198"), true, -1, true)
