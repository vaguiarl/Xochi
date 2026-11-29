extends SceneTree
## From the project: out=$(mktemp -d) && godot --script res://tests/gamer_play.gd -- "$out"
## Wait for opening.png. Write a batch to "$out/next" and mv it to "$out/input.json".
## Example: [[0,"audio_on"],[1,"down",0.5,0.7],[6,"drag",0.6,0.7],[9,"up",0.6,0.7],
## [24,"pic","after"],[60,"audio_off","listen"]]. Coordinates are fractions from top left.
## Ticks (60/s) restart at zero per batch. Play pauses between batches. Finish with [[0,"quit"]].

var output_dir := ""
var profile_path := ""
var original_custom: bool
var original_name: String
var finger := Vector2.ZERO
var recording: AudioEffectRecord
var pictures: Dictionary[String, Image] = {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		push_error("Run with a rendered window and an absolute, empty output directory.")
		quit(1)
		return
	output_dir = args[0]
	var directory := DirAccess.open(output_dir)
	if directory == null or not directory.get_files().is_empty() or not directory.get_directories().is_empty():
		push_error("Choose a new empty output directory.")
		quit(1)
		return
	original_custom = ProjectSettings.get_setting("application/config/use_custom_user_dir", false)
	original_name = ProjectSettings.get_setting("application/config/custom_user_dir_name", "")
	var name_ := "Xochi-QA-gamer-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", name_)
	var path := ProjectSettings.globalize_path("user://").trim_suffix("/")
	if path.get_file() != name_ or DirAccess.make_dir_absolute(path) != OK:
		restore_user_dir()
		push_error("Could not create a fresh gamer profile.")
		quit(1)
		return
	profile_path = path
	play.call_deferred()

func restore_user_dir() -> void:
	ProjectSettings.set_setting("application/config/use_custom_user_dir", original_custom)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", original_name)

func _finalize() -> void:
	if profile_path.is_empty():
		return
	restore_user_dir()
	for file in DirAccess.get_files_at(profile_path):
		DirAccess.remove_absolute(profile_path.path_join(file))
	if DirAccess.remove_absolute(profile_path) != OK:
		push_warning("Could not remove the temporary profile: " + profile_path)

func play() -> void:
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(1)
		return
	await create_timer(1.5).timeout
	await photograph("opening")
	paused = true
	write_pictures()
	var inbox := output_dir.path_join("input.json")
	while true:
		await create_timer(0.05).timeout
		if not FileAccess.file_exists(inbox):
			continue
		var actions = JSON.parse_string(FileAccess.get_file_as_string(inbox))
		if DirAccess.remove_absolute(inbox) != OK:
			push_error("Could not consume input.json.")
			quit(1)
			return
		if not valid_batch(actions):
			push_warning("Invalid input.json. Use a chronological array of gestures or capture commands.")
			continue
		var tick := 0
		paused = false
		for action: Array in actions:
			while tick < action[0]:
				await physics_frame
				tick += 1
			match action[1]:
				"down", "drag", "up":
					touch(action)
				"pic":
					photograph(action[2])
				"audio_on":
					if recording == null:
						recording = AudioEffectRecord.new()
						AudioServer.add_bus_effect(0, recording)
					recording.set_recording_active(true)
				"audio_off":
					if recording != null and recording.is_recording_active():
						recording.set_recording_active(false)
						var clip := recording.get_recording()
						if clip == null or clip.save_to_wav(output_dir.path_join(action[2] + ".wav")) != OK:
							push_warning("Could not save recorded audio.")
				"quit":
					break
		await RenderingServer.frame_post_draw
		paused = true
		write_pictures()
		if actions.back()[1] == "quit":
			if recording != null:
				recording.set_recording_active(false)
				for slot in AudioServer.get_bus_effect_count(0):
					if AudioServer.get_bus_effect(0, slot) == recording:
						AudioServer.remove_bus_effect(0, slot)
						break
				recording = null
			unload_current_scene()
			# Allow the mixer to finish playing its buffered audio before exiting.
			await create_timer(0.3).timeout
			quit()
			return

func valid_batch(actions: Variant) -> bool:
	if not actions is Array or actions.is_empty():
		return false
	var last_tick := 0
	for action in actions:
		if not action is Array or action.size() < 2 or not action[0] is float:
			return false
		if action[0] < last_tick or action[0] != floorf(action[0]):
			return false
		last_tick = int(action[0])
		match action[1]:
			"down", "drag", "up":
				if action.size() != 4:
					return false
				for coordinate in action.slice(2):
					if not coordinate is float or coordinate < 0.0 or coordinate > 1.0:
						return false
			"pic", "audio_off":
				if action.size() != 3 or not action[2] is String or not action[2].is_valid_filename():
					return false
			"audio_on", "quit":
				if action.size() != 2 or (action[1] == "quit" and action != actions.back()):
					return false
			_:
				return false
	return true

func touch(action: Array) -> void:
	var target := root.get_visible_rect().size * Vector2(action[2], action[3])
	if action[1] == "drag":
		var drag := InputEventScreenDrag.new()
		drag.position = target
		drag.relative = target - finger
		drag.screen_relative = drag.relative
		root.push_input(drag, true)
	else:
		var press := InputEventScreenTouch.new()
		press.position = target
		press.pressed = action[1] == "down"
		root.push_input(press, true)
	finger = target

func photograph(label: String) -> void:
	await RenderingServer.frame_post_draw
	pictures[label] = root.get_texture().get_image()

func write_pictures() -> void:
	# Encode between batches so PNG compression cannot delay the next gesture.
	for label in pictures:
		var path := output_dir.path_join(label + ".png")
		if pictures[label].save_png(path + ".part") != OK or DirAccess.rename_absolute(path + ".part", path) != OK:
			push_warning("Could not save " + path)
	pictures.clear()
