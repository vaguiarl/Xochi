extends "res://tests/one_hand_delivery_spec.gd"
## A single thumb takes the first marigolds from La Fiesta to El Sol. A
## camera cut in flight, a cross-row landing and a jump short of a boat
## exercise the same geometry with the shipping one-hand controls.

# Read the draw transforms at the end of a real render update. A
# process_frame signal fires before the side stage's _process.
class PresentObserver extends Node:
	signal presented

	func _ready() -> void:
		process_priority = 1000

	func _process(_delta: float) -> void:
		presented.emit()

var observer: PresentObserver

var recording := false
var passed_between_boats := false

func trial_start() -> void:
	recording = false
	release_thumb()
	desired = Vector2.ZERO
	strafe_speed = 0
	down = false
	jumps = 0
	hyper_jumps = 0
	change_scene_to_file("res://flower_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	connect_jumps()
	observer = PresentObserver.new()
	level.add_child(observer)
	steering_anchor = Vector2(500, 460)
	jump_anchor = steering_anchor
	for i in 36: await step()

func projection_table() -> void:
	var side = level.side_stage
	var samples := PackedStringArray()
	for lane: float in [-152, -76, 0, 76, 152]:
		var airborne: Vector2 = side.project_point(Vector2(320, 348), lane)
		var at_deck: Vector2 = side.project_point(Vector2(320, 548), lane)
		samples.append("%d,%d,%d" % [roundi(side.scale_at(lane) * 1000),
				roundi(airborne.y * 100), roundi(at_deck.y * 100)])
	print("[SideProjection] ", " ".join(samples))

func verify_pose() -> bool:
	var side = level.side_stage
	var lane: float = level.depth.lateral
	var pose: Node2D = side.slices[player]
	var expected: Vector2 = side.project_point(player.position, lane)
	var projected: Vector2 = pose.to_global(player.position)
	if not check(pose.is_visible_in_tree() and projected.distance_to(expected) < .5
			and absf(pose.global_scale.y - side.scale_at(lane)) < .001,
			"The visible rider must follow her physical lane %.2f and feet %s (got %s)" % [
				lane, expected, projected]): return false
	var floor_y: float = level.depth.ground_y_at(player.position.x, lane, player.position.y)
	var shadow: Vector2 = side.project_point(Vector2(player.position.x, floor_y), lane)
	if not check(side.shadow.is_visible_in_tree() and side.shadow.position.distance_to(shadow) < .5
			and side.shadow.on_water == (floor_y >= level.WATER_LINE),
			"The landing shadow must identify the water, deck or roof beneath the current lane"): return false
	if not player.is_on_floor() and absf(level.depth.lateral_velocity) > 50:
		if absf(lane) < 12:
			var foreground: Node2D = side.slices[level.boats.fiesta]
			var background: Node2D = side.slices[level.boats.sol]
			if not check(foreground.z_index > pose.z_index and pose.z_index > background.z_index
					and foreground.global_scale.y > pose.global_scale.y and pose.global_scale.y > background.global_scale.y,
					"An airborne Xochi in the middle must draw between the near and far boats"): return false
			passed_between_boats = true
	return true

func verify_deck(body: Node2D) -> bool:
	var side = level.side_stage
	var lane: float = level.depth.lane_at(body)
	var half: float = level.depth.half_width(body)
	var roof: bool = body.on_roof(player.position)
	var corners: PackedVector2Array = side.surface_polygon(body, roof)
	var top: float = body.position.y + (body.roof_y if roof else 0.0)
	var left: float = body.position.x + (body.roof_span.x if roof else -body.width * .5)
	if roof: half *= level.depth.CANOPY_WIDTH
	var feet: Vector2 = side.project_point(player.position, level.depth.lateral)
	return check(absf(player.position.y - top) < 2.0
			and corners[3].distance_to(side.project_point(Vector2(left, top), lane - half)) < .5
			and corners[0].distance_to(side.project_point(Vector2(left, top), lane + half)) < .5
			and Geometry2D.is_point_in_polygon(feet, corners),
			"The painted hull or canopy must contain Xochi's actual grounded feet on " + body.name)

# One axis-aligned screen swipe per intent. The driver never chooses a depth
# coordinate, reads the destination lane to steer, or moves a physics body.
func stride(direction: int) -> void:
	release_thumb()
	touch(steering_anchor, true)
	drag(steering_anchor + Vector2.RIGHT * direction * 72)

func step() -> void:
	await physics_frame
	await process_frame
	if recording and not failed:
		await observer.presented
		if not level.depth.active and not level.retrying: verify_pose()

func walk_to_x(target: float, direction: int) -> bool:
	stride(direction)
	for i in 220:
		await step()
		if failed or level.retrying: break
		if (player.position.x - target) * direction >= 0: return true
	return check(false, "Thumb could not reach takeoff at %.1f" % target)

func play_jump_to(deck: Node2D, twice := false) -> bool:
	var before := jumps
	jump()
	for i in 120:
		await step()
		if level.retrying or failed: break
		if down and player.position.x >= deck.position.x - 70: release_thumb()
		if twice and i == 19:
			if not check(not player.is_on_floor() and jumps == before + 1,
					"The second vertical flick must happen in flight"): return false
			jump()
		if i > 3 and standing_on(deck):
			return check(jumps == before + (2 if twice else 1) and hyper_jumps == 0,
					"Only ordinary thumb jumps should reach " + deck.name)
	return check(false, "The running jump must reach " + deck.name)

func climb_aboard() -> void:
	var fiesta: Node2D = level.boats.fiesta
	if not await walk_to_x(315, 1): return
	release_thumb()
	await next_cue(level.crows[0], &"recover")
	if failed: return
	stride(1)
	if not await play_jump_to(fiesta): return
	if not await walk_to_x(fiesta.position.x + 18, 1): return
	release_thumb()
	for i in 12: await step()
	check(standing_on(fiesta) and level.delivery_leg == 1, "Collect the marigolds aboard La Fiesta")

func cross_rows() -> bool:
	var fiesta: Node2D = level.boats.fiesta
	var sol: Node2D = level.boats.sol
	await next_cue(level.calabrijas[0], &"recover")
	if failed or not await walk_to_x(fiesta.position.x + 15, 1): return false
	if not await play_jump_to(sol, true): return false
	release_thumb()
	for i in 8: await step()
	return check(standing_on(sol) and absf(level.depth.lane_at(fiesta) - level.depth.lane_at(sol)) > 90
			and level.misses == 0 and level.delivery_leg == 1 and passed_between_boats,
			"Cross two distinct painted rows with rightward travel and two vertical flicks") and verify_deck(sol)

func cut_in_air() -> bool:
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	stride(1)
	jump()
	for i in 6: await step()
	var before := player.position
	var speed := player.velocity
	var lane: float = level.depth.lateral
	var air: bool = player._air_jump_available
	var clock_time: float = level.delivery_elapsed
	tap("CanalView", 2)
	if not check(level.depth.active and not player.is_on_floor() and player.position == before
			and player.velocity == speed and level.depth.lateral == lane and player._air_jump_available == air
			and level.delivery_elapsed == clock_time and level.music.get_stream_playback() == song
			and player._touch_index == FINGER, "The held jump must survive the midair cut"): return false
	for i in 4: await step()
	if not check(player.position.x > before.x and player.position.y < before.y
			and player._air_jump_available == air, "The original jump continues under the rear camera"): return false
	tap("CanalView", 2)
	jump()
	await step()
	return check(not level.depth.active and not player._air_jump_available and player.velocity.y < 0
			and level.music.get_stream_playback() == song, "Spend the remaining air jump back in side view")

func short_jump() -> bool:
	# Jump back from Fiesta toward the quay. Lift early to leave the
	# landing short, while the target is still ahead across open water.
	var fiesta: Node2D = level.boats.fiesta
	var quay: Node2D = level.quays[0]
	stride(-1)
	for i in 100:
		await step()
		if level.retrying: break
		if player.position.x <= fiesta.position.x + 18 and standing_on(fiesta): break
	if not check(standing_on(fiesta), "The short jump must start on Fiesta"): return false
	jump()
	var crossed_edge := false
	for i in 120:
		await step()
		if level.retrying: break
		if down and player.position.x <= quay.position.x + quay.width + 165: release_thumb()
		if player.position.x < fiesta.position.x - fiesta.width * .5 - 16: crossed_edge = true
	if not check(crossed_edge and level.retrying and level._miss_kind == &"water"
			and player.position.x > quay.position.x + quay.width,
			"A jump short of the quay must fall into the water between the two hulls"): return false
	return true

func check_opening_footprints() -> bool:
	var fiesta: Node2D = level.boats.fiesta
	var deck_x: float = fiesta.position.x - fiesta.width * .5 + 20
	var water_x: float = (level.quays[0].position.x + level.quays[0].width + deck_x - 20) * .5
	var lane: float = level.depth.lane_at(fiesta)
	var other: float = level.depth.lane_at(level.boats.sol)
	var rear: bool = level.depth.active
	return check(is_equal_approx(level.depth.ground_y_at(deck_x, lane), fiesta.position.y)
			and is_equal_approx(level.depth.ground_y_at(deck_x, other), level.WATER_LINE if rear else fiesta.position.y)
			and is_equal_approx(level.depth.ground_y_at(water_x, lane), level.WATER_LINE)
			and is_equal_approx(level.depth.ground_y_at(water_x, other), level.WATER_LINE),
			"Fiesta's side footprint spans both painted rows; the open water stays between platforms")

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	await trial_start()
	if not check_opening_footprints(): return
	tap("CanalView", 2)
	if not check_opening_footprints(): return
	projection_table()
	recording = true
	await climb_aboard()
	if failed or not verify_deck(level.boats.fiesta): return
	if not await cross_rows(): return
	if not await cut_in_air(): return
	await trial_start()
	tap("CanalView", 2)
	await climb_aboard()
	if failed: return
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	if not await short_jump(): return
	var playhead: float = level.music.get_playback_position()
	var elapsed: float = level.delivery_elapsed
	var ticks := 0
	while level.retrying and ticks < 30:
		OS.delay_msec(7)
		await step()
		ticks += 1
	if not check(ticks > 0 and ticks < 20 and not level.retrying and not level.depth.active
			and level.delivery_leg == 1 and level.music.get_stream_playback() == song
			and level.music.get_playback_position() > playhead and level.delivery_elapsed > elapsed,
			"Retry preserves chosen view, picked flowers and advancing Salta vocal"): return
	print("[SideRows] PASS side swipes and double jumps across two painted rows, live midair cut, short jump and %d-tick retry." % ticks)
	await shutdown()
