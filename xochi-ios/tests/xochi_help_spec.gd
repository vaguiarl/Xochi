extends "res://tests/salta_route_spec.gd"
## Check the bundled notices and the native touch path without opening a browser.

func press_and_wait(id: String) -> void:
	tap(id, 0)
	for i in 4: await step()

func swipe_text(reader: RichTextLabel) -> void:
	var press := InputEventScreenTouch.new()
	press.position = reader.get_global_rect().get_center()
	press.pressed = true
	root.push_input(press, true)
	var drag := InputEventScreenDrag.new()
	drag.relative = Vector2(0, -120)
	drag.position = press.position + drag.relative
	root.push_input(drag, true)
	press.position = drag.position
	press.pressed = false
	root.push_input(press, true)
	await step()

func fits(ids: Array) -> bool:
	var area := root.get_visible_rect()
	for id in ids:
		var button := level.hud.overlay.find_child(id, true, false) as Button
		if not check(button and button.is_visible_in_tree() and area.encloses(button.get_global_rect()),
				"Keep the whole %s button on screen" % id): return false
	return true

func run() -> void:
	for size in [Vector2i(1560, 720), Vector2i(1280, 960)]:
		root.size = size
		change_scene_to_file("res://flower_run.tscn")
		await scene_changed
		level = current_scene
		player = level.player
		for i in 12: await step()
		var song: AudioStreamPlayback = level.music.get_stream_playback()
		var feet := player.position
		for language in ["en", "es"]:
			level.locale = language
			await press_and_wait("Menu")
			if not fits(["Resume", "Chapters", "ControlMode", "Help"]): return
			await press_and_wait("Help")
			if not fits(["Policy", "Support", "Licenses", "HelpBack"]): return
			var reader := level.hud.overlay.find_child("HelpText", true, false) as RichTextLabel
			if not check(reader and level.words("Your game", "Tu partida") in reader.get_parsed_text(),
					"Show the in-app privacy explanation in the selected language"): return
			await press_and_wait("Licenses")
			if not fits(["Engine", "Fonts", "Libraries", "HelpBack"]): return
			if not check("Godot Engine" in reader.get_parsed_text(), "Bundle the Godot license"): return
			await press_and_wait("Fonts")
			var text := reader.get_parsed_text()
			if not check("Cormorant Project Authors" in text and "Nunito Project Authors" in text,
					"Include both font licenses in the exported game"): return
			await swipe_text(reader)
			if not check(reader.get_v_scroll_bar().value > 0 and level.menu_open and player.position == feet,
					"Scroll licenses with a native touch while Xochi stays paused"): return
			await press_and_wait("Libraries")
			if not check("FreeType" in reader.get_parsed_text() and reader.get_v_scroll_bar().value == 0,
					"Show the engine library notices from the top"): return
			await press_and_wait("HelpBack")
			if not fits(["Policy", "Support"]): return
			await press_and_wait("HelpBack")
			if not fits(["Resume", "Help"]): return
			await press_and_wait("Resume")
			if not check(not level.menu_open and player.active and level.delivery_elapsed == 0
					and level.music.get_stream_playback() == song, "Return to the original song and waiting race"): return
			print("[Help] ", size, " ", language, " native scroll and return")
	level.queue_free()
	for i in 14:
		OS.delay_msec(16)
		await step()
	print("[Help] PASS privacy, support, licenses and native scrolling")
	quit()
