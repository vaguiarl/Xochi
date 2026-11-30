extends "res://scripts/flower_run.gd"
## A winding market aisle opens into a wide basin. La Fiesta's pole stroke
## carries the runner across to El Sol, the first stall on the opposite bank.

func _configure_course() -> void:
	super()
	delivery_index = 1
	stage_index = 0
	stage_title = "Mercado flotante"
	song_start = 36.0
	delivery_limit = 37.0
	delivery_express_seconds = 17.0
	next_scene = "res://lantern_canal.tscn"
	course_width = 3440
	finish_x = 3170
	delivery_boat_ids = ["amor", "fiesta"]
	delivery_counters = [Rect2(1240, -110, 98, 102), Rect2(finish_x, -12, 105, 110)]
	canal_lanes = {
		"Launch": Vector2(0, 155), "amor": Vector2(82, 47),
		"limon": Vector2(-88, 52), "Mooring": Vector2(-35, 149),
		"fiesta": Vector2(50, 57), "sol": Vector2(-61, 56),
		"Arrival": Vector2(22, 145)
	}
	# The ferry's bow crosses this moored buoy during the strong part of its push.
	buoy_position = Vector2(1805, -28)

func _build_course() -> void:
	_quay("Launch", 0, 550, 362)
	_boat("amor", "Amor", Vector2(562, 550), Vector2(28, 5), 204, 3, .2, false)
	_boat("limon", "El Sol", Vector2(911, 523), Vector2(48, 7), 190, 2, 2.9, false)
	_checkpoint_quay(1185, 542, 273, 1300)
	_boat("fiesta", "La Fiesta", Vector2(1685, 548), Vector2(5, 3), 190, 1, .1, false)
	_boat("sol", "El Sol", Vector2(2782, 534), Vector2(14, 5), 207, 2, 1.7, false)
	_quay("Arrival", 3020, 526, course_width - 3020)
	_moth(Vector2(799, 355), 1.5)
	# The crow guards the far stern of the ferry. Out in the basin a skull
	# crosses the upper inside line while the buoy launches toward El Sol.
	_crow(1425, 1557, 474, .25, true)
	crows.back().home_lane = -92.0
	_calabrija(Vector2(2325, 360), 92, 1.1, -1)
	_pennants(Vector2(1284, 542))
	_pennants(Vector2(3205, 526))
	_place_reunion(Vector2(3230, 526))

func _course_tick(delta: float) -> void:
	super(delta)
	if delivery_leg != 3: return
	var ferry: Boat = boats.fiesta
	# A rider who lets the first stroke go by can stay on board: the poleman
	# plants again after the boat coasts all the way back to its starting line.
	if player.supporting_boat == ferry and player.is_on_floor() and ferry.stroke_age() >= ferry.STROKE_END:
		ferry.board()

func ferry_cue() -> StringName:
	if delivery_leg != 3 or not player.is_on_floor(): return &""
	var ferry: Boat = boats.fiesta
	if depth.standing_surface() != ferry: return &""
	# A runner on the lower deck needs a few extra strides toward the bow.
	var launch_offset := 4.0 if ferry.on_roof(player.position) else 40.0
	if player.position.x < ferry.position.x + launch_offset: return &"bow"
	if ferry.position.x + ferry.width * .5 >= buoy_position.x and ferry.takeoff_carry() > 140:
		return &"jump"
	return &"wait"
