extends "res://tests/salta_route_spec.gd"
## Play all five stages in one session. A second process relaunches the game
## against the same temporary player profile to check disk-backed unlocks.
## Add -- --full-song to wait for the actual Fiesta OGG to finish in wall time.

var readback := -1
var listen_to_end := false
const STAGE_NAMES := ["Salta", "Corrientes", "Faroles", "Espejo", "Fiesta"]
const SONG_IDS := ["ff2cb9e8", "9028b2e0", "47903d84", "578502e7", "154a250c"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3 and args[0] == "--readback" and args[1].begins_with("Xochi-QA-") and args[1].is_valid_filename():
		readback = args[2].to_int()
		listen_to_end = "--listen" in args
		open_test_profile(args[1], false)
		run.call_deferred()
	else:
		super()

func bind_game() -> void:
	if level == current_scene: return
	level = current_scene
	player = level.player
	held = ""
	player.jumped.connect(func(hyper: bool):
		if hyper: hyper_jumps += 1
		else: jumps += 1)

func control(id: String) -> Button:
	return level.find_child(id, true, false) as Button

func press(id: String) -> void:
	var button := control(id)
	if not check(is_instance_valid(button) and button.is_visible_in_tree(), "Missing visible " + id): return
	var point := button.get_global_rect().get_center()
	if not check(root.get_visible_rect().has_point(point), "Touch target outside the viewport: " + id): return
	var changes_route := not button.disabled and (id == "NextStage" or id.begins_with("Stage_"))
	var source := level.get_instance_id()
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = point
		event.pressed = down
		root.push_input(event, true)
		await step()
	if changes_route:
		var deadline := Time.get_ticks_msec() + 15000
		while current_scene == null or current_scene.get_instance_id() == source:
			if Time.get_ticks_msec() >= deadline:
				push_error("Timed out opening route from " + id)
				quit(1)
				return
			await step()
	for i in 8: await step()
	bind_game()

func stage_is(index: int) -> bool:
	var audio := level.music.stream as AudioStreamOggVorbis
	if not check(is_instance_valid(level.ensemble) and not level.ensemble.performers.is_empty(),
			"Meet the stage's onlookers: " + STAGE_NAMES[index]): return false
	if not check(level.calabrijas.size() == 1 and level.calabrijas[0].encore == (index == 4),
			"Calabrija must play her chapter part in " + STAGE_NAMES[index]): return false
	return check(level.stage_index == index and level.scene_file_path == level.campaign.SCENES[index]
			and level.music.playing and audio != null and SONG_IDS[index] in audio.tags.get("description", ""),
			"Enter the expected stage with its authored Suno recording: " + STAGE_NAMES[index])

func picker(highest: int) -> void:
	await press("Menu")
	await press("StageSelect")
	for index in 5:
		var button := control("Stage_%d" % index)
		if not check(is_instance_valid(button) and button.is_visible_in_tree() and button.disabled == (index > highest),
				"Unexpected lock status for " + STAGE_NAMES[index]): return
	if highest < 4:
		var instance := level.get_instance_id()
		await press("Stage_4")
		if not check(level.get_instance_id() == instance and is_instance_valid(control("StageBack")), "Tapping a locked stage must stay in the picker"): return

func music_miss() -> void:
	var playback: AudioStreamPlayback = level.music.get_stream_playback()
	var last: float = level.music.get_playback_position()
	var splash := -1.0
	var active_ticks := 0
	var misses: int = level.misses
	run_direction(1)
	for frame in 270:
		OS.delay_msec(8)
		await step()
		var now: float = level.music.get_playback_position()
		if not check(level.music.playing and playback == level.music.get_stream_playback() and now + .002 >= last,
				"A fresh stage's recording should keep playing through a fall"): return
		last = now
		if level.retrying:
			if splash < 0.0:
				run_direction(0)
				splash = now
			active_ticks += 1
		elif splash >= 0.0 and player.active and player.is_on_floor(): break
	run_direction(0)
	if not check(level.misses == misses + 1 and level._miss_kind == &"water" and active_ticks > 0 and active_ticks <= 36 and last > splash + .04,
			"Real water fall should restore control with an advancing playhead"): return
	print("[Campaign] ", level.name, " real retry in ", active_ticks, " ticks.")
	await press("Menu")
	await press("Replay")

func ride_mango() -> void:
	var boat: Node2D = level.boats.mango
	await walk_to(355)
	await leap(boat, -58)
	run_direction(0)
	for i in 15: await step()
	var passenger: Node2D
	for actor in level.ensemble.performers:
		if actor.get_parent() == boat:
			passenger = actor
			break
	if not check(is_instance_valid(passenger), "Mango must carry its dancer"): return
	var rider_position := boat.to_local(passenger.global_position)
	var feet := boat.to_local(player.position)
	var start := boat.position
	var travel := 0.0
	for i in 110:
		await step()
		travel = maxf(travel, start.distance_to(boat.position))
	if not check(travel > 12 and standing_on(boat) and feet.distance_to(boat.to_local(player.position)) < 15
			and rider_position.distance_to(boat.to_local(passenger.global_position)) < 5 and level.misses == 0,
			"Xochi and the dancer should ride the moving regatta deck together"): return
	await picker(1)
	await press("Stage_1")

func play_intro() -> void:
	var fiesta: Node2D = level.boats.fiesta
	var sol: Node2D = level.boats.sol
	var amor: Node2D = level.boats.amor
	var luna: Node2D = level.boats.luna
	var mooring := level.find_child("Mooring", true, false) as Node2D
	var arrival := level.find_child("Arrival", true, false) as Node2D
	await walk_to(320)
	await next_cue(level.crows[0], &"recover")
	await leap(fiesta, -75)
	await leap(sol, -75)
	await walk_to(sol.position.x)
	var salutes_before: int = level.ensemble.salutes
	var claps_before: int = level.ensemble.claps_played
	var song: AudioStreamPlayback = level.music.get_stream_playback()
	await leap(mooring, 70, true, 14)
	run_direction(0)
	# The crowd schedules a clap on the next actual song beat. The mixer uses
	# wall time when the physics test is running with --fixed-fps.
	for frame in 150:
		OS.delay_msec(10)
		await step()
		if level.ensemble.claps_played > claps_before: break
	if not check(level.ensemble.claps_played > claps_before, "The checkpoint should sound its beat-timed palmas"): return
	if not check(level.checkpoint == 1 and level.ensemble.salutes > salutes_before and level.music.get_stream_playback() == song,
			"Reaching the mooring should draw a salute while the same song plays"): return
	await walk_to(1320)
	await next_cue(level.crows[1], &"recover")
	await leap(amor, -58)
	await walk_to(amor.position.x + 38)
	await leap(luna, -20)
	# Leave from the middle of Luna's canopy to pass above the arrival moth.
	await walk_to(luna.position.x + 24)
	await leap(arrival, 70)
	run_direction(1)
	for i in 100:
		await step()
		if level.finished: break
	run_direction(0)
	check(level.finished, "Salta must finish at the actual far quay")

func read_saved_game(highest: int, listen := false) -> bool:
	var args := PackedStringArray(["--headless", "--fixed-fps", "60", "--quit-after", "30000", "--path",
			ProjectSettings.globalize_path("res://"), "--script", "res://tests/campaign_navigation_spec.gd",
			"--", "--readback", test_profile, str(highest)])
	if listen: args.append("--listen")
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), args, output, true)
	var log_text := "\n".join(output)
	if code != 0 or not "[Campaign] RELAUNCH PASS" in log_text:
		printerr(log_text)
		return check(false, "Fresh process did not restore the earned campaign")
	for line in log_text.split("\n"):
		if "[Campaign] OGG ended" in line: print(line)
	print("[Campaign] Fresh process restored ", STAGE_NAMES[highest], ".")
	return true

