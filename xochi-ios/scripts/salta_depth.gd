extends RefCounted
## Salta's longitudinal track and jump remain in its existing 2D physics world.
## In the rear camera the player steers across the canal. The side camera
## plays on a flat plane and carries the rider's painted row between decks.
const Crow := preload("res://scripts/salta_crow.gd")
const CANOPY_WIDTH := .78
const FOOT_EDGE := 5.0
const BANK := 235.0
const STRAFE_SPEED := 235.0
const STRAFE_ACCEL := 1300.0
const STRAFE_BRAKE := 1550.0
const SIDE_FOLLOW_SPEED := 600.0

var active := false # Which view is on screen.
var lanes_enabled := false # Shared by both views.
var lateral := 0.0
var previous_lateral := 0.0
var lateral_velocity := 0.0
var _stick := Vector2.ZERO
var _level
var _player: CharacterBody2D
var _surface_lanes: Dictionary = {}
var _foe_lanes: Dictionary = {}
var _boat_roofs: Dictionary = {}
var _excluded: Dictionary = {}
var _roof_original: Dictionary = {}
var _has_cross_traffic := false

func build(level) -> void:
	_level = level
	_player = level.player
	for i in level.quays.size():
		var quay: PhysicsBody2D = level.quays[i]
		var original: Vector2 = [Vector2(0,166), Vector2(18,138), Vector2(0,160)][mini(i,2)]
		_surface_lanes[quay] = level.canal_lanes.get(String(quay.name), original)
	var boat_plan := {"fiesta":Vector2(-70,50), "sol":Vector2(78,55),
			"amor":Vector2(87,48), "luna":Vector2(-75,50)}
	for id in level.boats:
		var boat: PhysicsBody2D = level.boats[id]
		_surface_lanes[boat] = level.canal_lanes.get(id, boat_plan.get(id, Vector2(0,55)))
		_boat_roofs[boat] = boat.get_node("Canopy")
		if boat.cross_drift != 0.0: _has_cross_traffic = true
	for crow in level.crows:
		_foe_lanes[crow] = Vector2(crow.home_lane, 38)
	for i in level.moths.size():
		_foe_lanes[level.moths[i]] = Vector2(45 if i == 0 else -22, 47)
	for skull in level.calabrijas:
		_foe_lanes[skull] = Vector2(skull.home_lane, 32)
	for flier in level.kites:
		_foe_lanes[flier] = Vector2(0, 43)

func lane_at(body: Node, seconds_ahead := 0.0) -> float:
	return _lane(body, seconds_ahead).x

func half_width(body: Node) -> float:
	return _lane(body).y

func _lane(body: Node, seconds_ahead := 0.0) -> Vector2:
	# Musicians are children of their boat or quay and travel in its lane.
	while body != null and body != _level:
		if _surface_lanes.has(body):
			var lane: Vector2 = _surface_lanes[body]
			if _has_cross_traffic and _boat_roofs.has(body) and body.cross_drift != 0.0:
				lane.x += body.cross_offset_at(body.clock + seconds_ahead)
			return lane
		if _foe_lanes.has(body):
			var lane: Vector2 = _foe_lanes[body]
			if body is Crow:
				lane.x += body.lane_offset
			return lane
		body = body.get_parent()
	return Vector2(0, 45)

func on_lane(body: Node) -> bool:
	if not lanes_enabled or not active: return true
	var section := _lane(body)
	return absf(lateral - section.x) <= section.y + FOOT_EDGE

func enable_lanes() -> void:
	if lanes_enabled: return
	lanes_enabled = true
	for roof: CollisionShape2D in _boat_roofs.values():
		_roof_original[roof] = roof.disabled
	_update_colliders(true)

func steer(lateral_axis: float, forward_axis: float) -> void:
	_stick = Vector2(lateral_axis, forward_axis).limit_length(1) if lanes_enabled else Vector2.ZERO
	if lanes_enabled and active:
		_set_forward(_stick.y)

func _set_forward(axis: float) -> void:
	_player.set_pad_direction(_player.auto_stride(axis) if _player.active else 0.0)

