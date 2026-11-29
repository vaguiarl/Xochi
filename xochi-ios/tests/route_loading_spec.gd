extends SceneTree
## Run standalone to keep resource-cache assertions independent of other tests.

const TARGET := "res://trenza_canal.tscn"
const TRACK := "res://assets/audio/music/fiesta_de_xochi.ogg"
const REAR := "res://assets/trenza-pov.webp"
const SIDE := "res://assets/canal-fiesta.webp"
const MARKET := "res://market_canal.tscn"
var ready_at_exit := false

func _initialize() -> void:
	run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func check_craft_materials(level: Node) -> WeakRef:
	var by_style := {}
	var surfaces := 0
	var mesh_count := 0
	var models: Dictionary = level.rear_layer.get_child(0)._surfaces
	for model in models.values():
		var pieces: Array = model.get_children()
		if model.canopy: pieces.append_array(model.canopy.get_children())
		for piece in pieces:
			if not piece is MeshInstance3D: continue
			mesh_count += 1
			for i in piece.mesh.get_surface_count():
				if not require(piece.mesh.surface_get_array_index_len(i) > 0, "Canal craft should use indexed triangles"): return null
				var material := piece.get_active_material(i) as StandardMaterial3D
				if not require(material != null, "Each craft surface should retain its artwork"): return null
				var style := "wake" if material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA else "paint"
				if material.albedo_texture: style = material.albedo_texture.resource_path
				if not require(by_style.get(style, material) == material, "Duplicate material on canal craft: " + style): return null
				by_style[style] = material
				surfaces += 1
	if not require(mesh_count < surfaces, "Rigid craft parts should share a mesh across their materials"): return null
	for boat in level.boats.values():
		if not require(by_style.has(boat.texture.resource_path), "Lost boat motif: " + boat.display_name): return null
	if not require(by_style.has("wake") and by_style.has("res://assets/garden-quay.png"), "Missing wake or quay material"): return null
	print("[RouteLoading] ", models.size(), " craft, ", mesh_count, " meshes, ", surfaces, " surfaces, ", by_style.size(), " distinct materials")
	return weakref(by_style["wake"])

func run() -> void:
	change_scene_to_file("res://flower_run.tscn")
	await scene_changed
	var first := current_scene
	if not require(ResourceLoader.has_cached("res://assets/canal-boat-motifs.webp"),
			"The canal-only course should load its two painted hull details"): return
	for variant in range(1, 4):
		if not require(not ResourceLoader.has_cached("res://assets/companion/trajinera_%d.png" % variant),
				"A canal-only opening should leave the full side paintings on disk"): return
	if not require(not ResourceLoader.has_cached("res://scripts/salta_moth_art.gd"),
			"Rear-view moths should use the canal flock without building a side-view wing rig"): return
	var original_playback: AudioStreamPlayback = first.music.get_stream_playback()
	first.replay()
	first.toggle_menu()
	first.open_delivery(-1)
	first.open_stage(first.campaign.highest_unlocked + 1)
	if not require(first.music.get_stream_playback() == original_playback and not first._opening_route
			and not ResourceLoader.has_cached(TRACK) and not ResourceLoader.has_cached(REAR),
			"Replay and disabled destinations should leave the recording and route cache alone"): return

	first.tree_exiting.connect(func():
		ready_at_exit = ResourceLoader.has_cached(TRACK) and ResourceLoader.has_cached(REAR) and ResourceLoader.has_cached(SIDE))
	var began := Time.get_ticks_usec()
	first.open_delivery(3)
	var callback_us := Time.get_ticks_usec() - began
	first.open_delivery(1)
	if not require(current_scene == first and first.music.playing and first.music.get_stream_playback() == original_playback
			and ResourceLoader.load_threaded_get_status(MARKET) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
			"The selected route should leave the current music playing and coalesce a second tap"): return
	await scene_changed
	if not require(ready_at_exit and current_scene.scene_file_path == TARGET and current_scene.music.playing
			and current_scene.song.resource_path == TRACK and current_scene.scenery.texture.resource_path == SIDE
			and current_scene.rear_layer.get_child(0).backdrop.texture.resource_path == REAR,
			"Both paintings and the selected recording should arrive with the same PackedScene"): return
	print("[RouteLoading] callback ", callback_us, " µs, selected scene playable after ", (Time.get_ticks_usec()-began)*.001, " ms")

	var former_wake := check_craft_materials(current_scene)
	if not former_wake: return

	# Simulate a separate lifecycle action replacing the initiating scene mid-read.
	current_scene.toggle_menu()
	current_scene.open_delivery(1)
	change_scene_to_file("res://salta.tscn")
	await scene_changed
	var deadline := Time.get_ticks_msec() + 10000
	while ResourceLoader.load_threaded_get_status(MARKET) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE and Time.get_ticks_msec() < deadline:
		await process_frame
	await process_frame
	if not require(current_scene.scene_file_path == "res://salta.tscn"
			and ResourceLoader.load_threaded_get_status(MARKET) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			and not ResourceLoader.has_cached("res://assets/mercado-pov.webp")
			and not ResourceLoader.has_cached(REAR) and former_wake.get_ref() == null,
			"A replaced request must drain without navigation or retained route paintings and craft materials"): return
	original_playback = null
	current_scene.queue_free()
	# Under --fixed-fps game time advances faster than the audio mixer.
	for i in 15:
		OS.delay_msec(16)
		await process_frame
	print("[RouteLoading] PASS: locks, retry, duplicate selection, actual dependencies, and abandoned read.")
	quit()
