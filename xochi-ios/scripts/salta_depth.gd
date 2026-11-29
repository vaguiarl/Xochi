extends RefCounted
## Salta's longitudinal track and jump remain in its existing 2D physics world.
## This second horizontal axis controls which of those painted surfaces can
## actually support Xochi. Camera changes never reload or reposition her body.
const CANOPY_WIDTH := .78
const FOOT_EDGE := 5.0
const BANK := 235.0
const STRAFE_SPEED := 235.0
const STRAFE_ACCEL := 1300.0
const STRAFE_BRAKE := 1550.0

var active := false
var lateral := 0.0
var lateral_velocity := 0.0
var _stick := Vector2.ZERO
var _level
var _player: CharacterBody2D
var _surface_lanes: Dictionary = {}
var _foe_lanes: Dictionary = {}
var _boat_roofs: Dictionary = {}
var _excluded: Dictionary = {}
var _roof_original: Dictionary = {}
var _previous_exit_x := INF
var _previous_support: PhysicsBody2D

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
	for i in level.crows.size():
		_foe_lanes[level.crows[i]] = Vector2(-52 if i == 0 else 42, 38)
	for i in level.moths.size():
		_foe_lanes[level.moths[i]] = Vector2(45 if i == 0 else -22, 47)
	for flier in level.kites:
		_foe_lanes[flier] = Vector2(0, 43)

func lane_at(body: Node) -> float:
	return _lane(body).x

func half_width(body: Node) -> float:
	return _lane(body).y

func _lane(body: Node) -> Vector2:
	# Musicians are children of their boat or quay and travel in its lane.
	while body != null and body != _level:
		if _surface_lanes.has(body): return _surface_lanes[body]
		if _foe_lanes.has(body): return _foe_lanes[body]
		body = body.get_parent()
	return Vector2(0, 45)

func on_lane(body: Node) -> bool:
	if not active: return true
	var section := _lane(body)
	return absf(lateral - section.x) <= section.y + FOOT_EDGE

func set_active(enabled: bool) -> void:
	if enabled == active or not is_instance_valid(_player): return
	_stick = Vector2.ZERO
	lateral_velocity = 0
	_player.set_pad_direction(0)
	if enabled:
		var support := standing_surface()
		if support != null:
			var standing_width := half_width(support)
			if _boat_roofs.has(support) and support.on_roof(_player.position):
				standing_width *= CANOPY_WIDTH
			if support != _previous_support or absf(lateral - lane_at(support)) > standing_width:
				lateral = lane_at(support)
		elif absf(_player.position.x - _previous_exit_x) > 10:
			lateral = _route_at(_player.position.x)
		active = true
		for roof: CollisionShape2D in _boat_roofs.values():
			_roof_original[roof] = roof.disabled
		_update_colliders(true)
	else:
		_previous_support = standing_surface()
		_previous_exit_x = _player.position.x
		active = false
		for body: PhysicsBody2D in _excluded:
			_player.remove_collision_exception_with(body)
		_excluded.clear()
		for roof: CollisionShape2D in _roof_original:
			roof.disabled = _roof_original[roof]
		_roof_original.clear()

func steer(lateral_axis: float, forward_axis: float) -> void:
	_stick = Vector2(lateral_axis, forward_axis).limit_length(1) if active else Vector2.ZERO
	if active:
		_set_forward(_stick.y)

func _set_forward(axis: float) -> void:
	if _level.auto_run:
		if not _level.auto_run_started:
			axis = 0.0
		elif axis > -0.4:
			axis = 1.0
		elif axis >= -0.8:
			axis = 0.0
		else:
			# A moderate pull holds position, a deep pull backs up to recover.
			axis = -inverse_lerp(0.8, 1.0, -axis)
	_player.set_pad_direction(axis if _player.active else 0.0)

