extends "res://tests/jade_route_spec.gd"
## Run through the regular picker on a fresh profile. All jumps use touch.
## The timings here are independent of the trail, so moving a sign cannot
## quietly move the test input with it.
const JADE := [1140, 3350, 5050, 6370, 8004]
const CROSSING := [1140, 3240, 3455, 4160, 4380, 5050, 6325, 6545, 7715, 7935]
const SIDE_HELMETS := [280, 385, 1015, 3235, 3450, 4000, 4185, 5185, 6310, 6535, 7700, 7920]
const CANAL_HELMETS := [280, 410, 1015, 3235, 3450, 4255, 5120, 6310, 6535, 7700, 7920]

func run() -> void:
	var wide := "--wide" in OS.get_cmdline_user_args()
	root.size = Vector2i(1560, 720) if wide else Vector2i(1280, 720)
	var locale := "en" if wide else "es"
	replace_record(preload("res://scripts/progress.gd").PATH,
			JSON.stringify({"version": 1, "checkpoint": 0, "locale": locale}))
	change_scene_to_file("res://flower_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	for i in 5: await step()
	tap("Menu", 0)
	for i in 4: await step()
	tap("StageSelect", 0)
	for i in 5: await step()
	if not card_fits(["HighWater", "JadeRun", "StageBack"]): return
	tap("JadeRun", 0)
	await scene_changed
	level = current_scene
	player = level.player
	for i in 6: await step()
	tap("CanalView", 0)
	await step()
	tap("AutoRun", 0)
	await cross(JADE)
	if not check(level.finished and level.bloom_count == 3 and not level.high_water,
			"The original five jumps still reach the band"): return
	var standard_best: int = level.jade_best_ms
	for i in 5: await step()
	if not card_fits(["HighWater", "StageSelect", "Replay"]): return
	tap("HighWater", 0)
	await scene_changed
	level = current_scene
	player = level.player
	for i in 6: await step()
	if not check(level.high_water and not level.depth.active and not level.auto_run_started
			and level.locale == locale and level.jade_best_ms == 0, "A fresh sprint with its own record"): return
	tap("AutoRun", 0)
	await cross(JADE)
	if not check(level.retrying and level._miss_kind == &"water" and level.delivery_leg == 3
			and player.position.x > 3400 and player.position.x < 3890,
			"A single jump from La Palma no longer clears the first wide channel"): return
	var voice: AudioStreamPlayback = level.music.get_stream_playback()
	var before: float = level.music.get_playback_position()
	var ticks := 0
	while level.retrying and ticks < 36:
		OS.delay_msec(8)
		await step()
		ticks += 1
	if not check(absf(ticks / 60.0 - level.RETRY_SECONDS) < .035 and not level.retrying
			and not level.auto_run_started and level.delivery_leg == 2 and level.misses == 1
			and level.music.get_stream_playback() == voice and level.music.get_playback_position() > before,
			"Return to the quay in one beat while Salta plays on"): return
	print("[Crecida] Water to retry in ", ticks, " ticks")
	# Let the HUD present the recovered quay before touching its controls.
	for i in 2: await step()
	# A low attempt hits the crow's body. Never point at the next gold
	# while the player is still trying to clear this channel.
	tap("AutoRun", 0)
	await cross([280, 385, 1015, 3235, 3450, 4195])
	if not check(level.retrying and level._miss_kind == &"crow" and player.position.x > 4400
			and level.hud.race.instruction.text == level.words("Double jump or helmet", "Salto doble o casco"),
			"Keep the helmet cue through a glancing hit"): return
	for i in 20: await step()
	if not check(level.missed_second_crow and not level.retrying, "Remember the last missed crow"): return
	for rear in [false, true]:
		if level.depth.active != rear: tap("CanalView", 0)
		for i in 4: await step()
		tap("AutoRun", 0)
		await cross(CROSSING)
		if not await verify_finish(0, voice): return
		if not await replay_from_fiesta(voice): return
		await cross(CANAL_HELMETS if rear else SIDE_HELMETS, true)
		if not await verify_finish(2, voice): return
		if not rear: level.replay()
	if not check(level._read_record(level.JADE_RECORD) == standard_best and
			level._read_record(level.HIGH_WATER_RECORD) == level.jade_best_ms,
			"Finishing High Water leaves the original record untouched"): return
	print("[Crecida] PASS ", locale, " normal, single-jump miss, recovery, two views, both routes, separate times")
	voice = null
	level.queue_free()
	for i in 14:
		OS.delay_msec(15)
		await step()
	quit()

func card_fits(ids: Array) -> bool:
	var area: Rect2 = level.hud.overlay.get_global_rect()
	for id in ids:
		var button: Button = level.hud.overlay.find_child(id, true, false)
		if not check(button != null and area.encloses(button.get_global_rect()), "Fit " + id): return false
		if level.finished and not check(button.get_global_rect().end.y < area.size.y * .45, "Keep the fiesta visible"): return false
	return true

func cross(takeoffs: Array, helmets := false) -> void:
	var next := 0
	for tick in 1660:
		var x := player.position.x
		if level.missed_second_crow and x > 4000 and x < 4050:
			if not check(level.hud.race.instruction.text == level.words("Jump at both arrows", "Salta en cada flecha"),
					"Offer the safer line on the next approach"): return
		if level.depth.active:
			if x < 1070: lane(-52 if helmets else 100)
			elif x < 3640: lane(-45)
			elif x < 4640: lane(42 if helmets else -55)
			elif helmets and x < 5010: lane(95)
			elif not helmets and x < 5160: lane(-6)
			else: lane(22)
		if next < takeoffs.size() and x >= takeoffs[next]:
			flick()
			next += 1
		await step()
		if level.finished or level.retrying: break
	lift()

func verify_finish(helmets: int, voice: AudioStreamPlayback) -> bool:
	for i in 4: await step()
	var caught := int(level.crows[0].defeated) + int(level.crows[1].defeated)
	print("[Crecida] ", "Rear" if level.depth.active else "Side", " at ", snappedf(level.delivery_elapsed, .01),
			" s, gold ", level.bloom_count, ", helmets ", caught)
	if not check(level.finished and level.delivery_leg == 4 and level.bloom_count == 3 and caught == helmets
			and level.music.get_stream_playback() == voice, "Deliver three gold on the same performance"): return false
	return card_fits(["Replay", "StageSelect"])