func before_physics(delta: float) -> void:
	previous_lateral = lateral
	if not lanes_enabled or not _player.active or _level.retrying: return
	# Longitudinal motion is carried by the physical deck. Carry its
	# cross-canal step as well while the rider has grounded feet on it.
	var ride: PhysicsBody2D
	if _has_cross_traffic and _player.is_on_floor() and _player.velocity.y >= 0.0:
		ride = standing_surface()
		if ride and _boat_roofs.has(ride) and ride.cross_drift != 0.0:
			lateral += ride.cross_offset_at(ride.clock + delta) - ride.cross_offset_at(ride.clock)
	var world_steering: bool = _player.one_hand_controls or (_level.auto_run and _player._touch_swiped)
	var steering: Vector2 = _player.canal_gesture_axis if world_steering else _stick
	# Pressing Auto-run at a timed launch should demonstrate the first
	# boarding. The player can steer away, jump early or take over at any time.
	var boarding: bool = _player.autorun_enabled and not _level.auto_run and _level.flower_delivery \
			and _level.delivery_leg < 2 and _level.checkpoint == 0 \
			and _player.position.x < _level.quays[0].position.x + _level.quays[0].width + 180
	if active:
		var axis := steering.x
		if is_zero_approx(axis) and not _player._keyboard_blocked:
			var right := Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
			var left := Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
			axis = float(right) - float(left)
		var braid: bool = _player.autorun_enabled and _level.mixed_delivery
		if (boarding or braid) and is_zero_approx(axis) and steering.y >= 0:
			var target: float = _level.auto_lane() if braid else lane_at(_level.boats[_level.delivery_boat_ids[0]])
			axis = clampf((target - lateral - lateral_velocity * .08) / 36.0, -1, 1)
		var pace: float = _player.run_pace if braid else 1.0
		var rate := STRAFE_BRAKE if is_zero_approx(axis) else STRAFE_ACCEL
		lateral_velocity = move_toward(lateral_velocity, axis * STRAFE_SPEED * pace, rate * pace * pace * delta)
		lateral = clampf(lateral + lateral_velocity * delta, -BANK, BANK)
		if absf(lateral) >= BANK and signf(lateral_velocity) == signf(lateral):
			lateral_velocity = 0
		_set_forward(steering.y)
	else:
		# Only the painted row moves. Horizontal movement and the whole jump
		# stay in the original physics world, even when the camera turns.
		var approach := _guided_lane()
		var next := move_toward(lateral, approach, minf(SIDE_FOLLOW_SPEED, absf(approach - lateral) * 13.0) * delta)
		lateral_velocity = (next - lateral) / delta
		lateral = next
	_update_colliders(false)
	if (_level.near_deck_hops or boarding) and _player.can_hop_to_deck():
		var source := ride if ride != null else standing_surface()
		if _level.near_deck_hops or source == _level.quays[0]:
			_try_deck_hop(source)

func _try_deck_hop(source: PhysicsBody2D) -> void:
	if source == null or not on_lane(source): return
	var feet := _player.position
	var lip := _longitudinal_span(source).y
	if feet.x < lip - 14.0 or feet.x > lip + FOOT_EDGE: return
	if _boat_roofs.has(source) and source.on_roof(feet): return
	for boat in _boat_roofs:
		if boat == source: continue
		var gap := _longitudinal_span(boat).x - lip
		# Walk over adjoining hulls. Wide water and other lanes need a flick.
		if gap < 9.0 or gap > 186.0: continue
		var dy: float = boat.position.y - feet.y
		if dy < -13.0 or dy > 25.0: continue
		# At the short hop speed the existing jump gravity returns to deck
		# height in 0.58 s, descending at about 205 units/s.
		var flight := 0.58 + dy / 205.0
		var landing: Vector2 = boat.at_time(boat.clock + flight) if not boat.frozen else boat.position
		var landing_x := feet.x + _player.velocity.x * flight
		var half_deck: float = boat.width * 0.5 - 18.0
		var longer_boarding_hop := false
		if (landing_x < landing.x - half_deck and not active and _level.flower_delivery
				and _level.delivery_index == 0 and source == _level.quays[0] and boat.boat_id == "fiesta"):
			# La Fiesta can recede beyond the walking arc while the tutorial
			# promises a single swipe. Push off a little higher on this quay.
			flight = 0.73 + dy / 262.0
			landing = boat.at_time(boat.clock + flight) if not boat.frozen else boat.position
			landing_x = feet.x + _player.velocity.x * flight
			longer_boarding_hop = true
		if absf(landing_x - landing.x) > half_deck: continue
		if active and absf(lateral - lane_at(boat, flight)) > half_width(boat) - FOOT_EDGE: continue
		_player.hop_to_deck(longer_boarding_hop)
		return

func reset_to_checkpoint() -> void:
	_stick = Vector2.ZERO
	lateral_velocity = 0
	var support: Node = _level.quays[0]
	for quay: Node in _level.checkpoint_quays:
		if _level.checkpoint_quays[quay] == _level.checkpoint:
			support = quay
			break
	lateral = lane_at(support)
	previous_lateral = lateral
	if lanes_enabled:
		_player.set_pad_direction(0)
		_update_colliders(true)

