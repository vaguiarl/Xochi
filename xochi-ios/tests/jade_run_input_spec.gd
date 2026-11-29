extends "res://tests/salta_route_spec.gd"

const THUMB := Vector2(640, 420)

func _initialize() -> void:
	open_test_profile("Xochi-QA-jade-input-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()], true)
	run.call_deferred()

func frames(count: int) -> void:
	for i in count: await step()

func touch(pressed: bool, at := THUMB) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = pressed
	root.push_input(event, true)

func drag(to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = to
	root.push_input(event, true)

func flick() -> void:
	touch(true)
	drag(THUMB + Vector2.UP * 60)
	touch(false, THUMB + Vector2.UP * 60)

func cross_crow(from: Vector2, to: Vector2) -> void:
	level.replay()
	level.start_auto_run()
	var bird = level.crows[0]
	level.depth.lateral = level.depth.lane_at(bird)
	player.set_pad_direction(1)
	player.velocity = Vector2(player.RUN_SPEED, 210)
	player.position = bird.position + to
	level._touch_flyer(bird, bird.previous_position + from, &"crow")

func check_jade_boost() -> bool:
	var bird = level.crows[0]
	var above := Vector2(0, -24)
	var crown := Vector2(0, -12)
	bird.shortcut = false
	cross_crow(above, crown)
	if not check(bird.defeated and player.jade_boost_fraction == 0 and player.velocity.x == player.RUN_SPEED,
			"A plain crow rebounds at the regular speed"): return false
	bird.shortcut = true
	cross_crow(Vector2(-40, 8), Vector2(-18, 13))
	if not check(level.retrying and not bird.defeated and player.jade_boost_fraction == 0,
			"A jade body hit gives a miss"): return false
	cross_crow(above, crown)
	if not check(bird.defeated and player.jade_boost_fraction == 1 and player.velocity.x > player.RUN_SPEED * 1.4,
			"The jade helmet gives an immediate forward kick"): return false
	await frames(21)
	if not check(is_equal_approx(player.jade_boost_fraction, 0.5) and player.velocity.x > player.RUN_SPEED * 1.2,
			"Halfway through the kick Xochi still carries speed"): return false
	touch(true)
	drag(THUMB + Vector2.DOWN * 48)
	await step()
	if not check(player.jade_boost_fraction == 0 and player.velocity.x < player.RUN_SPEED,
			"A down drag sheds boosted speed in one tick"): return false
	touch(false, THUMB + Vector2.DOWN * 48)
	cross_crow(above, crown)
	await frames(44)
	if not check(player.jade_boost_fraction == 0 and is_equal_approx(player.velocity.x, player.RUN_SPEED),
			"An uninterrupted kick settles back into the normal stride"): return false
	cross_crow(above, crown)
	level.replay()
	return check(player.jade_boost_fraction == 0 and player.velocity.x == 0, "A new attempt starts without boost")

func check_held_flicks() -> bool:
	level.replay()
	await frames(5)
	touch(true)
	var apex := THUMB + Vector2.UP * 60
	drag(apex)
	await frames(2)
	if not check(player.velocity.y < -400 and player._air_jump_available, "First planted-thumb flick uses the ground jump"): return false
	var beyond := apex + Vector2.UP * 28
	drag(beyond)
	await frames(3)
	drag(beyond + Vector2.RIGHT * 70)
	await frames(2)
	if not check(player.canal_gesture_axis.x > 0.98 and absf(player.canal_gesture_axis.y) < 0.02
			and player._air_jump_available, "A held flick can turn fully sideways without lifting or spending the air jump"): return false
	drag(beyond)
	await step()
	var reset := beyond + Vector2.DOWN * 24
	drag(reset)
	await step()
	if not check(player._pad_axis == 1.0 and player._air_jump_available,
			"Relaxing the thumb after takeoff keeps the stride and leaves the kick available"): return false
	drag(reset + Vector2(-48, -65))
	await step()
	if not check(not player._air_jump_available and player._air_jump_flash > 0 and player.canal_gesture_axis.x < -0.48,
			"A second up-left stroke on the same finger spends the air jump and steers left"): return false
	touch(false, reset + Vector2(-48, -65))

	level.replay()
	await frames(4)
	touch(true)
	drag(apex)
	await frames(8)
	drag(apex + Vector2.DOWN * 48)
	await step()
	if not check(is_zero_approx(player._pad_axis) and player._air_jump_available,
			"A deliberate downward drag after a jump brakes immediately"): return false
	drag(apex + Vector2.DOWN * 82)
	await step()
	if not check(player._pad_axis < -0.98, "Pulling farther reverses on the same touch"): return false
	# Replaying while still touching invalidates any stored stroke before the new attempt.
	level.replay()
	drag(THUMB + Vector2.UP * 80)
	await frames(2)
	return check(not level.auto_run_started and player.velocity.x == 0 and player._air_jump_available,
			"A drag from the retired touch cannot launch or spend the new run's jump")

func run() -> void:
	root.size = Vector2i(1280, 720)
	change_scene_to_file("res://jade_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	var launch := player.position.x
	await frames(30)
	tap("Menu", 0)
	await step()
	if not check(level.menu_open and not level.auto_run_started, "Pause consumes the opening tap"): return
	tap("Resume", 0)
	await frames(12)
	if not check(player.position.x == launch and not level.auto_run_started and not level.music.playing, "Reading the controls and resuming keeps the downbeat for the first stride"): return

	touch(true)
	touch(false)
	await step()
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	if not check(song != null and absf(level.music.get_playback_position() - level.song_start) < 0.15,
			"First touch starts Salta at the authored lead-in"): return
	await frames(18)
	if not check(level.auto_run_started and player.is_on_floor() and player.hyper_charges == 2
			and player.velocity.x == player.RUN_SPEED, "A tap starts a hands-free ground stride"): return
	touch(true)
	drag(THUMB + Vector2.DOWN * 48)
	await frames(32)
	if not check(is_zero_approx(player.velocity.x), "A moderate pull stops on the quay"): return
	drag(THUMB + Vector2.DOWN * 82)
	await frames(14)
	if not check(player.velocity.x < -300, "Pull farther to back up for a missed turn"): return
	touch(false, THUMB + Vector2.DOWN * 82)
	await frames(26)
	if not check(player.velocity.x == player.RUN_SPEED, "Releasing the brake runs forward again"): return
	touch(true)
	drag(THUMB + Vector2.LEFT * 65)
	var lateral: float = level.depth.lateral
	await frames(9)
	if not check(level.depth.lateral < lateral - 9 and player.velocity.x == player.RUN_SPEED,
			"Steer sideways while keeping a full stride"): return
	touch(false, THUMB + Vector2.LEFT * 65)
	tap("Menu", 0)
	var at_pause := player.position
	await frames(12)
	if not check(level.menu_open and player.position == at_pause and level.auto_run_started, "Pause freezes the running body"): return
	tap("Resume", 0)
	await frames(3)
	if not check(player.position.x > at_pause.x, "Resume continues an active run"): return

	var before_splash: float = level.music.get_playback_position()
	level._miss()
	touch(true)
	for i in 40:
		OS.delay_msec(5)
		await step()
	touch(false)
	await step()
	if not check(not level.retrying and not level.auto_run_started and player.position.x == launch
			and player.hyper_charges == 2 and level.music.playing and song == level.music.get_stream_playback()
			and level.music.get_playback_position() > before_splash + .05,
			"A splash restores the launch; a touch during the splash cannot arm it or replace the song"): return
	flick()
	await frames(3)
	if not check(level.auto_run_started and player.velocity.y < -400 and player._air_jump_available,
			"The opening flick starts with a ground jump and keeps the air kick"): return
	flick()
	await step()
	if not check(not player._air_jump_available and player._air_jump_flash > 0 and player.hyper_charges == 2,
			"The next one-thumb flick is an ordinary air jump"): return

	tap("Menu", 0)
	await step()
	tap("Replay", 0)
	await frames(10)
	if not check(not level.auto_run_started and player.position.x == launch and level.misses == 0, "Replay rearms the start"): return
	if not await check_held_flicks(): return
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	root.push_input(key, true)
	key.pressed = false
	root.push_input(key, true)
	await frames(12)
	if not check(level.auto_run_started and player.position.x > launch + 12, "A movement key can start the stride"): return
	tap("Menu", 0)
	await step()
	tap("ControlMode", 0)
	await step()
	tap("Replay", 0)
	await frames(12)
	if not check(level.hud.jump.visible and not level.auto_run_started, "Saved button controls can wait on the launch"): return
	tap("Jump", 0)
	await frames(2)
	if not check(level.auto_run_started and player.velocity.y < -400 and player.hyper_charges == 2,
			"The on-screen jump can start the run and take off"): return
	if not await check_jade_boost(): return
	print("[JadeInput] PASS: one-thumb steering and held double flick, keyboard, jump button, pause/retry/replay, earned boost and braking.")
	song = null
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
