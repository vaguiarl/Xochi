extends "res://scripts/flower_run.gd"
## Both camera turns happen with Xochi's feet on stone. The florist opens the
## side-on roof run, and the bridge opens the braid of boats to the musicians.

var camera_leg := 0

func _ready() -> void:
	super()
	if DisplayServer.get_name() == "headless": return
	# Draw the side scene once behind the opaque canal while Xochi is on
	# the starting quay. The same materials are ready for the first turn.
	world.show()
	scenery.show()
	RenderingServer.frame_post_draw.connect(_after_warm_draw, CONNECT_ONE_SHOT)

func _after_warm_draw() -> void:
	if camera_leg == 0 and depth.active and _view_dissolve == null:
		world.hide()
		scenery.hide()

func _configure_course() -> void:
	super()
	mixed_delivery = true
	delivery_index = 3
	stage_title = "La trenza del canal"
	song = load("res://assets/audio/music/fiesta_de_xochi.ogg")
	song_start = 30.0
	delivery_limit = 36.0
	delivery_express_seconds = 20.0
	course_width = 3990
	finish_x = 3720
	delivery_boat_ids = ["fiesta", "amor"]
	roof_pickups = ["amor"]
	delivery_counters = [Rect2(885, -65, 90, 110), Rect2(finish_x, -12, 100, 104)]
	canal_lanes = {
		"Launch": Vector2(0, 145), "fiesta": Vector2(-83, 49), "Mooring": Vector2(12, 116),
		"lirio": Vector2(-18, 51), "sol": Vector2(16, 49), "amor": Vector2(21, 53),
		"Mooring2": Vector2(30, 108), "luna": Vector2(-103, 47),
		"cielo": Vector2(100, 50), "Arrival": Vector2(25, 127),
	}

func _build_course() -> void:
	_quay("Launch", 0, 550, 366)
	_checkpoint_quay(815, 528, 273, 943)
	_checkpoint_quay(2505, 481, 263, 2590)
	_quay("Arrival", 3635, 521, course_width - 3635)
	_boat("fiesta", "La Fiesta", Vector2(563, 549), Vector2(34, 5), 214, 1, 2.3, false)
	_boat("lirio", "Lirio", Vector2(1250, 552), Vector2(27, 6), 190, 1, 1.1, false)
	_boat("sol", "El Sol", Vector2(1510, 539), Vector2(14, 5), 205, 2, 2.7, false)
	_boat("amor", "Amor", Vector2(2134, 523), Vector2(18, 5), 217, 3, 1.5, false)
	_boat("luna", "Luna", Vector2(2960, 545), Vector2(42, 6), 209, 1, 3.7, false)
	_boat("cielo", "Cielo", Vector2(3339, 536), Vector2(43, 6), 200, 2, 1.2, false)
	_pennants(Vector2(943, 528))
	_pennants(Vector2(2590, 481))
	_place_reunion(Vector2(3820, 521))

func _course_tick(delta: float) -> void:
	# Carrying the dahlias through the ribbon gate opens the final orders.
	# A long jump over the bridge cannot cash them in from the wrong bank.
	if camera_leg != 1 or delivery_leg != 3:
		super(delta)
	if finished or not player.is_on_floor(): return
	if camera_leg == 0 and delivery_leg == 2:
		camera_leg = 1
		change_delivery_view(false)
	elif camera_leg == 1 and delivery_leg == 3 and depth.standing_surface() == quays[2] and player.position.x >= 2540:
		camera_leg = 2
		checkpoint = checkpoint_quays[quays[2]]
		ensemble.salute(player.position)
		change_delivery_view(true)

func _can_claim_checkpoint() -> bool:
	# Each new checkpoint belongs to a flower handoff or a completed roof run.
	return false

func _on_course_replay() -> void:
	super()
	camera_leg = 0
	change_delivery_view(true, false)
