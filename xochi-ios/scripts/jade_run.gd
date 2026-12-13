extends "res://scripts/flower_run.gd"
## A full Salta refrain from the florist, across the chinampas, to the fiesta.

const JADE_RECORD := "user://jade-chorus-v1.json"
const HIGH_WATER_RECORD := "user://crecida-v1.json"
@export var high_water := false
var record_path := JADE_RECORD
# Coordinates follow the deck line, including the turn toward the band.
const BLOOMS := [Vector3(3570, 370, -38), Vector3(5270, 378, 18), Vector3(6600, 380, 34)]
# Two rising feathers per wide crossing. The first is just above the bow,
# the second is by Xochi's feet at the crest of an ordinary leap.
const LIFT_MARKS := [
	Vector3(3240, 507, -57), Vector3(3455, 375, -38),
	Vector3(4160, 514, -5), Vector3(4380, 383, -5),
	Vector3(6325, 516, 60), Vector3(6545, 384, 34),
	Vector3(7715, 517, 36), Vector3(7935, 385, 18)]
# The outer arches trace a second, delayed flick. The middle arch stays low.
const HIGH_BLOOMS := [Vector3(3630, 236, -38), Vector3(5270, 378, 18), Vector3(6690, 246, 34)]
var blooms := BLOOMS
var gathered := [false, false, false]
var bloom_count := 0
var burst_time := -1.0
var used_jade_shortcut := false
var missed_second_crow := false
var jade_best_ms := 0
var previous_jade_best_ms := 0

func _ready() -> void:
	super()
	if high_water: _set_canal_view(false)
	var petals := preload("res://scripts/jade_petals.gd").new()
	petals.build(self)
	hud.add_child(petals)
	hud.move_child(petals, 0)

func _configure_course() -> void:
	super()
	if high_water:
		record_path = HIGH_WATER_RECORD
		blooms = HIGH_BLOOMS
	jade_best_ms = _read_record(record_path)
	if jade_best_ms == 0: jade_best_ms = _read_record(record_path + ".bak")
	previous_jade_best_ms = jade_best_ms
	auto_run = true
	stage_title = "La Crecida" if high_water else "Jade run"
	next_scene = ""
	finish_x = 8440
	course_width = 8840
	respawns[0] = Vector2(100, 548)
	delivery_leg = 2
	delivery_limit = INF
	delivery_boat_ids = ["lirio", "amor"]
	roof_pickups = ["amor"]
	delivery_counters = [Rect2(55, -110, 105, 195), Rect2(8340, -117, 470, 207)]
	canal_lanes = {"Launch": Vector2(0, 115), "Mooring": Vector2(0, 148),
			"lirio": Vector2(99, 78), "sol": Vector2(100, 78),
			"amor": Vector2(-22, 95), "Mercado": Vector2(-18, 126),
			"jacaranda": Vector2(-69, 80), "palma": Vector2(-57, 88),
			"Chinampa": Vector2(-5, 132), "luna": Vector2(-72, 69),
			"lucero": Vector2(-10, 110), "cielo": Vector2(46, 94),
			"nube": Vector2(60, 72), "Embarcadero": Vector2(18, 125), "azucena": Vector2(36, 106),
			"Arrival": Vector2(-14, 122)}

