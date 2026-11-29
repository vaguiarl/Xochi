extends "res://tests/salta_route_spec.gd"
## One real Salta scene. Send two-finger stick/jump input in the canal view and
## keep the same world, velocity, friends and music on every camera transition.

var stick_held := false
var strafe_speed := 0.0
var frame_number := 0
var movie := false

func step() -> void:
	var lateral_before := 0.0
	if is_instance_valid(level) and level.depth != null:
		lateral_before = level.depth.lateral
	await super()
	frame_number += 1
	if is_instance_valid(level) and level.depth != null:
		strafe_speed = (level.depth.lateral - lateral_before) * 60.0
		if movie and level.menu_open: tap("Resume", 2)

func mark(event: String) -> void:
	print("[CanalView] ",event," @ ",frame_number," ticks; feet ",player.position.round()," lane ",roundi(level.depth.lateral))

func stick(strafe: float, forward: float) -> void:
	var pad := level.find_child("CanalStick", true, false) as Control
	if not check(is_instance_valid(pad) and pad.is_visible_in_tree(), "Canal stick should be visible"): return
	var rect := pad.get_global_rect()
	var center := rect.get_center()
	if is_zero_approx(strafe) and is_zero_approx(forward):
		if stick_held:
			var release := InputEventScreenTouch.new()
			release.index = 0
			release.position = center
			root.push_input(release, true)
			stick_held = false
		return
	if not stick_held:
		var down := InputEventScreenTouch.new()
		down.index = 0
		down.pressed = true
		down.position = center
		root.push_input(down, true)
		stick_held = true
	var axis := Vector2(strafe, -forward).limit_length(1.0)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = center + axis * minf(rect.size.x, rect.size.y) * 0.48
	root.push_input(drag, true)

func aim(forward_x: float, lane: float) -> void:
	var along := forward_x - player.position.x - player.velocity.x * 0.105
	var across: float = lane - level.depth.lateral - strafe_speed * 0.095
	var forward := signf(along) if absf(along) > 7.0 else 0.0
	var strafe := signf(across) if absf(across) > 4.0 else 0.0
	stick(strafe, forward)

func walk(x: float, lane: float) -> void:
	for i in 170:
		aim(x, lane)
		await step()
		if absf(x-player.position.x) < 15 and absf(player.velocity.x) < 50 and absf(lane-level.depth.lateral) < 9 and absf(strafe_speed)<45:
			stick(0,0)
			return
	check(false,"Could not settle at takeoff (%s, %s)" % [roundi(x), roundi(lane)])

func land(body: Node2D, x_offset: float, twice := false, lane_offset := 0.0) -> void:
	var initial := jumps
	var misses: int = level.misses
	var lane: float = level.depth.lane_at(body) + lane_offset
	aim(body.position.x + x_offset, lane)
	jump()
	for i in 180:
		await step()
		if twice and i == 32:
			if not check(not player.is_on_floor() and jumps == initial+1,"Second thumb tap must be airborne"): return
			jump()
		if i > 4 and player.is_on_floor():
			if not check(standing_on(body) and level.depth.on_lane(body) and jumps == initial + (2 if twice else 1),
					"Land on the intended surface and its actual lane: " + body.name): return
			mark("land " + body.name)
			return
		if level.misses != misses: break
		aim(body.position.x + x_offset, lane)
	check(false,"Did not land on " + body.name)

func cross_moth_lane(sol: Node2D, mooring: Node2D, landing_offset: float) -> void:
	# Pass the lantern on the outer side of El Sol and land on that side of the quay.
	await walk(sol.position.x + 63, level.depth.lane_at(sol) + 35)
	await land(mooring, landing_offset, false, 95)

func switch_view(expected: bool) -> void:
	if stick_held: stick(0,0)
	var original := level.get_instance_id()
	var feet := player.position
	var motion := player.velocity
	var cp: int = level.checkpoint
	var count: int = level.misses
	var flowers: Dictionary = level.roof_flowers.duplicate()
	var previous: AudioStreamPlayback = level.music.get_stream_playback()
	var playhead: float = level.music.get_playback_position()
	tap("CanalView", 2)
	var canal = level.rear_layer.get_child(0)
	if not check(is_instance_valid(canal.hero) and canal.surface.get_camera_3d() == canal.camera3
			and level.rear_layer.visible == expected and level.world.visible != expected,
			"Toggle the rendered 3D camera and Xochi on the live crossing"): return
	if not check(level.depth.active == expected and level.get_instance_id() == original and player.position.is_equal_approx(feet)
			and player.velocity.is_equal_approx(motion) and level.misses == count and level.checkpoint == cp
			and flowers == level.roof_flowers and previous == level.music.get_stream_playback()
			and level.music.get_playback_position() + .002 >= playhead, "Changing the camera must preserve this exact jump, world and playing song"): return
	mark("canal view" if expected else "side view")

