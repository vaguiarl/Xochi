extends "res://scripts/salta_main.gd"
## Deliver two bouquets on the live Salta crossing. Each exchange needs both
## firm footing on the right vessel/quay and the correct package in sequence.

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

func _place_reunion(at: Vector2) -> void:
	super(at)
	reunion.beat_seconds = 60.0 / REUNION_PULSE[delivery_index].x
	reunion.song_accent = REUNION_PULSE[delivery_index].y

func _ready() -> void:
	super()
	_set_canal_view(true)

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
	var feet := Vector2(player.position.x, depth.lateral)
	match delivery_leg:
		0, 2:
			var id := delivery_boat_ids[delivery_leg >> 1]
			var boat: Boat = boats[id]
			if floor_body == boat and (id not in roof_pickups or boat.on_roof(player.position)):
				_exchange()
		1:
			if floor_body == quays[1] and delivery_counters[0].has_point(feet):
				_exchange()
				checkpoint = checkpoint_quays[floor_body]
		3:
			if floor_body == quays.back() and delivery_counters[1].has_point(feet):
				_exchange()
				_finish()

func _exchange() -> void:
	delivery_leg += 1
	if delivery_leg < 4: ensemble.salute(player.position)
	_play_effect(FLOWER, -17)

func ferry_cue() -> StringName:
	return &""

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
	if finished and not delivery_timed_out and delivery_index + 1 < campaign.DELIVERY_SCENES.size():
		open_delivery(delivery_index + 1)

func _on_course_replay() -> void:
	delivery_leg = 0
	delivery_elapsed = 0
	delivery_started = false
	delivery_timed_out = false
	for boat in boats.values():
		boat.clock = 0
		boat.position = boat.at_time(0)
		boat.reset_physics_interpolation()
