extends SceneTree
## Follow both lines with two fingers, using the same visible buttons as iOS.
## Run with godot --headless --fixed-fps 60 --script res://tests/salta_route_spec.gd

const SUNO_ID := "ff2cb9e8-0415-41e4-826d-5e03db311870"
var level: Node2D
var player: CharacterBody2D
var held := ""
var jumps := 0
var hyper_jumps := 0

var test_profile := ""
var owns_profile := false
var _profile_path := ""
var _original_custom := false
var _original_name := ""

func open_test_profile(name_: String, owns: bool) -> void:
	# Scene transitions construct fresh save objects. Isolate the whole user://
	# root so no title, ending or replay can touch a developer's actual progress.
	test_profile = name_
	owns_profile = owns
	_original_custom = ProjectSettings.get_setting("application/config/use_custom_user_dir", false)
	_original_name = ProjectSettings.get_setting("application/config/custom_user_dir_name", "")
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", test_profile)
	_profile_path = ProjectSettings.globalize_path("user://").trim_suffix("/")
	DirAccess.make_dir_recursive_absolute(_profile_path)

func _initialize() -> void:
	open_test_profile("Xochi-QA-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()], true)
	use_test_buttons()
	run.call_deferred()

func use_test_buttons() -> void:
	# This driver holds one on-screen button and taps another. Keep testing
	# that optional layout while a fresh player starts with one-hand gestures.
	preload("res://scripts/salta_campaign.gd").new().set_button_controls(true)

func _finalize() -> void:
	ProjectSettings.set_setting("application/config/use_custom_user_dir", _original_custom)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", _original_name)
	if not owns_profile or _profile_path.get_file() != test_profile or not test_profile.begins_with("Xochi-QA-"): return
	for filename in DirAccess.get_files_at(_profile_path):
		DirAccess.remove_absolute(_profile_path.path_join(filename))
	DirAccess.remove_absolute(_profile_path)

func step() -> void:
	await physics_frame
	await process_frame

func next_cue(foe: Node2D, state: StringName) -> void:
	# Watch for the beginning of the next complete visual cue or recovery.
	for frame in 420:
		if foe.state != state: break
		await step()
	for frame in 420:
		if foe.state == state: return
		await step()
	check(false, "Timed out waiting for %s on %s" % [state, foe.name])

func check(condition: bool, message: String) -> bool:
	if not condition:
		push_error("[Salta] %s. Position %s, checkpoint %s, misses %s." % [
			message, player.position.round(), level.checkpoint, level.misses])
		quit(1)
	return condition

func touch_button(id: String, finger: int, pressed: bool) -> void:
	var control := level.find_child(id, true, false) as Control
	if not check(is_instance_valid(control) and (not pressed or control.is_visible_in_tree()), "Missing control " + id):
		return
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = control.get_global_rect().get_center()
	touch.pressed = pressed
	root.push_input(touch, true)

func run_direction(value: int) -> void:
	var next := "Right" if value > 0 else ("Left" if value < 0 else "")
	if next == held:
		return
	if not held.is_empty():
		touch_button(held, 0, false)
	held = next
	if not held.is_empty():
		touch_button(held, 0, true)

func tap(control: String, finger: int) -> void:
	touch_button(control, finger, true)
	touch_button(control, finger, false)

func jump() -> void:
	tap("Jump", 1)

func steer(x: float) -> void:
	# Counter-steer before the target. Letting go in flight preserves momentum.
	var error := x - player.position.x - player.velocity.x * 0.10
	run_direction(0 if absf(error) < 8.0 else int(signf(error)))

func walk_to(x: float) -> void:
	for frame in 120:
		steer(x)
		await step()
		if absf(x - player.position.x) < 15 and absf(player.velocity.x) < 40:
			run_direction(0)
			return
	check(false, "Could not approach takeoff at %s" % x)

func standing_on(body: Node2D) -> bool:
	if not player.is_on_floor():
		return false
	for i in player.get_slide_collision_count():
		var hit := player.get_slide_collision(i)
		if hit.get_normal().y < -0.6 and hit.get_collider() == body:
			return true
	# The slide list can be empty on a stationary, floor-snapped tick.
	var ray := PhysicsRayQueryParameters2D.create(player.global_position + Vector2.UP * 3,
			player.global_position + Vector2.DOWN * 8, 1, [player.get_rid()])
	return player.get_world_2d().direct_space_state.intersect_ray(ray).get("collider") == body

func leap(landing: Node2D, local_x: float, twice := false, second_tap_frame := 32) -> void:
	var before: int = level.misses
	var count := jumps
	run_direction(1)
	jump()
	for frame in 155:
		await step()
		if twice and frame == second_tap_frame:
			if not check(not player.is_on_floor() and jumps == count + 1, "The second press must launch in midair"):
				return
			jump()
		if frame > 5 and standing_on(landing):
			if not check(jumps == count + (2 if twice else 1), "Incorrect jump count reaching " + landing.name):
				return
			print("[Salta] landed on ", landing.name, " at ", player.position.round())
			return
		if frame > 5 and player.is_on_floor():
			check(false, "Landed on an intermediate surface en route to " + landing.name)
			return
		if level.misses != before:
			break
		steer(landing.position.x + local_x)
	check(false, "Failed to land on " + landing.name)

func run() -> void:
	root.size = Vector2i(1560,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	level = load("res://salta.tscn").instantiate()
	root.add_child(level)
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in 8: await step()
	var song := level.music.stream as AudioStreamOggVorbis
	if not check(song != null and SUNO_ID in song.tags.get("description", ""), "The recording must be Salta"):
		return
	if not check(level.music.playing and level.music.get_playback_position() >= 33.0 and level.music.get_playback_position() <= 37.0, "Open on the sung hook"):
		return
	crossing()

func crossing() -> void:
	var fiesta: Node2D = level.boats["fiesta"]
	var sol: Node2D = level.boats["sol"]
	var amor: Node2D = level.boats["amor"]
	var luna: Node2D = level.boats["luna"]
	var mooring := level.find_child("Mooring", true, false) as Node2D
	var arrival := level.find_child("Arrival", true, false) as Node2D
	var baby := level.reunion.get_node("Baby") as Sprite2D
	var waiting_position := baby.position
	await walk_to(320)
	await leap(fiesta, -75)
	await walk_to(fiesta.position.x)
	run_direction(0)
	var boat_before := fiesta.position
	var relative_before := player.position - fiesta.position
	var travelled := 0.0
	for i in 180:
		await step()
		travelled = maxf(travelled, boat_before.distance_to(fiesta.position))
		if travelled > 14.0: break
	if not check(travelled > 14.0 and standing_on(fiesta) and relative_before.distance_to(player.position - fiesta.position) < 20, "A standing passenger must ride the moving deck"):
		return
	await leap(sol, -75)
	if not check(not level.roof_flowers.has("sol"), "The lower line should reach Sol's deck"):
		return
	# Start the air kick from mid-deck to get above the lantern before crossing it.
	await walk_to(sol.position.x)
	await leap(mooring, 70, true, 14)
	await walk_to(1240)
	if not check(level.checkpoint == 1 and level.misses == 0, "Clean lower route must reach the middle mooring"):
		return

	var playback: AudioStreamPlayback = level.music.get_stream_playback()
	var before: float = level.music.get_playback_position()
	run_direction(1)
	var recovery_frames := 0
	var previous_position := before
	var splash_position := 0.0
	for frame in 200:
		# Godot's Dummy audio mixer runs on wall time even with --fixed-fps.
		# Give it real audio blocks while the deterministic physics crosses the gap.
		OS.delay_msec(9)
		await step()
		if not check(level.music.playing and playback == level.music.get_stream_playback(), "Audio playback restarted or stopped during a fall"):
			return
		var position_now: float = level.music.get_playback_position()
		if not check(position_now + 0.002 >= previous_position, "Song rewound during recovery"):
			return
		previous_position = position_now
		if level.retrying:
			if recovery_frames == 0: splash_position = position_now
			run_direction(0)
			recovery_frames += 1
		elif level.misses == 1 and player.active and player.is_on_floor():
			break
	if not check(recovery_frames > 0 and recovery_frames <= 36 and level.misses == 1 and level.checkpoint == 1 and standing_on(mooring), "A missed jump must return to the middle mooring within 0.6 s of splash"):
		return
	var after: float = level.music.get_playback_position()
	if not check(after > before + 0.15 and after > splash_position + 0.04, "Music playhead failed to advance during the splash"):
		return
	print("[Salta] retry ", recovery_frames, " ticks; same recording advanced ", snappedf(after-before,0.01), " seconds.")

	await walk_to(1320)
	await leap(amor, -58)
	await walk_to(amor.position.x + 38)
	await leap(luna, -20)
	# Give the second jump room to clear the moth at the arrival quay.
	await walk_to(luna.position.x - 56)
	await leap(arrival, 72, true, 12)
	run_direction(1)
	for frame in 150:
		await step()
		if level.finished: break
	run_direction(0)
	if not check(level.finished and hyper_jumps == 0, "Finish the lower crossing with ordinary jumps"):
		return
	for i in 45: await step()
	if not check(baby.position.x < waiting_position.x - 10 and player.dance_phase >= 0.0 and level.music.playing,
			"The baby must come forward and Xochi must join the dance with Salta still playing"):
		return

	tap("Replay", 0)
	for i in 12: await step()
	if not check(not level.finished and level.checkpoint == 0 and player.is_on_floor() and player.position.x < 300, "Replay must return control at the launch"):
		return
	if not check(baby.position == waiting_position and player.dance_phase < 0.0, "Replay must reset the reunion"):
		return
	await walk_to(347)
	await leap(sol, 12, true)
	await step()
	if not check(level.roof_flowers.has("sol") and hyper_jumps == 0, "An ordinary double jump must earn the direct roof line"):
		return
	await leap(mooring, 63)
	await walk_to(1320)
	await leap(amor, -55)
	await walk_to(amor.position.x + 40)
	await leap(luna, 25, true)
	await step()
	if not check(level.roof_flowers.size() == 2 and level.roof_flowers.has("luna"), "Reach both flower roofs in one run"):
		return
	await leap(arrival, 70)
	run_direction(1)
	for i in 150:
		await step()
		if level.finished: break
	run_direction(0)
	if not check(level.finished and level.misses == 0 and hyper_jumps == 0, "Finish the flower route cleanly without spending hyper"):
		return
	tap("Replay", 0)
	for i in 10: await step()
	if not check(level.roof_flowers.is_empty() and not sol.flower_taken and not luna.flower_taken, "Replay must restore both roof flowers"):
		return

	run_direction(1)
	for i in 5: await step()
	tap("Menu", 1)
	for i in 3: await step()
	if not check(level.menu_open and not player.active, "Second thumb can pause while a run is held"):
		return
	var paused_at := player.position
	run_direction(0)
	for i in 5: await step()
	if not check(player.position == paused_at, "Gameplay must hold still while the menu is open"):
		return
	tap("Resume", 0)
	for i in 45: await step()
	if not check(not level.menu_open and player.active and absf(player.velocity.x) < 1.0, "Releasing a held arrow in the menu must leave it released on resume"):
		return
	print("[Salta] PASS: moving lower decks, continuous song on retry, two-flower upper route, replay and touch pause.")
	playback = null
	level.music.stop()
	level.effect.stop()
	level.queue_free()
	# Let the independent audio mixer retire its queued Vorbis playback objects.
	for i in 15:
		OS.delay_msec(16)
		await step()
	quit()
