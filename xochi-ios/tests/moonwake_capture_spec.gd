extends SceneTree
var game: Node2D
func _init() -> void: run.call_deferred()
func shot(id: String) -> void:
	if paused: game._resume()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/captures/moonwake-"+id+".png")
func run() -> void:
	game = load("res://scripts/lantern_main.gd").new()
	game.save.save_path = "user://moonwake-capture-%s.json" % OS.get_process_id()
	root.add_child(game)
	await create_timer(.2).timeout
	await shot("title")
	game._start_journey()
	await create_timer(.3).timeout
	await shot("opening")
	game.submit_intent("light_amarillo")
	await create_timer(.2).timeout
	await shot("first-light")
	game.player.reset_at(Vector2(1170,425))
	await create_timer(1.5).timeout
	await shot("upper-garden")
	game.queue_free()
	await process_frame
	quit()
