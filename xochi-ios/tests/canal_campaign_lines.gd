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
	if stage_index == 1: await _race(d)
	else: await _climb(d)
	d.run_direction(1)
	for i in 180:
		await d.step()
		if d.level.finished: break
	d.run_direction(0)
	d.check(d.level.finished, "Reach the arrival dock through real jumps")

static func _race(d) -> void:
	var stage = d.level
	var fiesta: Node2D = stage.boats.bugambilia
	var nopal: Node2D = stage.boats.nopal
	var jacaranda: Node2D = stage.boats.jacaranda
	await d.walk_to(1525)
	await d.leap(fiesta, -64, true, 48)
	await d.walk_to(fiesta.position.x + 45)
	await d.leap(stage.quays[2], 70, true)
	await d.step()
	d.check(stage.checkpoint == 2, "The regatta's last boat chain starts from a safe mooring")
	await d.walk_to(2680)
	await d.leap(nopal, -48, true)
	d.run_direction(0)
	await d.next_cue(stage.crows[1], &"recover")
	await d.leap(jacaranda, 25, true)
	await d.leap(stage.quays.back(), 62, true)

static func _climb(d) -> void:
	var stage = d.level
	var estrella: Node2D = stage.boats.estrella
	await d.walk_to(1160)
	await d.leap(stage.quays[2], 31, true, 34)
	await d.step()
	d.check(stage.checkpoint == 2, "The lantern mirador must accept the double jump")
	await d.walk_to(1705)
	await d.leap(estrella, 30)
	await d.walk_to(estrella.position.x + 50)
	await d.leap(stage.quays[3], 45, true)
	await d.walk_to(2618)
	await d.leap(stage.quays[4], 32, true, 35)
	await d.walk_to(3155)
	await d.next_cue(stage.crows[0], &"recover")
	await d.leap(stage.quays.back(), 50, true)
