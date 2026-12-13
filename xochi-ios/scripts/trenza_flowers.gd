extends Node2D
## Put the same bouquet on the canopy and Xochi's sash in the side-on run.
## All anchors belong to the actual boat, quay or player, so the transfer
## remains visible while both cameras overlap on approach and departure.
const PROPS := preload("res://assets/flower-run.webp")
var level
var pickups: Array[Sprite2D] = []
var fills: Array[Sprite2D] = []
var carried: Sprite2D
var signboard: Node2D
var previous_leg := -1

func build(game, pickup_marks: Array[Sprite3D], basket_marks: Array[Sprite3D]) -> void:
	level = game
	for i in pickup_marks.size():
		var boat: Node = game.boats[game.delivery_boat_ids[i]]
		var mark := pickup_marks[i].position
		pickups.append(_sprite(boat, i, 64, Vector2(-mark.z, -mark.y), mark.x))
		var quay: Node = game.quays[1] if i == 0 else game.quays.back()
		var at := Vector2(-basket_marks[i].position.z, 0)
		_sprite(quay, 2, 68, at, basket_marks[i].position.x)
		fills.append(_sprite(quay, i, 52, at + Vector2(1, -12), basket_marks[i].position.x))
	carried = _sprite(game.player, 0, 34, Vector2(-12, -17))
	if game.needs_delivery_sign():
		var sign := preload("res://scripts/first_boat_sign.gd").new()
		sign.name = "SideDeliverySign"
		sign.lettering = game.hud.race.body_font
		sign.z_index = 1200
		add_child(sign)
		signboard = sign
	_process(0)

func _sprite(parent: Node2D, frame: int, height: float, at: Vector2, lane_offset := 0.0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = PROPS
	sprite.hframes = 3
	sprite.frame = frame
	sprite.centered = false
	sprite.offset = Vector2(-128, -256)
	sprite.position = at
	sprite.scale = Vector2.ONE * (height / 256)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.z_index = 1
	sprite.set_meta(&"side_lane_offset", lane_offset)
	parent.add_child(sprite)
	return sprite

func _process(_delta: float) -> void:
	if not is_instance_valid(carried): return
	var leg: int = level.delivery_leg
	if leg != previous_leg:
		previous_leg = leg
		if signboard:
			signboard.boat_name = level.delivery_target_name()
			signboard.queue_redraw()
		for i in pickups.size():
			pickups[i].visible = leg <= i * 2
			fills[i].visible = leg >= i * 2 + 2
		carried.visible = leg == 1 or leg == 3
		carried.frame = 1 if leg == 3 else 0
	if carried.visible:
		carried.flip_h = level.player.facing < 0
		carried.position.x = -14.0 * level.player.facing
	if signboard and level.side_stage:
		signboard.visible = not level.depth.active and not level.finished and not level.retrying and leg < 4
		if signboard.visible:
			var mark := pickups[leg >> 1] if leg % 2 == 0 else fills[leg >> 1]
			var row: Node2D = level.side_stage.slices[mark]
			signboard.position = row.transform * (mark.position + Vector2(6, -88))
