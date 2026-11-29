extends "res://tests/salta_perspective_spec.gd"
## Exercise the real stick and Salta button on the launch quay. Triggering the
## handoff directly here isolates finger capture from the full course route.

func run() -> void:
	root.size = Vector2i(1560, 720)
	change_scene_to_file("res://trenza_canal.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in 8: await step()
	var stick_rect: Rect2 = level.hud.stick.get_global_rect()
	var jump_rect: Rect2 = level.hud.jump.get_global_rect()
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	stick(0, 1)
	for i in 10: await step()
	var feet := player.position
	var velocity := player.velocity
	level.change_delivery_view(false)
	if not check(level.hud.stick_finger == 0 and not level.depth.active and player.position == feet
			and player.velocity == velocity and level.hud.stick.get_global_rect() == stick_rect
			and level.hud.jump.get_global_rect() == jump_rect, "Both fingers keep their targets at the handoff"): return
	for i in 6: await step()
	var opacity: float = level.rear_layer.get_child(0).modulate.a
	if not check(player.position.x > feet.x + 18 and opacity > .01 and opacity < .99
			and level.rear_layer.visible and level.world.visible, "A planted up thumb runs through the live dissolve"): return
	stick(1, 0)
	for i in 15: await step()
	if not check(not level.rear_layer.visible and player.velocity.x > 190
			and level.hud.stick_finger == 0, "Roll toward right with the original finger in the side view"): return
	feet = player.position
	velocity = player.velocity
	level.change_delivery_view(true)
	var lane: float = level.depth.lateral
	for i in 6: await step()
	if not check(level.depth.active and level.depth.lateral == lane and player.position.x > feet.x + 20
			and player.velocity.x >= velocity.x - 2 and level.hud.stick_finger == 0,
			"A rightward side stick keeps running forward on return to the canal"): return
	stick(0, 1)
	var remaining_lift: bool = player._air_jump_available
	touch_button("Jump", 1, true)
	for i in 6: await step()
	touch_button("Jump", 1, false)
	jump()
	await step()
	if not check(remaining_lift and jumps == 2 and hyper_jumps == 0 and level.hud.stick_finger == 0
			and level.music.get_stream_playback() == song, "Two ordinary Salta presses during the return dissolve"): return
	stick(0, 0)
	if not check(level.hud.stick_finger == -1 and level.hud.stick.axis == Vector2.ZERO,
			"Lifting the original thumb ends the captured gesture"): return
	tap("Menu", 2)
	await step()
	tap("Replay", 2)
	for i in 8: await step()
	stick(0, 1)
	level.change_delivery_view(false)
	tap("Menu", 2)
	await step()
	tap("Resume", 2)
	stick_held = false
	if not check(not level.depth.active and level.hud.stick.visible and not level.hud.right.visible
			and level.hud.stick_finger == -1 and player._pad_axis == 0, "Pausing releases the held thumb in side view"): return
	stick(-1, 0)
	for i in 15: await step()
	if not check(player.velocity.x < -160, "A fresh left drag reverses in the side view"): return
	tap("Menu", 2)
	await step()
	tap("Replay", 2)
	for i in 20: await step()
	if not check(level.depth.active and level.rear_layer.visible and not level.world.visible and player.position.x == level.respawns[0].x
			and level.hud.stick_finger == -1 and level.music.get_stream_playback() == song,
			"Replay cancels the dissolve and starts neutral on the original recording"): return
	for buttons in [false, true]:
		tap("Menu", 2)
		await step()
		tap("ControlMode", 2)
		await step()
		if not check(level.menu_open and level.campaign.button_controls == buttons,
				"The pause menu changes the layout without unpausing"): return
		tap("Resume", 2)
		await step()
		if not check(level.hud.stick.visible == buttons and level.hud.jump.visible == buttons
				and player.hyper_charges == 2 and level.music.get_stream_playback() == song,
				"Changing controls preserves the song and spends no hyper-jump"): return
	print("[MixedViewInput] PASS held turns, double jump, reverse, pause, replay and both control layouts.")
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