func run() -> void:
	root.size = Vector2i(1560, 720) if "--wide" in OS.get_cmdline_user_args() else Vector2i(1280, 720)
	change_scene_to_file("res://salta.tscn")
	await scene_changed
	bind_game()
	for i in 8: await step()
	if readback >= 0:
		await picker(readback)
		await press("Stage_%d" % readback)
		if not stage_is(readback): return
		if not check(level.campaign.highest_unlocked == readback and level.campaign.cleared == (readback == 4),
				"Fresh process loaded the wrong completion state"): return
		if listen_to_end: await natural_fiesta()
		print("[Campaign] RELAUNCH PASS")
	else:
		await campaign()
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	quit()

func campaign() -> void:
	if not stage_is(0): return
	await picker(0)
	await press("StageBack")
	await press("Resume")
	await play_intro()
	if not check(level.campaign.highest_unlocked == 1, "Salta completion must unlock Corrientes"): return
	if not read_saved_game(1): return
	await press("NextStage")
	for index in range(1, 5):
		if not stage_is(index): return
		if not check(level.campaign.highest_unlocked == index, "Unexpected unlock at " + STAGE_NAMES[index]): return
		if index == 1 or index == 2: await music_miss()
		if index == 1: await ride_mango()
		match index:
			1, 2: await load("res://tests/canal_campaign_lines.gd").play(self, index)
			3: await load("res://tests/espejo_touch_path.gd").new().cross(self)
			4: await load("res://tests/fiesta_route.gd").play(self)
		if index < 4:
			if not check(level.finished, "Did not finish " + STAGE_NAMES[index]): return
			await press("NextStage")

	if not check(level.dancing and not level.finished and level.music.playing and level.ensemble.salutes > 0,
			"Fiesta arrival should begin the dance over its continuing recording"): return
	await press("FinishFiesta")
	if not check(level.finished and level.campaign.cleared and level.find_child("CampaignComplete", true, false) != null,
			"Voluntary finish must show campaign completion and save it"): return
	await press("Replay")
	if not check(level.stage_index == 4 and not level.finished and not level.dancing and level.ensemble.salutes == 0,
			"Replay must restart Fiesta and restore its waiting ensemble"): return
	await load("res://tests/fiesta_route.gd").play(self, true)
	if not check(level.dancing and level.misses == 0, "Reach the family with the optional crown bounce"): return
	await press("FinishFiesta")
	await press("Replay")
	await picker(4)
	await press("Stage_0")
	if not stage_is(0): return
	if not read_saved_game(4, "--full-song" in OS.get_cmdline_user_args()): return
	print("[Campaign] PASS: all five actual finishes, four NextStage buttons, locks, selection, replay and persisted victory.")

