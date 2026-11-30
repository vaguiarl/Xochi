extends "res://tests/salta_route_spec.gd"
## Reach the moth and kite through the normal course, then play their contacts.

var gusts := 0
var springs := 0

func step() -> void:
	var before := player.velocity if is_instance_valid(player) else Vector2.ZERO
	var pollen: float = player._pollen_left if is_instance_valid(player) else 0.0
	await super()
	if not is_instance_valid(player): return
	if player._pollen_left > 0 and pollen <= 0:
		if not check(level.moths[0].state == &"puff" and absf(before.x - player.velocity.x) > 80,
				"A pollen ring should actually nudge the airborne player"): return
		gusts += 1
		print("[SaltaFlyers] pollen at ", player.position.round(), ", velocity ", before.round(), " → ", player.velocity.round())
	if before.y > 80 and player.velocity.y < -400 and level.kite._bounce_age < .05:
		springs += 1
		print("[SaltaFlyers] kite spring at ", player.position.round(), ", velocity ", before.round(), " → ", player.velocity.round())

func reach_amor() -> void:
	await walk_to(1320)
	await next_cue(level.crows[1], &"recover")
	await leap(level.boats.amor, -58)

func crossing() -> void:
	var fiesta: Node2D = level.boats.fiesta
	var sol: Node2D = level.boats.sol
	var amor: Node2D = level.boats.amor
	var luna: Node2D = level.boats.luna
	var kite: Node2D = level.kite
	var mooring := level.find_child("Mooring", true, false) as Node2D
	await walk_to(320)
	await leap(fiesta, -75)
	await leap(sol, -75)
	await walk_to(sol.position.x + 62)
	await next_cue(level.moths[0], &"gather")
	# Rise past the lantern and clip the expanding edge on the second jump.
	for i in 48: await step()
	await leap(mooring, 70, true, 10)
	if not check(gusts == 1 and level.misses == 0, "Recover from Farolilla's gust onto the mooring"): return
	await reach_amor()

	# Aim just to the left of the spar. The dangling side ribbon is hostile.
	await walk_to(amor.position.x + 75)
	await next_cue(kite, &"warning")
	for i in 27: await step()
	run_direction(1)
	jump()
	for i in 150:
		await step()
		if level.misses > 0: break
		var sail: Node2D = level.side_stage.slices[kite]
		var rider: Node2D = level.side_stage.slices[player]
		var feet := sail.to_local(rider.to_global(player.position))
		# Pass outside the spar and then steer into the drawn left ribbon.
		var target: Vector2 = kite.position + kite._ribbon_point(.55)
		if player.velocity.y <= 0 or feet.y < kite.position.y + kite.SPAR_Y:
			target.x = kite.position.x - kite.HALF_SPAR - 19.0
		steer(rider.to_local(sail.to_global(target)).x)
	if not check(kite.state == &"snare" and level._miss_kind == &"kite" and level.misses == 1 and springs == 0,
			"Descending beside the spar should meet the extended ribbon"): return
	print("[SaltaFlyers] ribbon at ", player.position.round())
	run_direction(0)
	for i in 80:
		await step()
		if not level.retrying and standing_on(mooring): break
	if not check(standing_on(mooring) and level.checkpoint == 1, "The ribbon returns Xochi to her mooring"): return

	await reach_amor()
	await next_cue(kite, &"drift")
	var before_jumps := jumps
	run_direction(1)
	jump()
	for i in 210:
		await step()
		if springs == 0: steer(kite.position.x)
		else: steer(luna.position.x - 50)
		if i > 8 and player.is_on_floor(): break
	if not check(springs == 1 and jumps == before_jumps + 1 and hyper_jumps == 0 and standing_on(luna) and level.misses == 1,
			"One jump onto the spring should carry Xochi onward to Luna"): return
	print("[SaltaFlyers] PASS: pollen gust, open-water ribbon catch, checkpoint retry, spar bounce to Luna.")
	level.queue_free()
	for i in 12:
		OS.delay_msec(16)
		await step()
	quit()
