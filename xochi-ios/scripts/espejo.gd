extends "res://scripts/salta_main.gd"

const MirrorDuel := preload("res://scripts/espejo_duel.gd")
var duel: MirrorDuel


func _configure_course() -> void:
	stage_title = "El Espejo"
	stage_index = 3
	course_width = 2250.0
	finish_x = 2040.0
	song_start = 39.0
	next_scene = "res://fiesta.tscn"
	hint_en = "Dark Xochi guards the water. Land on her golden flower."
	hint_es = "Xochi Oscura guarda el canal. Cae sobre su flor dorada."


func _build_course() -> void:
	_quay("Launch", 0, 550, 315)
	_boat("lirio", "Lirio", Vector2(484,550), Vector2(17,4), 174, 2, 0.3, false)
	_checkpoint_quay(700, 548, 265, 858)
	_boat("luna", "Luna", Vector2(1247,550), Vector2(15,4), 183, 3, 1.4, false)
	_checkpoint_quay(1540, 544, 349, 1660)
	_quay("Arrival", 1952, 524, 298)
	# One high pass before the first shelter; the three flower duels each
	# have the water between their moorings to themselves.
	_calabrija(Vector2(644, 291), 0, 0, -1.0)
	_pennants(Vector2(810,548))
	_pennants(Vector2(2050,524))
	_place_reunion(Vector2(2154,524))
	duel = MirrorDuel.new()
	duel.name = "DarkXochi"
	duel.z_index = 2
	world.add_child(duel)
	duel.cue.connect(_on_duel_cue)
	duel.released.connect(_on_flower_released)
	duel.echo_launched.connect(_on_echo_launched)


func _course_tick(delta: float) -> void:
	var hit := duel.advance(delta, player, checkpoint, _over_open_water(player.position.x))
	if hit:
		_miss(&"shadow")


func _can_finish() -> bool:
	return duel.knots == 3


func _after_retry() -> void:
	if is_instance_valid(duel):
		duel.resume_from_shelter()


func _on_course_replay() -> void:
	duel.reset_duel()


func _on_duel_cue(id: StringName) -> void:
	match id:
		&"sweep":
			hud.announce(words("She'll sweep the water. Watch the dotted line.", "Va a barrer el canal. Mira la línea punteada."), 1.7)
		&"plunge":
			hud.announce(words("A shadow overhead. She dives where the ripples meet.", "Sombra arriba. Cae donde se juntan las ondas."), 1.7)
		&"pair":
			hud.announce(words("Two echoes. Wait for the sweep and the dive.", "Dos ecos. Espera el barrido y la caída."), 2.0)
		&"flower":
			hud.announce(words("Golden flower! Land on it.", "¡Flor dorada! Cae sobre ella."), 1.8)
		&"high":
			hud.announce(words("Golden flower! Jump again in the air.", "¡Flor dorada! Salta otra vez en el aire."), 2.0)
		&"echo":
			hud.announce(words("Double jump to the flower. Follow its trail.", "Salta dos veces hasta la flor. Sigue sus pétalos."), 2.2)
		&"locked":
			hud.announce(words("Her flower is back over the canal.", "Su flor está atrás, sobre el canal."), 2.2)


func _on_echo_launched() -> void:
	player.bounce_from_foe()
	_play_effect(AIR, -22)
	hud.announce(words("Catch her flower again before you land!", "¡Alcanza otra vez la flor antes de tocar tierra!"), 1.8)


func _on_flower_released(count: int) -> void:
	player.bounce_from_foe()
	_play_effect(FLOWER, -15)
	match count:
		1: hud.announce(words("One knot lifted. Follow her past Luna.", "Un nudo menos. Síguela más allá de Luna."), 2.2)
		2: hud.announce(words("Two! Land on the far stone quay.", "¡Dos! Llega al muelle de piedra."), 2.2)
		3:
			ensemble.salute(player.global_position)
			hud.announce(words("She can breathe. Together, to the fiesta!", "Ya puede respirar. ¡Juntas a la fiesta!"), 3.0)
