extends SceneTree
## Smoke-test the first queries against new, re-enabled and moved 2D shapes.

var _owned: Array[RID] = []
var _probe: RID

func _initialize() -> void:
	run.call_deferred()

func _rectangle(half_extents: Vector2) -> RID:
	var shape := PhysicsServer2D.rectangle_shape_create()
	PhysicsServer2D.shape_set_data(shape, half_extents)
	_owned.append(shape)
	return shape

func _body(mode: PhysicsServer2D.BodyMode, at: Vector2, shape: RID, one_way := false) -> RID:
	var body := PhysicsServer2D.body_create()
	_owned.append(body)
	PhysicsServer2D.body_set_mode(body, mode)
	PhysicsServer2D.body_set_state(body, PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0, at))
	PhysicsServer2D.body_add_shape(body, shape)
	if one_way:
		PhysicsServer2D.body_set_shape_as_one_way_collision(body, 0, true, 1.0)
	PhysicsServer2D.body_set_space(body, root.world_2d.space)
	return body

func _expect(at: Vector2, motion: Vector2, expected: RID, label_: String) -> bool:
	var params := PhysicsTestMotionParameters2D.new()
	params.from = Transform2D(0, at)
	params.motion = motion
	var result := PhysicsTestMotionResult2D.new()
	var hit := PhysicsServer2D.body_test_motion(_probe, params, result)
	if hit == expected.is_valid() and (not hit or result.get_collider_rid() == expected):
		return true
	push_error("Shape registration failed at " + label_)
	_finish(1)
	return false

func _finish(status: int) -> void:
	_owned.reverse()
	for rid in _owned:
		PhysicsServer2D.free_rid(rid)
	quit(status)

func run() -> void:
	var deck := _rectangle(Vector2(22, 3))
	var feet := _rectangle(Vector2(4, 4))
	var quay := _body(PhysicsServer2D.BODY_MODE_STATIC, Vector2(0, 50), deck)
	var boat := _body(PhysicsServer2D.BODY_MODE_KINEMATIC, Vector2(120, 50), deck, true)
	_probe = _body(PhysicsServer2D.BODY_MODE_KINEMATIC, Vector2(-200, 0), feet)
	var fall := Vector2(0, 65)
	if not _expect(Vector2.ZERO, fall, quay, "new static quay"): return
	if not _expect(Vector2(120, 0), fall, boat, "new one-way deck"): return
	if not _expect(Vector2(120, 88), -fall, RID(), "jump through deck"): return
	PhysicsServer2D.body_set_shape_disabled(boat, 0, true)
	if not _expect(Vector2(120, 0), fall, RID(), "disabled deck"): return
	PhysicsServer2D.body_set_shape_disabled(boat, 0, false)
	if not _expect(Vector2(120, 0), fall, boat, "re-enabled deck"): return
	PhysicsServer2D.body_set_state(boat, PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0, Vector2(210, 50)))
	await physics_frame
	await physics_frame
	if not _expect(Vector2(120, 0), fall, RID(), "vacated berth"): return
	if not _expect(Vector2(210, 0), fall, boat, "moving deck at new berth"): return
	PhysicsServer2D.body_set_mode(boat, PhysicsServer2D.BODY_MODE_STATIC)
	if not _expect(Vector2(210, 0), fall, boat, "deck changed to static"): return
	PhysicsServer2D.body_set_mode(boat, PhysicsServer2D.BODY_MODE_KINEMATIC)
	if not _expect(Vector2(210, 0), fall, boat, "deck changed back to kinematic"): return
	print("[ShapeRegistration] PASS first collision, one-way jump, disable, re-enable, moving deck and body mode change.")
	_finish(0)
