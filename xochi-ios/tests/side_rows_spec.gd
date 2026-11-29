extends "res://tests/one_hand_delivery_spec.gd"
## A single thumb takes the first marigolds from La Fiesta to El Sol. A
## camera tap in flight and a deliberate jump into the empty row exercise
## the same crossing with different outcomes.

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
var compare_world := false
var reference: Array[Array] = []
var tick := 0
var cut_in_flight := false
var launch_lane := 0.0
var moving_poses := 0
var passed_between_boats := false

func trial_start() -> void:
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
		moving_poses += 1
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
	var corners: PackedVector2Array = side.surface_polygon(body)
	var feet: Vector2 = side.project_point(Vector2(player.position.x, body.position.y), level.depth.lateral)
	var near_x: float = body.position.x - body.width * .5
	return check(corners[3].distance_to(side.project_point(Vector2(near_x, body.position.y), lane - half)) < .5
			and corners[0].distance_to(side.project_point(Vector2(near_x, body.position.y), lane + half)) < .5
			and Geometry2D.is_point_in_polygon(feet, corners),
			"Xochi's physical footing must project inside the painted edges of " + body.name)

func crossing_state() -> Array:
	var deck: Node = level.depth.standing_surface()
	return [player.position, player.velocity, level.depth.lateral, level.depth.lateral_velocity,
			deck.name if deck else &"", player._air_jump_available, player.canal_gesture_axis,
			level.delivery_leg, level.delivery_elapsed, level.misses, level.boats.sol.position]

func step() -> void:
	await super()
	if not recording or failed: return
	await observer.presented
	if not level.depth.active and not verify_pose(): return
	var sample := crossing_state()
	if compare_world:
		if not check(tick < reference.size() and reference[tick] == sample,
				"Switching the side camera changed crossing tick %d" % tick): return
		if not cut_in_flight and not player.is_on_floor() and tick >= 16 and absf(level.depth.lateral_velocity) > 50:
			var song: AudioStreamPlayback = level.music.get_stream_playback()
			tap("CanalView", 2)
			if not check(level.depth.active and sample == crossing_state() and song == level.music.get_stream_playback(),
					"A held diagonal jump must continue under the canal camera"): return
			cut_in_flight = true
	else: reference.append(sample)
	tick += 1

func climb_aboard() -> void:
	var fiesta: Node2D = level.boats.fiesta
	await walk(320, level.depth.lane_at(fiesta))
	await next_cue(level.crows[0], &"recover")
	await land(fiesta, -63)
	await step()
	await walk(fiesta.position.x + 25, level.depth.lane_at(fiesta) + 18)
	check(standing_on(fiesta) and level.delivery_leg == 1, "Start the cross-row jump on La Fiesta with marigolds")

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	for pass_index in 3:
		await trial_start()
		tap("CanalView", 2)
		if pass_index == 0: projection_table()
		await climb_aboard()
		if failed or not verify_deck(level.boats.fiesta): return
		launch_lane = level.depth.lateral
		var destination: Node2D = level.boats.sol
		var song: AudioStreamPlayback = level.music.get_stream_playback()
		if pass_index < 2:
			recording = true
			tick = 0
			compare_world = pass_index == 1
			await land(destination, -70)
			recording = false
			if failed: return
			if not check(standing_on(destination) and absf(level.depth.lateral - launch_lane) > 90
					and level.delivery_leg == 1 and level.misses == 0
					and song == level.music.get_stream_playback(), "Land with the bouquet after changing rows in the air"): return
			if not verify_deck(destination): return
			if not compare_world and not check(moving_poses > 15 and passed_between_boats,
					"The moving figure must pass smoothly through the middle row during flight"): return
			if compare_world and not check(cut_in_flight and tick == reference.size(), "The mixed-view crossing must use the same number of ticks"): return
		else:
			# Aim along the same horizontal span as the good landing and
			# deliberately stay on the launch side of the water.
			jump()
			var crossed_bow := false
			for i in 155:
				aim(destination.position.x - 70, launch_lane)
				await step()
				if player.velocity.y > 0 and absf(player.position.x - destination.position.x) < destination.width * .5:
					crossed_bow = crossed_bow or (not level.depth.on_lane(destination)
							and player.position.y >= destination.position.y - 2)
				if level.retrying: break
			if not check(crossed_bow and level.retrying and level._miss_kind == &"water",
					"Passing El Sol at deck height in the empty row must splash"): return
			release_thumb()
			desired = Vector2.ZERO
			var ticks := 0
			var playhead: float = level.music.get_playback_position()
			while level.retrying and ticks < 30:
				OS.delay_msec(7)
				await step()
				ticks += 1
			if not check(ticks > 0 and ticks < 20 and not level.retrying and not level.depth.active
					and level.delivery_leg == 1 and level.music.get_stream_playback() == song
					and level.music.get_playback_position() > playhead, "Retry keeps the chosen side view, bouquet and playing vocal"): return
			print("[SideRows] water retry %d ticks" % ticks)
	print("[SideRows] PASS %d identical ticks from La Fiesta to El Sol, including a midair switch." % reference.size())
	await shutdown()
