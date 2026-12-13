extends "res://scripts/salta_main.gd"
## Deliver two bouquets on the live Salta crossing. Each exchange needs both
## firm footing on the right vessel/quay and the correct package in sequence.

# Loading a PackedScene on the route loader's thread also loads the three
# hull paintings. The first camera touch must never open a texture file.
const HULL_PAINTINGS: Array[Texture2D] = [
	preload("res://assets/companion/trajinera_1.png"),
	preload("res://assets/companion/trajinera_2.png"),
	preload("res://assets/companion/trajinera_3.png")]
const START_LINE := 176.0
var delivery_index := 0
var delivery_boat_ids: Array[String] = ["fiesta", "amor"]
var delivery_counters: Array[Rect2] = [Rect2(1200, -47, 90, 130), Rect2(2315, -65, 85, 130)]
var roof_pickups: Array[String] = []
var buoy_position := Vector2.ZERO

var delivery_limit: float = campaign.FLOWER_LIMIT_MS / 1000.0
var delivery_express_seconds := 15.0
var delivery_started := false
var delivery_elapsed := 0.0
var delivery_timed_out := false
var delivery_leg := 0
var delivery_best_ms: int:
	get: return campaign.best_for_delivery(delivery_index)

func _configure_course() -> void:
	flower_delivery = true
	stage_title = "Reparto de flores"

func _build_course() -> void:
	super()
	for boat in boats.values():
		boat.has_flower = false
	flower_total = 0
	reunion.position.x -= 60
	# The first skull follows La Fiesta’s lane past her bow. Crossing to
	# El Sol puts the runner on the far side of the skull’s sweep.
	_calabrija(Vector2(790, 395), -88, .4)

func _place_reunion(at: Vector2) -> void:
	super(at)
	var pulse: Vector2 = REUNION_PULSE[4 if delivery_index == 3 else delivery_index]
	reunion.beat_seconds = 60.0 / pulse.x
	reunion.song_accent = pulse.y

func _ready() -> void:
	super()
	_set_canal_view(true)
	_prepare_side_art()
	if DisplayServer.get_name() == "headless": return
	# Draw one real side frame behind the opaque canal on the starting quay.
	# Control is live throughout, including before frame_post_draw.
	world.show()
	scenery.show()
	RenderingServer.frame_post_draw.connect(_finish_side_warmup, CONNECT_ONE_SHOT)

func _finish_side_warmup() -> void:
	if depth.active and _view_dissolve == null:
		world.hide()
		scenery.hide()

func _prepare_side_art() -> void:
	if not mixed_delivery:
		for boat: Boat in boats.values():
			boat.texture = HULL_PAINTINGS[boat.arch_frame]
			if auto_run and preload("res://scripts/salta_boat_name.gd").LIVERIES.has(boat.boat_id):
				var plate := preload("res://scripts/salta_boat_name.gd").new()
				plate.build(boat)
				boat.add_child(plate)
		player.ensure_side_pose()
		for crow in crows: crow.ensure_side_pose()
		for moth in moths: moth.ensure_side_pose()
	_ensure_side_marks()

func _physics_process(delta: float) -> void:
	if finished or menu_open: return
	if not delivery_started and player.position.x >= START_LINE:
		delivery_started = true
	if delivery_started:
		# A splash is part of the run. The pause menu and app interruptions
		# suspend this gameplay clock while the Suno performance keeps playing.
		delivery_elapsed = minf(delivery_elapsed + delta, delivery_limit)
		if delivery_limit - delivery_elapsed < 0.00001:
			delivery_elapsed = delivery_limit
			_time_up()
			return
	super(delta)

func _process(delta: float) -> void:
	if not delivery_timed_out: super(delta)

func _course_tick(_delta: float) -> void:
	if not delivery_started or not player.is_on_floor(): return
	var floor_body := depth.standing_surface()
	match delivery_leg:
		0, 2:
			var id := delivery_boat_ids[delivery_leg >> 1]
			var boat: Boat = boats[id]
			if floor_body == boat and (id not in roof_pickups or boat.on_roof(player.position)):
				_exchange()
		1:
			if floor_body == quays[1] and _at_counter(0):
				_exchange()
				checkpoint = checkpoint_quays[floor_body]
		3:
			if floor_body == quays.back() and _at_counter(1):
				_exchange()
				_finish()

func handoff_area(index: int) -> Rect2:
	var counter := delivery_counters[index]
	# A runner touching down just past the basket can still hand it over.
	# Keep the far edge and the correct bank meaningful on later routes.
	if delivery_index == 0 and not auto_run:
		return counter.grow_individual(24, 0, 52, 0)
	return counter

func _at_counter(index: int) -> bool:
	var counter := handoff_area(index)
	var across: float = depth.lateral if depth.active else counter.get_center().y
	return counter.has_point(Vector2(player.position.x, across))

func _exchange() -> void:
	delivery_leg += 1
	if delivery_leg < 4: ensemble.salute(player.position)
	_play_effect(FLOWER, -17)

func ferry_cue() -> StringName:
	if delivery_index == 0 and not auto_run and delivery_leg == 1 and depth.active \
			and player.position.x > 966 and player.velocity.x > 80:
		return &"florist"
	return &""

func needs_delivery_sign() -> bool:
	return delivery_index == 0 and not auto_run and delivery_best_ms == 0

func delivery_target_name() -> String:
	match delivery_leg:
		0, 2: return boats[delivery_boat_ids[delivery_leg >> 1]].display_name
		1: return words("Florist", "Florista")
	return "Fiesta"

func _can_claim_checkpoint() -> bool:
	return delivery_leg >= 2

func _can_finish() -> bool:
	return delivery_leg == 4

func _save_clear() -> void:
	campaign.complete_delivery(delivery_index, roundi(delivery_elapsed * 1000.0))

func _time_up() -> void:
	delivery_timed_out = true
	finished = true
	player.active = false
	player.clear_input()
	player.velocity = Vector2.ZERO
	for boat in boats.values(): boat.frozen = true
	hud.show_card(true)

func open_next_stage() -> void:
	if finished and not delivery_timed_out:
		open_delivery(campaign.next_delivery(delivery_index))

func _on_course_replay() -> void:
	delivery_leg = 0
	delivery_elapsed = 0
	delivery_started = false
	delivery_timed_out = false
	for boat in boats.values():
		boat.clock = 0
		boat.position = boat.at_time(0)
		boat.reset_physics_interpolation()