func check_canal_cues() -> bool:
	var canal = level.rear_layer.get_child(0)
	var batch: MultiMesh = canal._cues
	var quad := batch.mesh
	var feet := player.position
	var states: Array[StringName] = []
	for crow in level.crows:
		states.append(crow.state)
		crow.state = &"warning"
	player.position.x = 0
	canal._update_telegraphs()
	var all_visible := batch.visible_instance_count
	player.position.x = level.quays.back().position.x + level.quays.back().width
	canal._update_telegraphs()
	var all_hidden := batch.visible_instance_count == 0
	player.position = feet
	for i in level.crows.size(): level.crows[i].state = states[i]
	canal._update_telegraphs()
	return check(all_visible == 25 and all_hidden and batch == canal._cues and batch.mesh == quad
			and batch.visible_instance_count >= 9 and batch.instance_count == all_visible,
			"Reuse the same canal cue batch as the two crow warnings and kite ribbon enter and leave view")

func lateral_miss(mooring: Node2D, expected_checkpoint := 1) -> void:
	var original: AudioStreamPlayback = level.music.get_stream_playback()
	var previous: float = level.music.get_playback_position()
	var at_splash := -1.0
	var retry_ticks := 0
	var last_x := player.position.x
	var largest_lane := absf(level.depth.lateral - level.depth.lane_at(mooring))
	stick(1,0)
	for i in 210:
		if OS.get_cmdline_args().find("--write-movie") < 0: OS.delay_msec(9)
		await step()
		var current: float = level.music.get_playback_position()
		if not check(level.music.playing and level.music.get_stream_playback()==original and current+.002 >= previous,
				"Canal miss must keep the same running playback"): return
		previous = current
		if level.retrying:
			if retry_ticks == 0:
				mark("sideways miss")
				stick(0,0)
				at_splash = current
			retry_ticks += 1
		else:
			largest_lane = maxf(largest_lane, absf(level.depth.lateral-level.depth.lane_at(mooring)))
			if retry_ticks>0 and standing_on(mooring): break
	var retry_seconds: float = retry_ticks / float(Engine.physics_ticks_per_second)
	if not check(absf(retry_seconds - level.RETRY_SECONDS) < 0.035 and level.depth.active and level.misses==1 and level.checkpoint==expected_checkpoint
			and largest_lane > level.depth.half_width(mooring) and previous > at_splash + .04 and standing_on(mooring)
			and absf(level.depth.lateral-level.depth.lane_at(mooring)) < 3.0,
			"Steering sideways off the quay should restore it promptly at its saved lane"): return
	mark("retry %d ticks from x%d" % [retry_ticks,roundi(last_x)])

func run() -> void:
	movie = "--film" in OS.get_cmdline_user_args()
	root.size = Vector2i(1560,720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	change_scene_to_file("res://salta.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)
	for i in (65 if movie else 36): await step()
	if not check(level.stage_index==0 and not level.depth.active and level.music.playing, "Start at the normal side-view Salta entry"): return
	switch_view(true)
	if not movie:
		if not check_canal_cues(): return
		var start_x := player.position.x
		stick(0,-1)
		for i in 16: await step()
		stick(0,0)
		if not check(player.position.x < start_x - 36 and absf(level.depth.lateral) < 1,
				"Pulling straight back should retreat along the quay"): return
		await walk(start_x, 0)
		jump()
		for i in 12: await step()
		switch_view(false)
		for i in 4: await step()
		switch_view(true)
		for i in 130:
			await step()
			if player.is_on_floor(): break
	var fiesta: Node2D = level.boats.fiesta
	var sol: Node2D = level.boats.sol
	var amor: Node2D = level.boats.amor
	var luna: Node2D = level.boats.luna
	var mooring: Node2D = level.quays[1]
	var arrival: Node2D = level.quays.back()
	await walk(320, level.depth.lane_at(fiesta))
	await next_cue(level.crows[0], &"recover")
	await land(fiesta, -63)
	stick(0,0)
	for i in 16: await step()
	switch_view(false)
	for i in (44 if movie else 1): await step()
	switch_view(true)
	if not check(absf(level.depth.lateral-level.depth.lane_at(fiesta)) < 4.0 and standing_on(fiesta), "Reenter on the moving Fiesta deck"): return
	await walk(fiesta.position.x+25,level.depth.lane_at(fiesta)+18)
	await land(sol, -70)
	await cross_moth_lane(sol, mooring, 68)
	await walk(mooring.position.x+89,level.depth.lane_at(mooring))
	if not check(level.checkpoint==1 and level.misses==0,"Clean rear route reaches its middle checkpoint"): return
	await lateral_miss(mooring)
	await walk(1320,level.depth.lane_at(amor))
	if level.crows[1].state != &"recover":
		await next_cue(level.crows[1],&"recover")
	await land(amor,-53)
	await walk(amor.position.x+35,level.depth.lane_at(amor)-20)
	await land(luna,23,true)
	await step()
	await land(arrival,71)
	stick(0,1)
	for i in 130:
		await step()
		if level.finished: break
	stick_held = false
	if not check(level.finished and level.misses==1 and hyper_jumps==0 and level.campaign.highest_unlocked==1,
			"Complete Salta with the rear stick and ordinary jumps"): return
	mark("reunion")
	for i in 68: await step()
	tap("NextStage", 2)
	await scene_changed
	level = current_scene
	player = level.player
	if not check(level.stage_index == 1 and level.music.playing, "Finish must open Corrientes"): return
	print("[CanalView] PASS: live camera switches, actual two-axis landings, lateral retry with continuous Salta, reunion to Corrientes.")
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()
