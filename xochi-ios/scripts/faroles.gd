extends "res://scripts/salta_main.gd"

const LAMPS := [Vector2(300,550), Vector2(1005,480), Vector2(1620,275),
		Vector2(2495,435), Vector2(3100,300), Vector2(3720,445)]
const TERRACES := [Rect2(950,480,235,0), Rect2(1555,275,215,0), Rect2(2455,435,195,0),
		Rect2(3020,300,180,0), Rect2(3570,445,450,0)]
const STONE := preload("res://assets/garden-quay.png")

func _configure_course() -> void:
	stage_index = 2
	stage_title = "Los faroles altos"
	song = preload("res://assets/audio/music/music_night.ogg")
	song_start = 14.0
	course_width = 4020
	finish_x = 3685
	next_scene = "res://espejo.tscn"
	hint_en = "Follow the lanterns. Jump again near the top of your arc."
	hint_es = "Sigue los faroles. Salta otra vez cerca del punto más alto."

func _build_course() -> void:
	_quay("Launch", 0, 550, 375)
	_checkpoint_quay(950, 480, 235, 1010)
	# This mirador rises 205px above the last landing. The player can see its
	# amber lantern on approach and can start the climb again at the lower quay.
	_checkpoint_quay(1555, 275, 215, 1600)
	_checkpoint_quay(2455, 435, 195, 2510)
	_quay("Azotea", 3020, 300, 180)
	_quay("Arrival", 3570, 445, course_width - 3570)
	for quay in quays: quay.modulate = Color("b7c6db")

	_boat("jazmin", "El Sol", Vector2(632,525), Vector2(38,6), 198, 2, .4, true)
	_boat("estrella", "La Fiesta", Vector2(2080,545), Vector2(52,8), 206, 1, 2.1, false)
	_boat("nardo", "Amor", Vector2(2870,545), Vector2(32,6), 174, 3, 1.2, true)
	for boat in boats.values(): boat.modulate = Color("c9d5e9")

	_kite(1810, 1950, 411, 2.4)
	_kite(2710, 2800, 425, .35)
	_moth(Vector2(2280,369), 2.1)
	_crow(3300, 3470, 371, 0.65)
	_place_reunion(Vector2(3805,445))

func _draw() -> void:
	# Build the high gardens down to the canal so their upper ledges read as
	# terraces from the water. Their physical tops are provided by the quays.
	for terrace: Rect2 in TERRACES:
		var height := 640.0 - terrace.position.y - 45.0
		var span := terrace.size.x
		draw_texture_rect_region(STONE, Rect2(terrace.position + Vector2(0,45), Vector2(span,height)),
			Rect2(0,100,STONE.get_width() * span / 650.0,STONE.get_height()-108), Color("98adc6"))
	for base: Vector2 in LAMPS:
		_draw_lantern(base)
	super()

func _draw_lantern(base: Vector2) -> void:
	var flame := base + Vector2(18, -92)
	draw_line(base, base + Vector2(0,-115), Color("333647"), 6, true)
	draw_polyline(PackedVector2Array([base+Vector2(-5,-108),base+Vector2(3,-117),
			base+Vector2(17,-117),flame-Vector2(0,12)]), Color("b49770"), 3.5, true)
	for i in range(4,0,-1):
		draw_circle(flame, 8 + i * 7, Color(1,.76,.31, .018 * (5-i)))
	draw_colored_polygon(PackedVector2Array([flame+Vector2(-10,-9),flame+Vector2(10,-9),
			flame+Vector2(7,9),flame+Vector2(-7,9)]), Color("f6c16f"))
	draw_rect(Rect2(flame - Vector2(10,11), Vector2(20,3)), Color("604e4d"))
	draw_line(flame+Vector2(-7,9),flame+Vector2(7,9),Color("665655"),3)
	draw_line(flame-Vector2(0,8),flame+Vector2(0,8),Color("fff6bf"),3)
