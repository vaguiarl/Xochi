extends RefCounted

static func play(d, bounce_with_calabrija := false) -> void:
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
	if bounce_with_calabrija:
		if not await visit_calabrija(d, arrival): return
	else:
		await d.leap(arrival, 60)
	d.run_direction(1)
	for frame in 120:
		await d.step()
		if d.level.dancing: break
	d.run_direction(0)
	d.check(d.level.dancing and not d.level.finished and d.level.crows.is_empty() and d.level.kites.is_empty() and d.level.moths.is_empty()
			and d.level.calabrijas.size() == 1 and d.level.calabrijas[0].encore,
			"The final boat leads to an enemy-free dance")


static func visit_calabrija(d, arrival: Node2D) -> bool:
	var skull = d.level.calabrijas[0]
	var misses: int = d.level.misses
	var playback: AudioStreamPlayback = d.level.music.get_stream_playback()
	d.run_direction(1)
	d.jump()
	for frame in 220:
		await d.step()
		if frame == 24: d.jump()
		if skull.defeated:
			d.steer(arrival.position.x + 62)
			if d.standing_on(arrival):
				d.run_direction(0)
				print("[Fiesta] Bounced off the marigold crown and landed at the reunion.")
				return d.check(d.level.misses == misses and playback == d.level.music.get_stream_playback(),
						"Keep the same Fiesta recording through the optional bounce")
		else:
			d.steer(skull.position.x)
		if d.level.misses != misses: break
	return d.check(false, "A double jump from Amor should reach Calabrija’s marigolds")
