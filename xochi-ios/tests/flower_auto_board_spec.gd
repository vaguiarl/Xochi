extends "res://tests/one_hand_delivery_spec.gd"
## The first bouquet should be reachable with one ordinary steering drag.

func run() -> void:
	root.size = Vector2i(1560, 720)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	level = current_scene
	player = level.player
	steering_anchor = Vector2(550, 460)
	for i in 36: await step()
	var fiesta: Node2D = level.boats.fiesta
	var playback: AudioStreamPlayback = level.music.get_stream_playback()
	var takeoff_x := 0.0
	stick(-0.25, 0.96)
	for i in 150:
		await step()
		if not player.is_on_floor() and player.velocity.y < -70 and takeoff_x == 0.0:
			takeoff_x = player.position.x
		if level.delivery_leg == 1 or level.retrying: break
	release_thumb()
	if not check(takeoff_x > 345.0 and takeoff_x < 388.0 and standing_on(fiesta)
			and not fiesta.on_roof(player.position) and level.delivery_leg == 1
			and level.misses == 0 and player._air_jump_available
			and level.music.get_stream_playback() == playback,
			"One steady up-left drag should hop from the quay, land on La Fiesta’s deck and pick up the marigolds"): return
	print("[FlowerBoard] PASS: one steady drag, automatic takeoff x=%.1f, marigolds aboard at %.3f s." % [
			takeoff_x, level.delivery_elapsed])
	await shutdown()
