extends Node2D

const Player := preload("res://scripts/salta_player.gd")
const Boat := preload("res://scripts/salta_boat.gd")
const Quay := preload("res://scripts/platform.gd")
const Hud := preload("res://scripts/salta_hud.gd")
const Background := preload("res://scripts/scenery.gd")
const SONG := preload("res://assets/audio/music/music_upscroller.ogg")
const JUMP := preload("res://assets/audio/sfx/jump_small.ogg")
const AIR := preload("res://assets/audio/sfx/jump_super.ogg")
const FLOWER := preload("res://assets/audio/sfx/flower.ogg")
const SONG_START := 34.0
const WATER_LINE := 621.0
const RESPAWNS := [Vector2(160, 548), Vector2(1210, 548)]
const RETRY_SECONDS := 0.27
const FINISH_X := 2315.0
const COURSE_WIDTH := 2670.0

var player: Player
var music := AudioStreamPlayer.new()
var effect := AudioStreamPlayer.new()
var world := Node2D.new()
var scenery := Background.new()
var camera := Camera2D.new()
var hud := Hud.new()
var reunion := preload("res://scripts/salta_reunion.gd").new()
var boats := {}
var roof_flowers := {}
var checkpoint := 0
var misses := 0
var finished := false
var retrying := false
var menu_open := false
var locale := "en"
var _retry_left := 0.0
var _splash_at := Vector2.ZERO
var _splash_left := 0.0

func words(en: String, es: String) -> String:
	return es if locale == "es" else en

func _ready() -> void:
	var preferences := preload("res://scripts/progress.gd").new()
	preferences.read_save()
	locale = preferences.data.locale
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var back := CanvasLayer.new()
	back.layer = -10
	add_child(back)
	scenery.corner_foliage = false
	back.add_child(scenery)
	music.name = "SaltaSong"
	var recording := SONG.duplicate() as AudioStreamOggVorbis
	recording.loop = true
	music.stream = recording
	music.volume_db = -6 if preferences.data.music else -80
	add_child(music)
	effect.volume_db = -20
	add_child(effect)
	world.name = "World"
	add_child(world)
	_quay("Launch", 0, 550, 375)
	_quay("Mooring", 1145, 550, 215)
	_quay("Arrival", 2200, 510, COURSE_WIDTH - 2200)
	reunion.name = "FriendsAtTheQuay"
	reunion.position = Vector2(2420, 510)
	reunion.music = music
	world.add_child(reunion)
	_boat("fiesta", "La Fiesta", Vector2(580,558), Vector2(31,5), 222, 1, 0.0, false)
	_boat("sol", "El Sol", Vector2(850,520), Vector2(40,5), 278, 2, PI, true)
	_boat("amor", "Amor", Vector2(1615,530), Vector2(38,7), 188, 3, 1.2, false)
	_boat("luna", "La Fiesta", Vector2(1925,548), Vector2(48,6), 204, 1, 3.9, true)
	for mooring in [Vector2(1240,550), Vector2(2390,510)]:
		var pennants = preload("res://scripts/salta_papel.gd").new()
		pennants.position = mooring
		pennants.music = music
		world.add_child(pennants)
	player = Player.new()
	player.name = "Xochi"
	player.z_index = 3
	world.add_child(player)
	player.jumped.connect(_jump_sound)
	player.reset_at(RESPAWNS[0])
	camera.name = "Camera"
	camera.enabled = true
	add_child(camera)
	_move_camera(0.0, true)
	var front := CanvasLayer.new()
	front.layer = 5
	add_child(front)
	hud.name = "HUD"
	front.add_child(hud)
	hud.build(self)
	music.play(SONG_START)

func _quay(id: String, x: float, y: float, width: float) -> void:
	var quay := Quay.new()
	quay.name = id
	quay.configure(Rect2(x, y, width, 18), false)
	world.add_child(quay)

func _boat(id: String, title: String, center: Vector2, drift: Vector2, width: float, art: int, phase: float, flower: bool) -> void:
	var boat := Boat.new()
	boat.name = id.capitalize()
	boat.prepare(id, title, center, drift, width, art, phase, flower)
	world.add_child(boat)
	boats[id] = boat

func _jump_sound(hyper: bool) -> void:
	_play_effect(AIR if hyper or player._air_jump_flash > 0.2 else JUMP, -24)

func _play_effect(clip: AudioStream, volume: float) -> void:
	effect.volume_db = volume
	effect.stream = clip
	effect.play()