func before_physics(delta: float) -> void:
	if not active or not _player.active or _level.retrying: return
	var world_steering: bool = _player.one_hand_controls or (_level.auto_run and _player._touch_swiped)
	var steering: Vector2 = _player.canal_gesture_axis if world_steering else _stick
	var axis := steering.x
	if is_zero_approx(axis) and not _player._keyboard_blocked:
		var right := Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
		var left := Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
		axis = float(right) - float(left)
	var target_speed := axis * STRAFE_SPEED
	var rate := STRAFE_BRAKE if is_zero_approx(axis) else STRAFE_ACCEL
	lateral_velocity = move_toward(lateral_velocity, target_speed, rate * delta)
	lateral = clampf(lateral + lateral_velocity * delta, -BANK, BANK)
	if absf(lateral) >= BANK and signf(lateral_velocity) == signf(lateral):
		lateral_velocity = 0
	_set_forward(steering.y)
	_update_colliders(false)

func reset_to_checkpoint() -> void:
	_stick = Vector2.ZERO
	lateral_velocity = 0
	var support: Node = _level.quays[0]
	for quay: Node in _level.checkpoint_quays:
		if _level.checkpoint_quays[quay] == _level.checkpoint:
			support = quay
			break
	lateral = lane_at(support)
	_previous_support = null
	_previous_exit_x = INF
	if active:
		_player.set_pad_direction(0)
		_update_colliders(true)

func ground_y_at(x: float, z: float, feet_y := -INF) -> float:
	var floor_y: float = _level.WATER_LINE
	for body: PhysicsBody2D in _surface_lanes:
		var lane: Vector2 = _surface_lanes[body]
		if absf(z - lane.x) > lane.y + FOOT_EDGE: continue
		var span := _longitudinal_span(body)
		if x < span.x or x > span.y: continue
		var deck := body.position.y
		if deck >= feet_y - 6: floor_y = minf(floor_y, deck)
		if _boat_roofs.has(body) and absf(z - lane.x) <= lane.y * CANOPY_WIDTH + FOOT_EDGE:
			var roof_span: Vector2 = body.roof_span
			var local_x := x - body.position.x
			var roof_y: float = deck + body.roof_y
			if local_x >= roof_span.x and local_x <= roof_span.y and roof_y >= feet_y - 6:
				floor_y = minf(floor_y, roof_y)
	return floor_y

func _update_colliders(force: bool) -> void:
	for body: PhysicsBody2D in _surface_lanes:
		var lane: Vector2 = _surface_lanes[body]
		var offset := absf(lateral - lane.x)
		var allow := offset <= lane.y + FOOT_EDGE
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
			var disabled: bool = _roof_original.get(roof, false) or offset > lane.y * CANOPY_WIDTH + FOOT_EDGE
			if roof.disabled != disabled: roof.disabled = disabled

func _longitudinal_span(body: PhysicsBody2D) -> Vector2:
	var left: float = body.position.x - body.width * .5 if _boat_roofs.has(body) else body.position.x
	return Vector2(left, left + body.width)

func standing_surface() -> PhysicsBody2D:
	if not _player.is_on_floor(): return null
	for i in _player.get_slide_collision_count():
		var hit := _player.get_slide_collision(i)
		var body := hit.get_collider() as PhysicsBody2D
		if hit.get_normal().y < -.65 and _surface_lanes.has(body): return body
	# A stationary floor-snapped tick can have no slide hits.
	var ignored: Array[RID] = [_player.get_rid()]
	if active:
		for body: PhysicsBody2D in _excluded:
			ignored.append(body.get_rid())
	var ray := PhysicsRayQueryParameters2D.create(_player.position - Vector2(0, 3),
			_player.position + Vector2(0, 8), 1, ignored)
	var collider = _player.get_world_2d().direct_space_state.intersect_ray(ray).get("collider")
	return collider if _surface_lanes.has(collider) else null

func _route_at(x: float) -> float:
	# Entering in midair from the flat view puts Xochi on the line between the
	# adjacent painted surfaces. A rapid out-and-back toggle keeps her lane.
	var previous = null
	var following = null
	var nearest_left := -INF
	var nearest_right := INF
	for body: PhysicsBody2D in _surface_lanes:
		var span := _longitudinal_span(body)
		if x >= span.x and x <= span.y: return lane_at(body)
		if span.y < x and span.y > nearest_left:
			nearest_left = span.y
			previous = body
		if span.x > x and span.x < nearest_right:
			nearest_right = span.x
			following = body
	if previous == null: return lane_at(following)
	if following == null: return lane_at(previous)
	return lerpf(lane_at(previous), lane_at(following), inverse_lerp(nearest_left, nearest_right, x))