func _build_course() -> void:
	_quay("Launch", -365, 550, 355)
	_quay("Mooring", -6, 550, 392)
	# La Fiesta peels off the quay as El Sol comes back to meet it. The
	# two crews pole on different counts. A rider can read the closing
	# gap and steer into the next boat without waiting for a single beat.
	_boat("lirio", "La Fiesta", Vector2(630, 557), Vector2(72, 5), 350, 1, -.8, false)
	boats.lirio.frequency = 1.9
	boats.lirio.cross_drift = 49.0
	boats.lirio.cross_frequency = 1.65
	boats.lirio.cross_phase = .22
	_boat("sol", "El Sol", Vector2(1105, 554), Vector2(55, 6), 335, 2, 5.3, false)
	boats.sol.frequency = 2.05
	boats.sol.cross_drift = -49.0
	boats.sol.cross_frequency = 2.05
	boats.sol.cross_phase = 2.5
	_boat("amor", "Amor", Vector2(1433, 536), Vector2(5, 3), 475, 3, .6, false)
	# The flower shade reaches toward El Sol's approach. A runner who flicks
	# on the last hop can land on its stern; later jumps reach the floral arch.
	boats.amor.set_canopy(Vector2(-200, 126), 89)
	# The former finish is a broad market landing. Let the roof's momentum
	# carry Xochi through the handoff into two close, alternating hulls.
	_quay("Mercado", 1645, 532, 604)
	_boat("jacaranda", "Jacaranda", Vector2(2575, 539), Vector2(13, 3), 514, 3, .3, false)
	boats.jacaranda.cross_drift = 18.0
	boats.jacaranda.cross_frequency = 1.4
	if high_water:
		_boat("palma", "La Palma", Vector2(3100, 541), Vector2(13, 3), 450, 2, 1.8, false)
	else:
		_boat("palma", "La Palma", Vector2(3183, 541), Vector2(13, 3), 592, 2, 1.8, false)
	boats.palma.cross_drift = -12.0
	boats.palma.cross_frequency = 1.3
	# With the water up, La Luna has left. Reach the little island on a
	# delayed second flick, then take the helmet or clear the water yourself.
	if high_water:
		_quay("Chinampa", 3890, 548, 335)
	else:
		_quay("Chinampa", 3710, 548, 485)
		_boat("luna", "La Luna", Vector2(4518, 552), Vector2(11, 3), 493, 1, .8, false)
	_boat("lucero", "Lucero", Vector2(4975, 551), Vector2(13, 4), 358, 3, 2.1, false)
	_boat("cielo", "Cielo", Vector2(5680, 549), Vector2(14, 3), 588, 2, .4, false)
	if high_water:
		_boat("nube", "Nube", Vector2(6220, 550), Vector2(9, 3), 335, 3, .9, false)
		_quay("Embarcadero", 6965, 554, 360)
		_boat("azucena", "Azucena", Vector2(7570, 552), Vector2(16, 4), 430, 1, 1.7, false)
	else:
		_boat("nube", "Nube", Vector2(6286, 550), Vector2(9, 3), 419, 3, .9, false)
		_quay("Embarcadero", 6720, 554, 565)
		_boat("azucena", "Azucena", Vector2(7744, 552), Vector2(16, 4), 687, 1, 1.7, false)

	# The last stretch of open water is too wide for a deck hop. The
	# final bow leaves room to read the quay, flick, then correct in air.
	_quay("Arrival", 8340, 530, course_width - 8340)
	_place_reunion(Vector2(8482, 530))
	_crow(754, 792, 531, .45)
	crows[0].shortcut = true
	var second_helmet := 4550 if high_water else 4465
	_crow(second_helmet, second_helmet + 38, 571, .25, true)
	crows[1].shortcut = true
	# The two long banks frame the chorus: skim the left decks or take the
	# high skull over La Palma, then race the reverse pass beside Azucena.
	_calabrija(Vector2(2995, 410), -104, .9)
	_moth(Vector2(5875, 420), 2.0)
	_calabrija(Vector2(7500, 415), 94, 2.5, -1)
	_pennants(Vector2(1840, 532))
	_pennants(Vector2(4040 if high_water else 3895, 548))
	_pennants(Vector2(8600, 530))

func _physics_process(delta: float) -> void:
	if not menu_open and not finished and not retrying:
		if not auto_run_started:
			# Keep the visible lanes and helmet exactly where the player can
			# study them. Boats normally tick independently of the course.
			for boat: Boat in boats.values(): boat.frozen = true
			return
		if not delivery_started:
			delivery_started = true
			if not music.playing: music.play(song_start)
			for boat: Boat in boats.values(): boat.frozen = false
	super(delta)

func _course_tick(delta: float) -> void:
	if not used_jade_shortcut:
		used_jade_shortcut = crows[0].defeated or crows[1].defeated
	if delivery_leg == 3 and not player.is_on_floor():
		_gather_marigold()
	super(delta)

func _gather_marigold() -> void:
	var center := player.position - Vector2(0, 38)
	for i in blooms.size():
		var bloom: Vector3 = blooms[i]
		if gathered[i] or absf(bloom.x - center.x) > 42.0: continue
		var point := Vector2(bloom.x, bloom.y)
		if depth.active:
			if absf(bloom.z - depth.lateral) > 55.0 or absf(bloom.y - center.y) > 33.0: continue
		else:
			var projected: Vector2 = side_stage.project_point(point, bloom.z)
			if projected.distance_to(side_stage.project_point(center, depth.lateral)) > 46.0: continue
		gathered[i] = true
		bloom_count += 1
		burst_time = delivery_elapsed
		ensemble.salute(player.position)
		_play_effect(FLOWER, -19)
		break

func _after_retry() -> void:
	# Show the safer option on the approach after a collision. The same
	# crow, water, and landing windows are waiting on the next attempt.
	var caught := _miss_kind == &"crow" and _splash_at.x > 4000
	_splash_left = 0
	for foe in flyers.get_children(): foe.reset_flight()
	_on_course_replay()
	missed_second_crow = high_water and caught

func _on_course_replay() -> void:
	super()
	delivery_leg = 2
	gathered.fill(false)
	bloom_count = 0
	burst_time = -1.0
	used_jade_shortcut = false
	missed_second_crow = false

func _read_record(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return 0
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary: return 0
	if json.data.get("version") != 1: return 0
	var ms = json.data.get("best_ms")
	if not (ms is int or ms is float) or ms <= 0 or int(ms) != ms: return 0
	return int(ms)

func _save_clear() -> void:
	if not finished or delivery_leg != 4: return
	previous_jade_best_ms = jade_best_ms
	var ms := roundi(delivery_elapsed * 1000.0)
	if ms <= 0 or (jade_best_ms > 0 and ms >= jade_best_ms): return
	# Keep the good backup if the primary was truncated. The shared writer
	# otherwise copies the old primary over the backup before its atomic rename.
	if FileAccess.file_exists(record_path) and _read_record(record_path) == 0:
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(record_path)) != OK:
			push_warning("Could not replace the damaged Jade Run record.")
			return
	if preload("res://scripts/progress.gd").write_atomic_json(record_path, {"version": 1, "best_ms": ms}):
		jade_best_ms = ms
	else:
		push_warning("Could not save the Jade Run record.")
