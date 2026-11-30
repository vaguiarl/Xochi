extends "res://tests/jade_route_spec.gd"
## Play both approaches to the opening Jade helmet with one thumb. A third
## run turns the camera and changes direction after the crow gives its tell.

func opening(helmet: bool, change_line: bool) -> Dictionary:
	lift()
	change_scene_to_file("res://jade_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	var bird = level.crows[0]
	for i in 12: await step()
	var rival = level.crows[1]
	var replies := PackedStringArray()
	var target := INF
	var choice: StringName
	var heard_song: AudioStreamPlayback
	var max_travel := 0.0
	var retorted := false
	var kicks := 0
	var clock_at_lock := 0.0
	var deck_lane := 66.0
	for tick in 210:
		var x := player.position.x
		if not check(rival.tactic == &"" and is_zero_approx(rival.lane_offset),
				"The second crow must wait until Xochi reaches its stretch of canal"): return {}
		var expected_lane: float = bird.home_lane if helmet else deck_lane
		if change_line and is_finite(target): expected_lane += 50.0
		lane(expected_lane)
		if helmet and ((kicks == 0 and x >= 280.0) or (kicks == 1 and x >= 410.0)):
			flick()
			kicks += 1
		await step()
		if not heard_song and level.music.playing: heard_song = level.music.get_stream_playback()
		if replies.is_empty() or replies[-1] != str(bird.pose): replies.append(str(bird.pose))
		if not is_finite(target) and bird.tactic != &"":
			choice = bird.tactic
			target = bird.target_lane
			clock_at_lock = level.delivery_elapsed
			if change_line:
				tap("CanalView", 2)
				if not check(not level.depth.active and bird.target_lane == target,
						"A camera change must preserve the committed line"): return {}
				await step()
				tap("CanalView", 2)
		if is_finite(target) and bird.tactic == choice:
			if not check(is_equal_approx(bird.target_lane, target), "A tell commits the target lane"): return {}
			max_travel = maxf(max_travel, absf(level.depth.lane_at(bird) - bird.home_lane))
		if bird.pose == &"fooled": retorted = true
		if level.retrying or bird.defeated or retorted: break
	lift()
	if not check(heard_song != null and level.music.get_stream_playback() == heard_song
			and "watch" in replies and is_finite(target), "The crow must read a live approach on the playing song"): return {}
	if not check(not level.retrying and (retorted or bird.defeated), "Complete the encounter without a water reset"): return {}
	var result := { "choice": choice, "target": target, "home": bird.home_lane,
			"travel": max_travel, "fooled": retorted, "stomp": bird.defeated,
			"locked_at": clock_at_lock, "poses": replies }
	print("[CrowTactics] ", result)
	level.replay()
	if not check(bird.tactic == &"" and not bird.defeated and is_zero_approx(bird.lane_offset)
			and is_equal_approx(bird.target_lane, bird.home_lane),
			"Replay should restore a fresh encounter on the same canal"): return {}
	return result

# Walk to the lip with the same planted thumb in Flower Run. After the
# raised blade locks onto the near line, roll right across the stone.
func dodge_gold() -> bool:
	lift()
	change_scene_to_file("res://flower_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	var crow = level.crows[0]
	var locked := INF
	var tell_ticks := 0
	var dive_ticks := 0
	var fooled := false
	var was_watching := false
	var sound: AudioStreamPlayback = level.music.get_stream_playback()
	press(ANCHOR, true)
	for tick in 190:
		var across := -75.0 if not is_finite(locked) else 45.0
		var forward := clampf((330 - player.position.x - player.velocity.x * .13) / 35.0, -1, 1)
		var steer := clampf((across - level.depth.lateral - level.depth.lateral_velocity * .13) / 28.0, -1, 1)
		var intended := ANCHOR + Vector2(steer, -forward).limit_length(1.0) * 76.0
		drag(touch_at.move_toward(intended, 4.0))
		await step()
		was_watching = was_watching or crow.pose == &"watch"
		if crow.tactic == &"intercept" and crow.pose == &"warning":
			if not is_finite(locked):
				locked = crow.target_lane
				tap("CanalView", 2)
				if not check(not level.depth.active and is_equal_approx(locked, crow.target_lane), "The side view keeps the gold crow’s warning"): return false
				await step()
				tap("CanalView", 2)
			tell_ticks += 1
		elif crow.pose == &"dive" and is_finite(locked):
			dive_ticks += 1
			if not check(is_equal_approx(level.depth.lane_at(crow), locked)
					and crow.state == &"dive", "The real sweep must occupy the row shown by the tell"): return false
		elif crow.pose == &"fooled":
			fooled = true
			break
		if is_finite(locked) and crow.pose in [&"warning", &"dive"]:
			if not check(is_equal_approx(locked, crow.target_lane), "The crow cannot re-aim at a reversing thumb"): return false
	lift()
	print("[CrowTactics] Gold tell ", tell_ticks, " ticks, sweep ", dive_ticks,
			" ticks, told lane ", locked, ", rider lane ", level.depth.lateral, ", fooled ", fooled)
	return check(was_watching and tell_ticks >= 45 and dive_ticks >= 35 and fooled
			and level.depth.lateral - locked > 60.0 and level.misses == 0
			and level.music.get_stream_playback() == sound, "Outwit the gold crow from the starting quay on the same vocal")

# On Jade a low angled approach can trigger a true intercept as well as a
# helmet offer. Snapshot the drawn arc before the incoming runner dodges.
func jade_intercept(direction: int) -> bool:
	var crow := preload("res://scripts/salta_crow.gd").new()
	crow.draws_side_pose = false
	crow.home_lane = -52
	crow.shortcut = true
	crow.configure(754, 792, 531, 4.4)
	var x := 773.0 - direction * 365.0
	var lane_z := crow.home_lane + direction * 36
	var locked := INF
	var tell_ticks := 0
	var sample := 0
	var advertised := PackedVector2Array()
	var lane_error := 0.0
	var arc_error := 0.0
	const DT := 1.0 / 60.0
	for i in 120:
		crow.observe(DT, x, lane_z, direction * 120.0, direction * 300.0, false)
		crow.advance(DT)
		x += direction * 300 * DT
		if crow.pose == &"warning":
			if not is_finite(locked):
				locked = crow.target_lane
				for point in 257:
					advertised.append(crow._dive_point(point / 256.0))
				lane_z = crow.home_lane - direction * 95
			tell_ticks += 1
		if crow.state == &"dive" and crow.tactic == &"intercept":
			var index := smoothstep(0, crow.DIVE_SECONDS, crow.state_time) * 256.0
			var along := advertised[floori(index)].lerp(advertised[ceili(index)], fmod(index, 1))
			lane_error = maxf(lane_error, absf(crow.home_lane + crow.lane_offset - locked))
			arc_error = maxf(arc_error, crow.position.distance_to(along))
			sample += 1
	crow.free()
	print("[CrowTactics] Jade intercept from ", direction, " targeted ", locked,
			" with ", tell_ticks, " warning ticks and ", sample, " dive samples; lane and arc errors ", lane_error, " / ", arc_error)
	return check(lane_error < .01 and arc_error < .01 and tell_ticks >= 48 and sample >= 38 and direction * (locked + 52) > 30,
			"The committed lane and advertised arc must hold for a grounded approach from either direction")

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	var helmet := await opening(true, false)
	if helmet.is_empty(): return
	var deck := await opening(false, false)
	if deck.is_empty(): return
	var reverse := await opening(false, true)
	if reverse.is_empty(): return
	if not check(helmet.stomp and absf(helmet.target - deck.target) > 15.0
			and maxf(helmet.travel, deck.travel) > 10.0,
			"Different actual approaches must change physical flight while the helmet line stays stompable"): return
	if not check(deck.target == reverse.target and is_equal_approx(deck.locked_at, reverse.locked_at),
			"The same approach must produce the same read before a different reply"): return
	if not check(deck.fooled or reverse.fooled, "An evasion should earn the crow's look back"): return
	if not await dodge_gold(): return
	if not jade_intercept(1) or not jade_intercept(-1): return
	print("[CrowTactics] PASS: observed lane choice, physical flight, committed tell, live evasion, helmet, camera, song and fresh replay.")
	level.queue_free()
	for i in 10:
		OS.delay_msec(16)
		await step()
	quit()
