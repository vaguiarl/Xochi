extends SceneTree
## Real touch navigation from Salta through both existing chapter titles and back.

func _initialize() -> void:
	run.call_deferred()

func settle() -> void:
	for i in 5:
		await process_frame

func tap(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree():
		push_error("[SaltaChapters] Missing visible control on " + current_scene.scene_file_path)
		quit(1)
		return false
	var center := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = center
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame
	await settle()
	return true

func at_scene(path: String) -> bool:
	var deadline := Time.get_ticks_msec() + 15000
	while current_scene == null or current_scene.scene_file_path != path:
		if Time.get_ticks_msec() >= deadline:
			push_error("[SaltaChapters] Timed out waiting for " + path)
			quit(1)
			return false
		await process_frame
	return true

func run() -> void:
	root.size = Vector2i(1560, 720)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await settle()
	if not await at_scene("res://flower_run.tscn"): return
	if not await tap(current_scene.find_child("Menu", true, false)): return
	if not await tap(current_scene.find_child("Chapters", true, false)): return
	if not await at_scene("res://companion.tscn"): return
	if not await tap(current_scene.find_child("ChapterTwo", true, false)): return
	if not await at_scene("res://moonwake.tscn"): return
	var back: Button
	for button in current_scene.find_children("*", "Button", true, false):
		if button.text in ["Back to the rescue", "Volver al rescate"]:
			back = button
			break
	if not await tap(back): return
	if not await at_scene("res://companion.tscn"): return
	if not await tap(current_scene.find_child("PlaySalta", true, false)): return
	if not await at_scene("res://salta.tscn"): return
	print("[SaltaChapters] PASS: Flower run → Rescue → Moonwake → Rescue → Salta.")
	current_scene.music.stop()
	current_scene.queue_free()
	for i in 15:
		OS.delay_msec(16)
		await process_frame
	quit()
