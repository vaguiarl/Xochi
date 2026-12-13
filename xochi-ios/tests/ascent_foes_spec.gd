extends "res://tests/ascent_spec.gd"
## A second route through Sube, Xochi. Only the thumb changes the outcome.
## Landing 14 has both a double-jump dodge and a single-jump helmet line.

func _miss_at_gap(who: StringName, expected: int) -> bool:
	_tap_world()
	for i in 115:
		await step()
		if not player.visible: break
	if not check(level.last_hit == who and not player.visible, "Side contact with %s ends the attempt" % who): return false
	if not await _retry_at(expected): return false
	if not check(level.last_hit == who and level.hud.prompt.visible, "Explain this miss on the next takeoff"): return false
	return true

func _leap(target: int, second_tap: int, stomp: bool) -> bool:
	var initial: int = level.bounces
	var bounced := false
	_tap_world()
	for tick in 185:
		if tick == second_tap: _tap_world()
		await step()
		if level.bounces > initial and not bounced:
			bounced = true
			if not check(player.velocity.y < -400 and player._air_jump_available, "A stomp restores the airborne kick"): return false
		if not player.visible or level.tier == target: break
	if not check(level.tier == target and bounced == stomp and level.bounces == initial + int(stomp),
			"Reach %d with the expected rebound" % target): return false
	await _rest(7)
	return true

func _lower_tower(kick: int) -> bool:
	if not await _climb(1, 3): return false
	if not await _leap(4, 23, false): return false
	if not await _climb(5, 6): return false
	if not await _leap(8, kick, true): return false
	return await _climb(9, 10)

func _bells(helmet: bool) -> bool:
	if not await _leap(11, 23, false): return false
	if not await _leap(12, -1, false): return false
	if not await _leap(14, 23, true): return false
	if not await _leap(15, -1 if helmet else 22, helmet): return false
	if not await _leap(16, 29, false): return false
	return await _leap(18, 23 if helmet else 22, true)

func run() -> void:
	var wide := "--wide" in OS.get_cmdline_user_args()
	root.size = Vector2i(1560, 720) if wide else Vector2i(1280, 720)
	var locale := "en" if wide else "es"
	replace_record(preload("res://scripts/progress.gd").PATH,
			JSON.stringify({"version": 1, "checkpoint": 0, "locale": locale}))
	change_scene_to_file("res://ascent.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	await _rest(10)
	var voice: AudioStreamPlayback = level.music.get_stream_playback()
	if not check(level.flights.size() == 6 and level.locale == locale, "Six passes on the bilingual climb"): return
	if not await _climb(1, 3): return
	var wing = level.incoming(3)
	if not check(wing and wing.visible and wing.foe.state == &"warning", "Show the crow before takeoff"): return
	tap("Menu", 0)
	await _rest(4)
	var at: Vector2 = wing.foe.position
	var phase: float = wing.foe.phase
	await _rest(45)
	if not check(level.menu_open and at == wing.foe.position and phase == wing.foe.phase, "Pause holds the diving path"): return
	tap("Resume", 0)
	await _rest(2)
	if not await _miss_at_gap(&"crow", 0): return
	if not await _climb(1, 6): return
	if not check(level.incoming(6).foe.state == &"tell", "See Calabrija's two nods before the sweep"): return
	if not await _miss_at_gap(&"skull", 0): return
	if not await _lower_tower(29): return
	if not check(level.checkpoint == 9 and level.bounces == 1 and level.collected == 1, "Spring off the brim at the usual second-tap timing"): return
	if not await _miss_at_gap(&"crow", 9): return
	if not check(level.bounces == 1 and level.collected == 1 and level.incoming(10) != null and level.incoming(6) == null
			and level.misses == 3 and voice == level.music.get_stream_playback(), "Restore the upper flight and checkpoint, keep the song"): return
	if not await _climb(10, 10): return
	if not await _bells(false): return
	if not check(level.finished and level.bounces == 3, "Finish from the checkpoint by dodging the last crow"): return
	tap("Replay", 0)
	await _rest(8)
	if not check(level.bounces == 0 and level.misses == 0 and level.incoming(3) != null, "Replay restores all six flights"): return
	if not await _lower_tower(23): return
	if not await _bells(true): return
	if not check(level.finished and level.bounces == 4 and level.misses == 0 and level.collected == 7
			and level.music.playing and voice == level.music.get_stream_playback(), "Three sombreros and a helmet, no deaths and one song"): return
	print("[Flight] PASS ",locale," six encounters, both side-hit rules, halfway retry, 3 flowers, 4 stomps, clean time ",level.elapsed)
	voice = null
	level.queue_free()
	for i in 14:
		OS.delay_msec(15)
		await step()
	quit()
