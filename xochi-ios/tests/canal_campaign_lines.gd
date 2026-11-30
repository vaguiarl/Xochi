extends RefCounted
## Shared by the stage difficulty test and the continuous campaign playthrough.
## All travel uses the touch pads and actual collision shapes in the live stage.

static func play(driver, stage_index: int) -> void:
	await reach_first_mooring(driver, stage_index)
	await cross_from_mooring(driver, stage_index)

static func reach_first_mooring(d, stage_index: int) -> void:
	var stage = d.level
	var dock: Node2D = stage.quays[1]
	if stage_index == 1:
		var mango: Node2D = stage.boats.mango
		var limon: Node2D = stage.boats.limon
		await d.walk_to(355)
		await d.leap(mango, -58)
		await d.walk_to(mango.position.x + 32)
		await d.next_cue(stage.crows[0], &"recover")
		await d.leap(limon, 30, true)
		await d.leap(dock, 48, true)
	else:
		var jazmin: Node2D = stage.boats.jazmin
		await d.walk_to(335)
		await d.leap(jazmin, 20, true)
		await d.leap(dock, 45, true)
	await d.step()
	d.check(stage.checkpoint == 1, "The first stable berth must set its checkpoint")

static func cross_from_mooring(d, stage_index: int) -> void:
	await reach_final_berth(d, stage_index)
	await finish_from_berth(d, stage_index)

static func reach_final_berth(d, stage_index: int) -> void:
	var stage = d.level
	if stage_index == 1:
		var fiesta: Node2D = stage.boats.bugambilia
		await d.walk_to(1525)
		await d.leap(fiesta, -64, true, 48)
		# Start from the stern to climb over the lantern before the checkpoint.
		await d.walk_to(fiesta.position.x - 75)
		await d.leap(stage.quays[2], 70, true, 14)
	else:
		var estrella: Node2D = stage.boats.estrella
		await d.walk_to(1160)
		await d.leap(stage.quays[2], 31, true, 34)
		await d.step()
		d.check(stage.checkpoint == 2, "Reach the lower mirador with an ordinary double jump")
		await d.walk_to(1705)
		await d.leap(estrella, 30)
		await d.walk_to(estrella.position.x + 20)
		await d.leap(stage.quays[3], 45, true, 14)
	await d.step()
	d.check(stage.checkpoint == (2 if stage_index == 1 else 3), "Set the checkpoint before the final sequence")

static func board_amor(d) -> void:
	var donor: Node2D = d.level.boats.nopal
	await d.walk_to(2680)
	await d.leap(donor, 10, true, 40)
	await settle_on_boat(d, donor)

static func settle_on_boat(d, boat: Node2D) -> void:
	d.run_direction(0)
	# Counter the horizontal momentum at touchdown, then ride hands-free.
	for i in 40:
		d.steer(boat.position.x + 16)
		await d.step()
	d.run_direction(0)

static func await_ferry_pass(d, eastbound: bool) -> void:
	var donor = d.level.boats.nopal
	var marker: float = 3270.0 - donor.width / 2.0 if eastbound else 2975.0
	var previous: float = donor.position.x
	for frame in 385:
		await d.step()
		if not d.check(d.standing_on(donor), "It must be safe to wait aboard the ferry"): return
		var x: float = donor.position.x
		if (eastbound and previous <= marker and marker < x) or (not eastbound and previous >= marker and marker > x):
			return
		previous = x
	d.check(false, "The ferry must reach its marked pass")

static func finish_from_berth(d, stage_index: int, use_spar := false) -> void:
	var stage = d.level
	if stage_index == 1:
		if use_spar:
			if not await spring_to_amor(d): return
		else: await board_amor(d)
		await await_ferry_pass(d, true)
		var takeoff: Vector2 = d.player.position
		await d.leap(stage.boats.jacaranda, 12, true, 40)
		print("[Corrientes] Rightward buoy pass: ", takeoff.round(), " to El Sol at ", d.player.position.round())
		await settle_on_boat(d, stage.boats.jacaranda)
		await d.next_cue(stage.crows[1], &"recover")
		await d.leap(stage.quays.back(), 62, true, 42)
	else:
		await kite_climb(d)
		await d.walk_to(3445)
		await d.next_cue(stage.crows[0], &"recover")
		await d.leap(stage.quays.back(), 52, true, 42)
	d.run_direction(1)
	for i in 180:
		await d.step()
		if stage.finished: break
	d.run_direction(0)
	d.check(stage.finished, "Reach the arrival dock through real jumps")

static func spring_to_amor(d) -> bool:
	var kite = d.level.kites[0]
	var ferry = d.level.boats.nopal
	var before: int = d.level.misses
	var sprung := false
	await d.walk_to(2680)
	d.run_direction(1)
	d.jump()
	for frame in 210:
		var falling: bool = d.player.velocity.y > 0
		await d.step()
		if falling and d.player.velocity.y < -420: sprung = true
		if d.level.misses != before: break
		if sprung:
			d.steer(ferry.position.x + 16)
			if d.standing_on(ferry):
				await settle_on_boat(d, ferry)
				print("[Corrientes] A single takeoff and Papalote’s spar carried Xochi onto Amor.")
				return true
		else: d.steer(kite.position.x)
	return d.check(false, "The low spar must offer a real springboard onto the buoy ferry")

static func kite_climb(d) -> void:
	var stage = d.level
	var papalote = stage.kites[1]
	var gallery: Node2D = stage.quays[4]
	await d.walk_to(2618)
	var misses: int = stage.misses
	var jumps: int = d.jumps
	d.run_direction(1)
	d.jump()
	var bounced_at := -1
	var previous_vy: float
	for frame in 200:
		previous_vy = d.player.velocity.y
		await d.step()
		if not d.check(stage.misses == misses, "Papalote climb must avoid a fall or snare"): return
		if bounced_at < 0 and previous_vy > 0 and d.player.velocity.y < -420:
			bounced_at = frame
			print("[Faroles] Landed on Papalote's spar at ", d.player.position.round())
		if bounced_at >= 0 and frame == bounced_at + 32:
			d.jump()
		if frame > 6 and d.standing_on(gallery):
			d.run_direction(0)
			await d.step()
			d.check(bounced_at >= 0 and d.jumps == jumps + 2 and stage.checkpoint == 4,
				"Use the actual spring and its fresh airborne jump to reach the high lantern")
			print("[Faroles] Rebound and second tap reached the gallery at ", d.player.position.round())
			return
		if bounced_at < 0: d.steer(papalote.position.x + 4)
		else: d.steer(gallery.position.x + 45)
	d.check(false, "Timed out reaching the high lantern")
