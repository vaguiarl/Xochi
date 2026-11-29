extends "res://tests/delivery_profile.gd"
## Hold one native app process across repeated route changes, misses and wins.
var races: Array[Dictionary] = []
var session_start := 0
var requested_seconds := 0
var session_complete := false
var recovered_in: Array[bool] = []

func configure_run() -> void:
	super()
	wide = true

func water_retry(next_quay: Node2D, rear: bool, leg: int) -> void:
	await super(next_quay, rear, leg)
	if failure.is_empty(): recovered_in.append(rear)

func run() -> void:
	start_profile()
	requested_seconds = int(ProjectSettings.get_setting("xochi_profile/soak_seconds"))
	session_start = Time.get_ticks_usec()
	var round_number := 0
	while (Time.get_ticks_usec() - session_start < requested_seconds * 1000000 or round_number < 3):
		round_number += 1
		level = null
		player = null
		playback = null
		await visit_quays(round_number, true)
		held = ""
		stick_held = false
		strafe_speed = 0
		jumps = 0
		hyper_jumps = 0
		frame_us.clear()
		water_recovery_us.clear()
		was_splashing = false
		cuts = [0, 0]
		cut_end_us = 0
		race_frames_at_launch = 0
		previous_tick = 0
		last_section = -1
		worst_frame = {"ms": 0.0}
		cleared_run = false
		recovered_in.clear()
		announce_entry("res://trenza_canal.tscn", "race", round_number)
		race_requested_us = Time.get_ticks_usec()
		process_frame.connect(_sample_race)
		await drive_delivery()
		process_frame.disconnect(_sample_race)
		if not failure.is_empty(): return
		if not check(cleared_run and level.delivery_leg == 4 and level.misses == 2
				and recovered_in == [false, true] and cuts.min() > 0 and not frame_us.is_empty()
				and water_recovery_us.has("side") and water_recovery_us.has("canal")
				and level.music.playing and level.music.get_stream_playback() == playback,
				"Complete both handoffs, camera turns and recoveries on the same playing song"): return
		var metrics := race_metrics()
		metrics.merge({"round": round_number, "race_seconds": level.delivery_elapsed, "misses": level.misses,
			"orders": int(level.delivery_leg / 2), "jumps": jumps,
			"recovery_views": ["side", "canal"], "original_song_playback": true})
		races.append(metrics)
		# This is an independently readable checkpoint if iOS kills or suspends the app.
		save_session(report_path + ".progress")
	session_complete = true
	_write_report()
	playback = null
	level.queue_free()
	for i in 14:
		if DisplayServer.get_name() == "headless": OS.delay_msec(16)
		await step()
	quit()

func save_session(path: String) -> void:
	var report := {"completed": session_complete and failure.is_empty(), "soak_seconds": requested_seconds,
		"session_seconds": (Time.get_ticks_usec() - session_start) * .000001, "quays": visits, "races": races}
	if not failure.is_empty(): report["failure"] = failure
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(report))

func _write_report() -> void:
	# The route spec marks the mariachi on every arrival. Publish the final
	# report only once the requested session has finished or a real check failed.
	if not report_path.is_empty() and (session_complete or not failure.is_empty()):
		save_session(report_path)
