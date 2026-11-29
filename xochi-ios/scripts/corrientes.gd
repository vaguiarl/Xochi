extends "res://scripts/salta_main.gd"

func _configure_course() -> void:
	stage_index = 1
	stage_title = "Las corrientes"
	song = preload("res://assets/audio/music/music_world3.ogg")
	song_start = 36.0
	course_width = 4290
	finish_x = 4000
	next_scene = "res://faroles.tscn"
	hint_en = "Run with the boats. Save the second tap for the wide channel."
	hint_es = "Corre con las trajineras. Guarda el segundo salto para el canal ancho."

func _build_course() -> void:
	_quay("Launch", 0, 550, 395)
	_checkpoint_quay(1325, 540, 225, 1375)
	_checkpoint_quay(2480, 535, 235, 2540)
	_quay("Arrival", 3850, 520, course_width - 3850)

	# Two boats close together and separate again before the first mooring.
	# A patient player can ride either deck to a better takeoff.
	_boat("mango", "Amor", Vector2(665,550), Vector2(60,7), 194, 3, .25, false)
	_boat("limon", "El Sol", Vector2(1020,528), Vector2(62,8), 185, 2, PI, true)
	boats.mango.frequency = 1.30
	boats.limon.frequency = 1.40

	# Even at its nearest, the receiving deck is 541px beyond the mooring.
	# There is clear water under this jump and a full dock to run up on.
	_boat("bugambilia", "La Fiesta", Vector2(2235,535), Vector2(50,7), 188, 1, 1.1, false)
	boats.bugambilia.frequency = 1.42
	_boat("nopal", "Amor", Vector2(3070,512), Vector2(70,8), 176, 3, 2.1, false)
	_boat("jacaranda", "El Sol", Vector2(3470,530), Vector2(63,7), 174, 2, -1.3, true)
	boats.nopal.frequency = 1.52
	boats.jacaranda.frequency = 1.65

	_crow(753, 888, 436, 0.5)
	_moth(Vector2(2354,393), 2.6)
	_crow(3210, 3330, 431, 2.0, true)
	for dock in [Vector2(1425,540), Vector2(2570,535), Vector2(4070,520)]:
		_pennants(dock)
	_place_reunion(Vector2(4090,520))
