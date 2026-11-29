extends RefCounted
## Drives the real two-thumb HUD. Read visual cues, choose a jump and steer the
## descent onto the marigold, then ride the bounce to the next shelter.

func wait_for_opening(d) -> bool:
	for i in 540:
		await d.step()
		if d.level.duel.state == &"open" and d.level.duel.elapsed < 0.08:
			return true
	d.check(false,"Dark Xochi failed to offer a marigold")
	return false


func return_flower(d, destination: Node2D, landing_x: float, double_jump: bool) -> bool:
	var arena = d.level.duel
	var previous: int = arena.knots
	var misses: int = d.level.misses
	var start := float(d.player.position.x)
	if not await wait_for_opening(d):
		return false
	var target: Vector2 = arena.flower_position()
	var chased := false
	var salutes_before := int(d.level.ensemble.salutes)
	if previous == 2:
		# A player can see the last flower and react on a phone without having
		# to jump on the single simulation frame in which the cue appears.
		for i in 12: await d.step()
	d.run_direction(int(signf(target.x - start)))
	d.jump()
	for frame in 330:
		await d.step()
		if arena.knots == previous:
			if double_jump and frame == 28: d.jump()
			if arena.state == &"chase":
				chased = true
			target = arena.flower_position()
			d.steer(target.x)
		else:
			d.steer(destination.position.x + landing_x)
			if d.standing_on(destination):
				d.run_direction(0)
				if previous == 2 and not d.check(chased,"The final knot requires a second airborne contact"):
					return false
				if previous == 2 and not d.check(d.level.ensemble.salutes > salutes_before,"The quay must greet the freed reflection at her last flower"):
					return false
				print("[Espejo] returned flower ", arena.knots," at ",target,"; landed on ",destination.name)
				return true
		if d.level.misses != misses: break
	return d.check(false,"Missed flower %d from %.1f at %s, boss %s" % [previous+1,start,d.player.position,arena.state])


func cross(d) -> bool:
	var game = d.level
	var near_quay = game.quays[1]
	var far_quay = game.quays[2]
	var ferry = game.boats["lirio"]
	var luna = game.boats["luna"]
	await d.walk_to(273)
	await d.leap(ferry,-35)
	await d.walk_to(ferry.position.x+35)
	await d.leap(near_quay,62)
	await d.walk_to(932)
	if not await return_flower(d,luna,0,false): return false
	await d.walk_to(luna.position.x+35)
	if not await return_flower(d,far_quay,74,true): return false
	return await finish_from_two(d)


func finish_from_two(d) -> bool:
	var game = d.level
	var far_quay = game.quays[2]
	await d.walk_to(1566)
	if not await return_flower(d,far_quay,57,true): return false
	await d.walk_to(1850)
	await d.leap(game.quays.back(),70)
	d.run_direction(1)
	for frame in 100:
		await d.step()
		if game.finished: break
	d.run_direction(0)
	return d.check(game.finished and arena_clear(game),"The fight must finish at the open gate after three separate flowers")


func arena_clear(game) -> bool:
	return game.duel.knots == 3 and game.duel.gate_shape.disabled
