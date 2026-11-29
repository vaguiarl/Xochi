extends "res://tests/trenza_canal_spec.gd"
## Run with a real renderer at normal speed. Sample the same four
## launch quays on three visits, then drive both camera turns and the handoffs.
## Frame times are engine callback intervals. The OS must measure footprint.

var visits: Array[Dictionary] = []
var frame_us: Array[int] = []
var cuts: Array[int] = [0, 0]
var cut_end_us := 0
var race_requested_us := 0
var race_frames_at_launch := 0
var race_open_ms := 0.0
var worst_frame := {"ms": 0.0}
var water_recovery_us := {}
var was_splashing := false
var last_section := -1
var previous_tick := 0
var cleared_run := false
var report_path := ""
var campaign_file := ""
var failure := ""

func configure_run() -> void:
	movie = true
	if OS.get_name() != "iOS":
		root.size = Vector2i(1560, 720)

func start_profile() -> void:
	report_path = ProjectSettings.globalize_path("user://delivery-profile.json")
	campaign_file = "user://perf-campaign-%d.json" % OS.get_process_id()
	preload("res://scripts/salta_campaign.gd").save_path = campaign_file
	use_test_buttons()

func announce_entry(scene: String, stage: String, visit: int) -> void:
	var line := "[DeliveryProfile] entering %s for %s, visit %d at %.3f" % [scene, stage, visit, Time.get_unix_time_from_system()]
	print(line)
	# Apple may send standard engine output to the unified log. Keep a
	# flushed marker in the QA sandbox before each resource load as well.
	var path := "user://delivery-events.log"
	var log_file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if log_file:
		log_file.seek_end()
		log_file.store_line(line)
		log_file.flush()

func visit_quays(visit: int, use_route_picker := false) -> void:
	var routes := preload("res://scripts/salta_campaign.gd").DELIVERY_SCENES
	for index in routes.size():
		var scene: String = routes[index]
		announce_entry(scene, "quay", visit)
		var opened := Time.get_ticks_usec()
		if use_route_picker and current_scene and current_scene.has_method("open_delivery"):
			if not current_scene.finished:
				current_scene.toggle_menu()
			current_scene.hud.show_stage_picker()
			current_scene.open_delivery(index)
		else:
			change_scene_to_file(scene)
		await scene_changed
		# Allow previous-scene GPU frees and HUD/font uploads to settle.
		var first_pair_ms := 0.0
		for frame in 90:
			await process_frame
			if frame == 1: first_pair_ms = (Time.get_ticks_usec() - opened) * .001
		visits.append({
			"route": scene.get_file().get_basename(), "visit": visit, "scene_first_two_frames_ms": first_pair_ms,
			"unix_s": Time.get_unix_time_from_system(),
			"texture_bytes": int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"orphan_nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		})

func run() -> void:
	start_profile()
	var visits_per_route := 0 if ProjectSettings.get_setting("xochi_profile/first_race", false) else 3
	for visit in visits_per_route:
		await visit_quays(visit + 1)
	announce_entry("res://trenza_canal.tscn", "race", 1)
	process_frame.connect(_sample_race)
	race_requested_us = Time.get_ticks_usec()
	await super()

func _sample_race() -> void:
	if not is_instance_valid(level): return
	if race_frames_at_launch < 2:
		race_frames_at_launch += 1
		race_open_ms = (Time.get_ticks_usec() - race_requested_us) * .001
	if not level.delivery_started or level.finished or level.menu_open:
		previous_tick = 0
		was_splashing = false
		return
	var now := Time.get_ticks_usec()
	var splashing: bool = level._splash_left > 0 and level._miss_kind == &"water"
	if previous_tick:
		var elapsed := now - previous_tick
		frame_us.append(elapsed)
		# Include the first interval that draws the spray and the one that clears it.
		if splashing or was_splashing:
			var view := "canal" if level.depth.active else "side"
			water_recovery_us[view] = maxi(water_recovery_us.get(view, 0), elapsed)
		if level.camera_leg > 0 and level.camera_leg != last_section:
			cut_end_us = now + 300000
		# Count the first long frame that straddles the end of the turn.
		if level.camera_leg > 0 and previous_tick <= cut_end_us:
			cuts[level.camera_leg - 1] = maxi(cuts[level.camera_leg - 1], elapsed)
		if elapsed * .001 > worst_frame.ms:
			worst_frame = {"ms": elapsed * .001, "race_s": level.delivery_elapsed, "section": level.camera_leg}
	last_section = level.camera_leg
	was_splashing = splashing
	previous_tick = now

func check(condition: bool, message: String) -> bool:
	if not condition and failure.is_empty():
		failure = message
		_write_report()
	return super(condition, message)

func mark(event: String) -> void:
	super(event)
	if event == "mariachi handoff":
		cleared_run = true
		_write_report()

func race_metrics() -> Dictionary:
	frame_us.sort()
	var report := {"race_open_ms": race_open_ms, "race_frames": frame_us.size(), "worst_300ms_turn_us": cuts, "worst_frame": worst_frame}
	if not water_recovery_us.is_empty():
		report["worst_water_recovery_us"] = water_recovery_us.duplicate()
	if not frame_us.is_empty():
		for p: int in [50, 95, 99, 100]:
			report["p%d_us" % p] = frame_us[ceili(frame_us.size() * p / 100.0) - 1]
		var slow := 0
		for t in frame_us:
			if t > 100000: slow += 1
		report["over_100_ms"] = slow
	return report

func _write_report() -> void:
	var report := race_metrics()
	report["completed"] = cleared_run and failure.is_empty()
	report["quays"] = visits
	if not failure.is_empty(): report["failure"] = failure
	var json := JSON.stringify(report)
	print("[DeliveryProfile] ", json)
	if not report_path.is_empty():
		var file := FileAccess.open(report_path, FileAccess.WRITE)
		if file: file.store_line(json)

func _finalize() -> void:
	if not cleared_run: _write_report()
	if not campaign_file.is_empty():
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(campaign_file + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign_file + suffix))
	super()
