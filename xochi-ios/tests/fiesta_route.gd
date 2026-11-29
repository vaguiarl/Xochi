extends RefCounted

static func play(d) -> void:
	var boats: Dictionary = d.level.boats
	var mooring: Node2D = d.level.find_child("Mooring", true, false)
	var arrival: Node2D = d.level.find_child("Arrival", true, false)
	await d.walk_to(315)
	await d.leap(boats.azucena, -60)
	await d.walk_to(boats.azucena.position.x + 52)
	await d.leap(boats.cielo, -60)
	await d.walk_to(boats.cielo.position.x + 52)
	await d.leap(mooring, 60)
	await d.walk_to(1300)
	await d.leap(boats.sonrisa, -55)
	await d.walk_to(boats.sonrisa.position.x + 50)
	await d.leap(arrival, 60)
	d.run_direction(1)
	for frame in 120:
		await d.step()
		if d.level.dancing: break
	d.run_direction(0)
	d.check(d.level.dancing and not d.level.finished and d.level.crows.is_empty() and d.level.kites.is_empty() and d.level.moths.is_empty(), "The final boat leads to an enemy-free dance")
