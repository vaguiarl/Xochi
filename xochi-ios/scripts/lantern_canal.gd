extends "res://scripts/flower_run.gd"
## At night the order climbs from the boats to a florist's landing, then
## to Amor's lantern canopy and the high terrace across the canal.

func _configure_course() -> void:
	super()
	delivery_index = 2
	stage_index = 0
	stage_title = "Noche de faroles"
	song_start = 14.0
	delivery_limit = 30.0
	delivery_express_seconds = 13.0
	course_width = 2040
	finish_x = 1790
	delivery_boat_ids = ["fiesta", "amor"]
	roof_pickups = ["amor"]
	delivery_counters = [Rect2(1000, -8, 96, 90), Rect2(1790, 24, 92, 95)]
	canal_lanes = {
		"Launch": Vector2(0, 144), "Mooring": Vector2(30, 105), "Arrival": Vector2(69, 85),
		"fiesta": Vector2(93, 52), "sol": Vector2(15, 44), "amor": Vector2(-98, 49),
	}

func _build_course() -> void:
	_quay("Launch", 0, 550, 365)
	_checkpoint_quay(960, 476, 265, 1060)
	_quay("Arrival", 1695, 236, course_width - 1695)
	_place_reunion(Vector2(1872, 236))

	_boat("fiesta", "La Fiesta", Vector2(543, 551), Vector2(34, 4), 202, 1, .8, false)
	_boat("sol", "El Sol", Vector2(795, 546), Vector2(50, 5), 178, 2, 2.2, false)
	_boat("amor", "Amor", Vector2(1440, 551), Vector2(91, 4), 228, 3, 1.6, false)
	var amor: Boat = boats.amor
	# The hull stays on the water. Both the raised roof in the rear view and
	# its narrow one-way floor read this height. Even at its lowest point,
	# the roof rises more than a single jump above the middle mooring.
	amor.roof_y = -241.0
	amor.get_node("Canopy").position.y = amor.roof_y + 4.0
	amor.frequency = 1.12
	# Two heights read against the lamps: pollen over the bow of El Sol,
	# then a skull underneath the raised terrace on the outside of Amor.
	_moth(Vector2(728, 305), 1.1)
	_calabrija(Vector2(1280, 375), 76, .8, -1)
	_calabrija(Vector2(1645, 285), -155, 2.6)

func ferry_cue() -> StringName:
	if delivery_leg != 3 or not player.is_on_floor(): return &""
	var amor: Boat = boats.amor
	if not amor.on_roof(player.position) or depth.standing_surface() != amor: return &""
	return &"lantern_jump" if amor.position.x >= 1498 else &"lantern_wait"
