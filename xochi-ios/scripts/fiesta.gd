extends "res://scripts/salta_main.gd"
## At the last quay the recording gets its own curtain call.
var dancing := false
var reflection := Sprite2D.new()

func _configure_course() -> void:
	stage_index = 4
	stage_title = "Fiesta de Xochi"
	next_scene = ""
	song_start = 0
	loop_song = false
	course_width = 2370
	finish_x = 1885
	hint_en = "Bounce off Calabrija’s marigolds on the way to Rabbitbrije’s dance."
	hint_es = "Rebota en las flores de Calabrija camino al baile de Rabbitbrije."

func _ready() -> void:
	super()
	music.finished.connect(_song_ended)

func _build_course() -> void:
	_quay("Launch", 0, 550, 365)
	_boat("azucena", "La Fiesta", Vector2(555,545), Vector2(16,4), 245, 1, 0.3, true)
	_boat("cielo", "El Sol", Vector2(860,525), Vector2(22,5), 250, 2, 2.1, false)
	_checkpoint_quay(1100,535,260,1180)
	_boat("sonrisa", "Amor", Vector2(1530,540), Vector2(20,5), 250, 3, 0.5, true)
	_quay("Arrival", 1780, 505, course_width - 1780)
	_place_reunion(Vector2(1990,505))
	# The familiar skull wears marigolds and offers one last harmless bounce.
	_calabrija(Vector2(1708, 351), 0).encore = true
	_pennants(Vector2(1220,535))
	_pennants(Vector2(1960,505))
	# After the mirror opens, Xochi's silver reflection joins the family.
	reflection.name = "FreedReflection"
	reflection.texture = Player.STRIDE_ATLAS
	reflection.hframes = 4
	reflection.vframes = 3
	reflection.frame = Player.IDLE
	reflection.centered = false
	reflection.offset = Vector2(-134,-209)
	reflection.position = Vector2(2074,505)
	reflection.scale = Vector2(-.34,.34)
	var silver := ShaderMaterial.new()
	silver.shader = preload("res://scripts/espejo_silver.gdshader")
	reflection.material = silver
	reflection.z_index = 2
	world.add_child(reflection)

func _finish() -> void:
	if dancing or finished: return
	dancing = true
	player.clear_input()
	player.active = false
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	reunion.greet()
	ensemble.salute(reunion.global_position)
	hud.show_fiesta_dance()

func _physics_process(delta: float) -> void:
	if not dancing: super(delta)

func _process(delta: float) -> void:
	super(delta)
	if dancing or finished:
		player.dance_phase = reunion.dance_phase
		var phrase := fposmod(reunion.dance_phase + 1.0, 2.0)
		reflection.frame = Player.REACH if phrase < 1.0 else Player.IDLE
		reflection.position.y = 505.0 - 8.0 * sin(PI * fposmod(phrase, 1.0))
		reflection.rotation = .055 * sin(PI * phrase)

func toggle_menu() -> void:
	if not dancing: super()

func _song_ended() -> void:
	if dancing:
		finish_fiesta()
	elif not finished:
		music.play(0)

func finish_fiesta() -> void:
	if not dancing: return
	dancing = false
	var button := hud.get_node("FinishFiesta")
	hud.remove_child(button)
	button.queue_free()
	super._finish()

func _on_course_replay() -> void:
	dancing = false
	reflection.frame = Player.IDLE
	reflection.position.y = 505
	reflection.rotation = 0
	music.play(song_start)