func ground_y_at(x: float, z: float, feet_y := -INF) -> float:
	var floor_y: float = _level.WATER_LINE
	for body: PhysicsBody2D in _surface_lanes:
		var lane := _lane(body)
		if active and absf(z - lane.x) > lane.y + FOOT_EDGE: continue
		var span := _longitudinal_span(body)
		if x < span.x or x > span.y: continue
		var deck := body.position.y
		if deck >= feet_y - 6: floor_y = minf(floor_y, deck)
		if _boat_roofs.has(body) and not _roof_original.get(_boat_roofs[body], false) and (not active or absf(z - lane.x) <= lane.y * CANOPY_WIDTH + FOOT_EDGE):
			var roof_span: Vector2 = body.roof_span
			var local_x := x - body.position.x
			var roof_y: float = deck + body.roof_y
			if local_x >= roof_span.x and local_x <= roof_span.y and roof_y >= feet_y - 6:
				floor_y = minf(floor_y, roof_y)
	return floor_y

func _update_colliders(force: bool) -> void:
	for body: PhysicsBody2D in _surface_lanes:
		var lane := _lane(body)
		var offset := absf(lateral - lane.x)
		var allow := not active or offset <= lane.y + FOOT_EDGE
		if allow and _excluded.has(body) and not force:
			# Sliding in from the side below a deck must not pop Xochi onto it.
			var span := _longitudinal_span(body)
			var x := _player.position.x
			if x >= span.x - 14 and x <= span.y + 14 and _player.position.y > body.position.y + 5:
				allow = false
		if not allow and not _excluded.has(body):
			if not _player.get_collision_exceptions().has(body):
				_player.add_collision_exception_with(body)
				_excluded[body] = true
		elif allow and _excluded.has(body):
			_player.remove_collision_exception_with(body)
			_excluded.erase(body)
		if _boat_roofs.has(body):
			var roof: CollisionShape2D = _boat_roofs[body]
			var disabled: bool = _roof_original.get(roof, false) or (active and offset > lane.y * CANOPY_WIDTH + FOOT_EDGE)
			if roof.disabled != disabled: roof.disabled = disabled

func _longitudinal_span(body: PhysicsBody2D) -> Vector2:
	var left: float = body.position.x - body.width * .5 if _boat_roofs.has(body) else body.position.x
	return Vector2(left, left + body.width)

func standing_surface() -> PhysicsBody2D:
	if not _player.moved_since_reset or not _player.is_on_floor(): return null
	for i in _player.get_slide_collision_count():
		var hit := _player.get_slide_collision(i)
		var body := hit.get_collider() as PhysicsBody2D
		if hit.get_normal().y < -.65 and _surface_lanes.has(body): return body
	# A stationary floor-snapped tick can have no slide hits.
	var ignored: Array[RID] = [_player.get_rid()]
	if lanes_enabled:
		for body: PhysicsBody2D in _excluded:
			ignored.append(body.get_rid())
	var ray := PhysicsRayQueryParameters2D.create(_player.position - Vector2(0, 3),
			_player.position + Vector2(0, 8), 1, ignored)
	var collider = _player.get_world_2d().direct_space_state.intersect_ray(ray).get("collider")
	return collider if _surface_lanes.has(collider) else null

func _guided_lane() -> float:
	var footing := standing_surface()
	if footing: return lane_at(footing)
	# A pair of boats can overlap on screen. Aim for the highest deck under
	# the projected feet, just as a descending side-on jump would reach it.
	var x := _player.position.x + _player.velocity.x * .15
	var y := _player.position.y
	var highest := INF
	var landing: PhysicsBody2D
	for body: PhysicsBody2D in _surface_lanes:
		var span := _longitudinal_span(body)
		if x < span.x or x > span.y: continue
		var height := body.position.y
		if _boat_roofs.has(body) and not _roof_original.get(_boat_roofs[body], false):
			var roof: Vector2 = body.roof_span
			var roof_y: float = height + body.roof_y
			var local_x := x - body.position.x
			if local_x >= roof.x and local_x <= roof.y and roof_y >= y - FOOT_EDGE:
				height = roof_y
		if height >= y - FOOT_EDGE and height < highest:
			highest = height
			landing = body
	return lane_at(landing) if landing else _route_at(x)

func _route_at(x: float) -> float:
	# Interpolate between deck centers. Adjacent hulls can overlap along the
	# course while sitting on opposite banks; their order is still unambiguous.
	var previous: PhysicsBody2D
	var following: PhysicsBody2D
	var left := -INF
	var right := INF
	for body: PhysicsBody2D in _surface_lanes:
		var span := _longitudinal_span(body)
		var center := (span.x + span.y) * .5
		if center <= x and center > left:
			left = center
			previous = body
		if center > x and center < right:
			right = center
			following = body
	if previous == null: return lane_at(following)
	if following == null: return lane_at(previous)
	return lerpf(lane_at(previous), lane_at(following), inverse_lerp(left, right, x))
