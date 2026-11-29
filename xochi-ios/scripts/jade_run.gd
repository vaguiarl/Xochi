extends "res://scripts/flower_run.gd"
## A single dahlia order from the florist's mooring. Both lines use the
## same roof, basket and clock. The jade stomp briefly accelerates Xochi.

const JADE_RECORD := "user://jade-run-v1.json"
var used_jade_shortcut := false
var jade_best_ms := 0
var previous_jade_best_ms := 0

func _configure_course() -> void:
	super()
	jade_best_ms = _read_record(JADE_RECORD)
	if jade_best_ms == 0: jade_best_ms = _read_record(JADE_RECORD + ".bak")
	previous_jade_best_ms = jade_best_ms
	auto_run = true
	stage_title = "Jade run"
	next_scene = ""
	course_width = 2110
	respawns[0] = Vector2(100, 548)
	delivery_leg = 2
	delivery_limit = INF
	delivery_boat_ids = ["lirio", "amor"]
	roof_pickups = ["amor"]
	delivery_counters = [Rect2(55, -110, 105, 195), Rect2(1665, -100, 370, 185)]
	canal_lanes = {"Launch": Vector2(0, 115), "Mooring": Vector2(0, 148),
			"lirio": Vector2(99, 78), "sol": Vector2(100, 78),
			"amor": Vector2(-22, 95), "Arrival": Vector2(-12, 120)}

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
	_quay("Arrival", 1645, 532, 465)
	_place_reunion(Vector2(1730, 532))
	_crow(754, 792, 531, .45)
	crows[0].shortcut = true
	_pennants(Vector2(1700, 532))

func _physics_process(delta: float) -> void:
	if not menu_open and not finished and not retrying:
		if not auto_run_started:
			# Keep the visible lanes and helmet exactly where the player can
			# study them. Boats normally tick independently of the course.
			for boat: Boat in boats.values(): boat.frozen = true
			return
		if not delivery_started:
			delivery_started = true
			for boat: Boat in boats.values(): boat.frozen = false
	super(delta)

func _course_tick(delta: float) -> void:
	var previous_leg := delivery_leg
	super(delta)
	if previous_leg == 2 and delivery_leg == 3:
		used_jade_shortcut = crows[0].defeated

func _after_retry() -> void:
	_splash_left = 0
	_on_course_replay()

func _on_course_replay() -> void:
	super()
	delivery_leg = 2
	used_jade_shortcut = false
	crows[0].reset_flight()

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
	if FileAccess.file_exists(JADE_RECORD) and _read_record(JADE_RECORD) == 0:
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(JADE_RECORD)) != OK:
			push_warning("Could not replace the damaged Jade Run record.")
			return
	if preload("res://scripts/progress.gd").write_atomic_json(JADE_RECORD, {"version": 1, "best_ms": ms}):
		jade_best_ms = ms
	else:
		push_warning("Could not save the Jade Run record.")
