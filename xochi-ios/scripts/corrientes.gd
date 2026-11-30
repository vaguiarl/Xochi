extends "res://scripts/salta_main.gd"

const BUOY_X := 3270.0

func _configure_course() -> void:
	stage_index = 1
	stage_title = "Las corrientes"
	song_start = 36.0
	course_width = 4750
	finish_x = 4420
	next_scene = "res://faroles.tscn"
	hint_en = "Run with the boats. Save the second jump for the wide channel."
	hint_es = "Corre con las trajineras. Guarda el segundo salto para el canal ancho."

func _build_course() -> void:
	_quay("Launch", 0, 550, 395)
	_checkpoint_quay(1325, 540, 225, 1375)
	_checkpoint_quay(2480, 535, 235, 2540)
	_quay("Arrival", 4290, 520, course_width - 4290)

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
	# Amor ferries the runner out past the marigold buoy. During a double
	# jump from that pass El Sol comes left to receive her. Half a cycle
	# earlier the same boats separate and the same jump falls short.
	_boat("nopal", "Amor", Vector2(3080,520), Vector2(150,7), 164, 3, 0, false)
	_boat("jacaranda", "El Sol", Vector2(3900,510), Vector2(145,6), 168, 2, .98, true)
	boats.nopal.frequency = 1.06
	boats.jacaranda.frequency = 1.06

	_crow(753, 888, 436, 0.5)
	# Her low sweep under the receiving bow invites a late second jump.
	_calabrija(Vector2(2018, 432), 0, 1.1, -1.0)
	_moth(Vector2(2354,393), 2.6)
	# A short, low first jump can borrow Papalote’s spar to board Amor.
	_kite(2810, 2870, 468, 0.55)
	_crow(4120, 4250, 431, 2.0, true)
	for dock in [Vector2(1425,540), Vector2(2570,535), Vector2(4510,520)]:
		_pennants(dock)
	_place_reunion(Vector2(4520,520))

func _physics_process(delta: float) -> void:
	var before := checkpoint
	super(delta)
	if before != checkpoint and checkpoint == 2:
		hud.announce(words("Ride Amor. Jump as her bow passes the flower buoy.",
				"Sube a Amor. Salta cuando su proa pase la boya de flores."), 4.5)
	if not menu_open: queue_redraw()

func _draw() -> void:
	if boats.has("nopal"):
		var time: float = boats.nopal.clock
		var buoy := Vector2(BUOY_X, 563 + sin(time * 2.1) * 3)
		draw_set_transform(buoy, sin(time * 1.6) * .035)
		draw_line(Vector2(0,2), Vector2(0,-50), Color("644830"), 5, true)
		draw_line(Vector2(-1,1), Vector2(-1,-51), Color("e6bd7d"), 2, true)
		var lift := sin(time * 3) * 3
		draw_colored_polygon(PackedVector2Array([Vector2(0,-49), Vector2(29,-48 + lift),
				Vector2(20,-40 + lift), Vector2(30,-35 + lift), Vector2(0,-33)]), Color("c4485b"))
		draw_line(Vector2(1,-46), Vector2(24,-45 + lift), Color("ffe486"), 2, true)
		draw_set_transform(buoy, 0, Vector2(1,.37))
		draw_circle(Vector2.ZERO, 20, Color("174d51"))
		draw_arc(Vector2(0,3), 23, .04, PI-.04, 18, Color("b0e6d1"), 3, true)
		draw_set_transform(buoy)
		for i in 6:
			var flower := Vector2(-14 + i*5.7, -3 + sin(i*2.0)*2)
			draw_circle(flower, 4, Color("f49b32"))
			draw_circle(flower, 1.8, Color("ffdb79"))
		draw_set_transform(Vector2.ZERO)
	super()