func natural_fiesta() -> void:
	var ended := []
	level.music.finished.connect(func(): ended.append(true))
	await load("res://tests/fiesta_route.gd").play(self)
	if not check(level.dancing and not level.finished and level.music.playing, "Reach the final dance before the song ends"): return
	var song: AudioStream = level.music.stream
	var last: float = level.music.get_playback_position()
	var playback: AudioStreamPlayback = level.music.get_stream_playback()
	var deadline := Time.get_ticks_msec() + int((song.get_length() - last + 12.0) * 1000)
	# The Vorbis mixer advances in real time under --fixed-fps. Leave it playing.
	while not level.finished and Time.get_ticks_msec() < deadline:
		OS.delay_msec(15)
		await step()
		if level.music.playing and ended.is_empty():
			var now: float = level.music.get_playback_position()
			if not check(playback == level.music.get_stream_playback() and now + .002 >= last, "The final dance rewound its recording"): return
			last = now
	if not check(not ended.is_empty() and level.finished and last >= song.get_length() - .8
			and level.find_child("CampaignComplete", true, false) != null, "The actual end of the recording should finish Fiesta"): return
	if not check(level.ensemble.calls_played == 2, "Both visible-trumpet answers should sound during the uninterrupted Fiesta"): return
	print("[Campaign] OGG ended at ", snappedf(last, .01), " / ", snappedf(song.get_length(), .01),
			" s with ", level.ensemble.calls_played, " trumpet answers.")
	playback = null