func _physics_process(delta: float) -> void:
	if menu_open or finished: return
	if _splash_left > 0:
		_splash_left = maxf(0, _splash_left - delta)
		queue_redraw()
	if retrying:
		_retry_left -= delta
		if _retry_left <= 0:
			retrying = false
			player.reset_at(RESPAWNS[checkpoint])
			player.show()
			player.shake_off_water()
			hud.refresh_direction()
			_move_camera(0.0, true)
		return
	if player.position.y >= WATER_LINE or player.position.x < -14:
		_miss()
		return
	if not player.is_on_floor():
		player.supporting_boat = null
		return
	for i in player.get_slide_collision_count():
		var floor_hit := player.get_slide_collision(i)
		if floor_hit.get_normal().y > -.8: continue
		var surface := floor_hit.get_collider()
		var pole_boat := surface as Boat
		if pole_boat != null and pole_boat.can_stroke:
			if player.supporting_boat != pole_boat and pole_boat.board():
				hud.announce(words("Jump as the pole sweeps back.", "Salta cuando la pértiga se incline hacia atrás."), 2.3)
			player.supporting_boat = pole_boat
		else:
			player.supporting_boat = null
		if surface is Boat:
			if surface.has_flower and not surface.flower_taken and surface.on_roof(player.position):
				surface.flower_taken = true
				roof_flowers[surface.boat_id] = true
				_play_effect(FLOWER, -17)
				hud.announce(words("Canopy flower", "Flor del techo") + "   %d / 2" % roof_flowers.size())
		elif surface.name == &"Mooring" and checkpoint == 0:
			checkpoint = 1
			hud.default_hint = ""
			hud.announce(words("Mooring reached", "Llegaste al embarcadero"))
		elif surface.name == &"Arrival" and player.position.x >= FINISH_X:
			_finish()

func _miss() -> void:
	misses += 1
	boats["fiesta"].reset_stroke()
	retrying = true
	_retry_left = RETRY_SECONDS
	_splash_left = 0.49
	_splash_at = Vector2(player.position.x, minf(player.position.y, WATER_LINE))
	player.active = false
	player.clear_input()
	player.hide()
	hud.announce("¡Otra vez!", 0.85)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(player): return
	if finished: player.dance_phase = reunion.dance_phase
	if not retrying: _move_camera(delta, false)

func _move_camera(delta: float, snap: bool) -> void:
	var screen := get_viewport_rect().size
	var half_width := minf(screen.x / 2, COURSE_WIDTH / 2)
	var target := clampf(player.position.x + screen.x * .15, half_width, COURSE_WIDTH - half_width)
	camera.position.x = target if snap else lerpf(camera.position.x, target, 1.0 - exp(-delta * 7))
	camera.position.y = 360.0
	scenery.scroll = maxf(0, camera.position.x - screen.x / 2)
	if snap: camera.reset_smoothing()

func _draw() -> void:
	if _splash_left <= 0: return
	var t := .49 - _splash_left
	for i in 12:
		var spread := (float(i % 6) + 1) * 30.0
		var impulse := Vector2(spread if i % 2 else -spread, -125.0 - (i * 37) % 210)
		var at := _splash_at + impulse * t + Vector2(0, 450.0 * t * t)
		draw_circle(at, 4 * _splash_left / .49, Color("c8fff3"))
	draw_arc(_splash_at, 6 + 60 * t, PI + .2, TAU - .2, 16, Color(.75,1,.93,_splash_left), 2.5)

func _finish() -> void:
	if finished: return
	finished = true
	player.active = false
	player.clear_input()
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	reunion.greet()
	hud.show_card(true)

func toggle_menu() -> void:
	if finished: return
	menu_open = not menu_open
	player.clear_input()
	player.active = not menu_open and not retrying
	for boat in boats.values(): boat.frozen = menu_open
	if menu_open: hud.show_card(false)
	else: hud.close_card()

func replay() -> void:
	menu_open = false
	retrying = false
	finished = false
	_retry_left = 0
	_splash_left = 0
	checkpoint = 0
	misses = 0
	roof_flowers.clear()
	reunion.reset_greeting()
	boats["fiesta"].reset_stroke()
	for boat in boats.values():
		boat.frozen = false
		boat.flower_taken = false
	player.reset_at(RESPAWNS[0])
	player.show()
	hud.clear_touches()
	hud.close_card()
	hud.show_instruction()
	_move_camera(0, true)
	queue_redraw()

func open_chapters() -> void:
	get_tree().change_scene_to_file("res://companion.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		toggle_menu()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		if not finished and not menu_open: toggle_menu()

func _exit_tree() -> void:
	music.stop()
	effect.stop()
