extends Node2D
## Sube, Xochi. The thumb owns both takeoffs. The guide only steers horizontally.
const Flight := preload("res://scripts/ascent_flight.gd")
const Flyer := preload("res://scripts/salta_flying_foe.gd")
const STOMP := preload("res://assets/audio/sfx/stomp.ogg")
const Ledge := preload("res://scripts/ascent_ledge.gd")
const SONG := preload("res://assets/audio/music/music_upscroller.ogg")
const TAKEOFF := preload("res://assets/audio/sfx/jump_small.ogg")
const KICK := preload("res://assets/audio/sfx/jump_super.ogg")
const BLOOM := preload("res://assets/audio/sfx/flower.ogg")
const BELL := preload("res://assets/audio/sfx/powerup.ogg")
const SPLASH := preload("res://assets/audio/sfx/hurt.ogg")
const START_Y := 532.0
const REFUGE := 9
# x, rise, span, lateral travel. The boats at 5, 9 and 14 have a flat rail.
const COURSE := [
	[372, 0, 360, 0], [619, 100, 260, 0], [887, 110, 240, 0],
	[552, 181, 252, 0], [308, 111, 214, 0], [561, 107, 242, 48],
	[936, 203, 216, 0], [684, 114, 196, 32], [391, 122, 198, 0],
	[748, 196, 308, 39],
	[993, 114, 184, 0], [632, 220, 196, 46], [370, 121, 186, 0],
	[626, 116, 172, 46], [996, 216, 228, 35], [723, 116, 170, 0],
	[336, 228, 186, 32], [597, 118, 164, 48], [933, 222, 390, 0],
]
const TOP := 18
const BLOOMS := [3, 11, 16]

# Takeoff ledge, sombrero or helmet, pace of the warning and pass.
const PASSES := [[3, false, 1.43], [6, true, 1.32], [10, false, 1.43],
		[12, true, 1.42], [14, false, 1.31], [16, true, 1.5]]

var flights: Array[Flight] = []
var last_hit: StringName = &""
var bounces := 0
var _saved_bounces := 0
var _previous_feet := Vector2.ZERO
var _spring_to := -1
var campaign := preload("res://scripts/salta_campaign.gd").new()
var player := preload("res://scripts/salta_player.gd").new()
var reunion := preload("res://scripts/salta_reunion.gd").new()
var water := preload("res://scripts/ascent_water.gd").new()
var hud := preload("res://scripts/ascent_hud.gd").new()
var camera := Camera2D.new()
var backdrop := Sprite2D.new()
var music := AudioStreamPlayer.new()
var effect := AudioStreamPlayer.new()
var ledges: Array[Ledge] = []
var blooms: Array[Vector2] = []
var locale := "en"
var auto_steer := true
var started := false
var menu_open := false
var finished := false
var checkpoint := 0
var misses := 0
var tier := 0
var highest := 0
var elapsed := 0.0
var split := 0.0
var collected := 0
var saved_blooms := 0
var _retry := 0.0
var _clock := 0.0
var _finger := -1
var _origin := Vector2.ZERO
var _axis := 0.0
var _opening_route := false
var _target_height := START_Y
var _turn := 0.0
var _petals := Vector2.ZERO
var _burst := -1.0

func words(en: String, es: String) -> String:
	return es if locale == "es" else en

func _ready() -> void:
	campaign.read_save()
	var prefs := preload("res://scripts/progress.gd").new()
	prefs.read_save()
	locale = prefs.data.locale
	var recording := SONG.duplicate() as AudioStreamOggVorbis
	recording.loop = true
	music.stream = recording
	music.volume_db = -6 if prefs.data.music else -80
	add_child(music)
	effect.volume_db = -19
	add_child(effect)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var back := CanvasLayer.new()
	back.layer = -10
	add_child(back)
	backdrop.texture = preload("res://assets/ascent-tower.webp")
	backdrop.centered = false
	backdrop.texture_filter = texture_filter
	back.add_child(backdrop)
	add_child(camera)
	_build_tower()
	reunion.music = music
	reunion.position = ledges[TOP].position + Vector2(90, 0)
	add_child(reunion)
	player.z_index = 5
	add_child(player)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	player.jumped.connect(_on_jump)
	water.z_index = 8
	water.position.x = 640.0
	add_child(water)
	var front := CanvasLayer.new()
	front.layer = 10
	add_child(front)
	front.add_child(hud)
	hud.build(self)
	_reset()
	music.play(34.0)

func _build_tower() -> void:
	var y := START_Y
	for i in COURSE.size():
		var step_: Array = COURSE[i]
		y -= step_[1]
		var lip := Ledge.new()
		lip.configure(Vector2(step_[0], y), step_[2], i, step_[3] != 0, i == TOP)
		lip.boat = i in [5, REFUGE, 14]
		ledges.append(lip)
		add_child(lip)
		if i in BLOOMS:
			blooms.append(Vector2(lerpf(COURSE[i-1][0], step_[0], .81), y - 76))

	for pass_ in PASSES:
		var index: int = pass_[0]
		var flight := Flight.new()
		flight.configure(index, ledges[index].position, ledges[index+1], pass_[1], pass_[2])
		flights.append(flight)
		add_child(flight)

func _reset() -> void:
	_clock = 0
	_burst = -1.0
	tier = checkpoint
	highest = checkpoint
	_spring_to = -1
	bounces = _saved_bounces
	for flight in flights: flight.reset(checkpoint)
	_retry = 0
	started = false
	finished = false
	menu_open = false
	elapsed = split
	collected = saved_blooms
	release()
	_move_boats()
	_target_height = ledges[tier].position.y
	water.position.y = _target_height + 136
	water.update_surface(0, 0)
	reunion.reset_greeting()
	player.reset_at(ledges[tier].position)
	_previous_feet = player.position
	player.invulnerable = 0
	player._coyote = player.COYOTE_TIME
	player.active = false
	player.visible = true
	player.set_physics_process(true)
	player.facing = signf(COURSE[tier + 1][0] - player.position.x)
	hud.close_card()
	_camera(1.0)
	queue_redraw()

func restart() -> void:
	checkpoint = 0
	split = 0
	saved_blooms = 0
	_saved_bounces = 0
	last_hit = &""
	misses = 0
	_reset()

func _move_boats() -> void:
	for i in COURSE.size():
		if COURSE[i][3] != 0:
			ledges[i].position.x = COURSE[i][0] + COURSE[i][3] * sin((1.6 + i * .059) * elapsed + i)

func _camera(delta: float) -> void:
	var view := get_viewport_rect().size
	var base := ledges[highest].position.y
	var lift := clampf(base - player.position.y, 0, 246) * .52
	_target_height = minf(_target_height, base - lift)
	# Keep the crest in frame, even on a quick string of double jumps.
	var center := maxf(_target_height - view.y * .162, water.position.y - view.y * .435)
	camera.position = Vector2(640, lerpf(camera.position.y, center, minf(1, 8.5 * delta)))
	var fraction := clampf((START_Y - _target_height) / (START_Y - ledges[TOP].position.y), 0, 1)
	var size := backdrop.texture.get_size()
	backdrop.scale = Vector2.ONE * maxf(view.x / size.x, view.y / size.y)
	backdrop.position.y = (view.y - size.y * backdrop.scale.y) * (1 - fraction)

func release() -> void:
	_finger = -1
	_axis = 0
	player.set_pad_direction(0)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.index == _finger and (not event.pressed or event.canceled):
		release()
	if event is InputEventScreenDrag and event.index == _finger:
		var displacement: float = event.position.x - _origin.x
		_axis = clampf(displacement / 64.0, -1, 1) if absf(displacement) > 11 else 0.0
	if event.is_action_pressed("ui_cancel"):
		toggle_menu()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if menu_open or finished or _retry > 0: return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if _finger == -1:
			_finger = event.index
			_origin = event.position
	elif not (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_UP, KEY_SPACE]):
		return
	started = true
	last_hit = &""
	player.active = true
	player.jump_normal()
	get_viewport().set_input_as_handled()

func _sound(stream: AudioStream) -> void:
	effect.stream = stream
	effect.play()

func _on_jump(_hyper: bool) -> void:
	_sound(TAKEOFF if player._air_jump_available else KICK)

func incoming(index: int) -> Flight:
	for flight in flights:
		if flight.ledge == index and flight.attacking(): return flight
	return null

func high_step() -> bool:
	return tier < TOP and COURSE[tier + 1][1] > 145

func _land() -> void:
	for i in player.get_slide_collision_count():
		var lip := player.get_slide_collision(i).get_collider() as Ledge
		if lip == null or absf(player.position.y - lip.position.y) > 3: continue
		_spring_to = -1
		tier = lip.tier
		highest = maxi(highest, tier)
		if tier == REFUGE and checkpoint == 0:
			checkpoint = tier
			split = elapsed
			saved_blooms = collected
			_saved_bounces = bounces
			_sound(BELL)
		if tier == TOP:
			finished = true
			release()
			player.active = false
			player.velocity = Vector2.ZERO
			player.facing = 1
			reunion.greet()
			_sound(BELL)
			hud.show_card(true)
		return

func _miss(kind: StringName) -> void:
	last_hit = kind
	if kind == &"water":
		water.splash(player.position)
	else:
		_petals = player.position + Vector2.UP * 32
		_burst = _clock
	_sound(SPLASH)
	_retry = .39
	misses += 1
	release()
	player.active = false
	player.hide()

func _encounters(delta: float) -> void:
	var previous := _previous_feet
	_previous_feet = player.position
	for flight in flights:
		flight.advance(delta, tier, elapsed, _spring_to)
		if player.is_on_floor(): continue
		match flight.contact(previous, player.position, player.velocity.y > 0):
			Flyer.Contact.STOMP:
				flight.stomp()
				player.bounce_from_foe()
				bounces += 1
				# A sombrero is a shortcut to the ledge beyond the sweep.
				if flight.skull: _spring_to = mini(TOP, tier + 2)
				_petals = player.position
				_burst = _clock
				_sound(STOMP)
				return
			Flyer.Contact.HIT:
				_miss(&"skull" if flight.skull else &"crow")
				return

func _physics_process(delta: float) -> void:
	if menu_open: return
	_clock += delta
	if finished:
		player.dance_phase = reunion.dance_phase
	elif _retry > 0:
		_retry -= delta
		if _retry <= 0:
			_reset()
			return
	elif started:
		if player.is_on_floor(): _land()
		if finished: return
		elapsed += delta
		_move_boats()
		_encounters(delta)
		if _retry > 0:
			queue_redraw()
			return
		# Guide into the next landing on takeoff. Relax on the current deck
		# between taps, without walking Xochi off the end or taking a jump for her.
		var airborne := not player.is_on_floor() or player.velocity.y < 0 or player._jump_buffer > 0
		var next := _spring_to if _spring_to > tier else tier + 1
		var target := ledges[next if airborne else tier].position
		var steer := _axis
		if auto_steer and is_zero_approx(steer):
			var error := target.x - player.position.x
			steer = clampf(error / 64.0, -1, 1) if absf(error) > 3 else 0.0
		player.set_pad_direction(steer)
		for i in blooms.size():
			if collected & (1 << i): continue
			if (player.position - Vector2(0, 37)).distance_to(blooms[i]) < 46:
				collected |= 1 << i
				_petals = blooms[i]
				_burst = _clock
				_sound(BLOOM)
		var gap := water.position.y - ledges[highest].position.y
		var rise := lerpf(82, 112, highest / float(TOP))
		water.position.y -= delta * (rise + maxf(0, gap - 157) * 1.9)
		if player.position.y >= water.position.y + 3:
			_miss(&"water")
	_camera(delta)
	water.update_surface(_clock, 1 - smoothstep(16, 130, water.position.y - player.position.y))
	_turn = fposmod(_clock * 4, TAU)
	queue_redraw()

func _draw() -> void:
	var age := _clock - _burst
	if age < .48:
		for n in 13:
			var offset := Vector2.RIGHT.rotated(n * TAU / 13) * (8 + age * (120 + n % 3 * 71))
			offset.y += age * (220 * age - 86)
			var color := Color("ffad3e") if n % 2 else Color("fff1a4")
			color.a = 1 - smoothstep(.12, .48, age)
			draw_circle(_petals + offset, 4 - age * 3, color)
	for i in blooms.size():
		if collected & (1 << i): continue
		var p := blooms[i] + Vector2(0, sin(_turn) * 3)
		draw_circle(p, 28, Color("ffba4738"))
		draw_circle(p, 22, Color("692835a2"))
		for n in 8:
			var offset := Vector2.RIGHT.rotated(n * TAU / 8 + _turn * .125) * 11
			draw_circle(p + offset, 7, Color("ffac36"))
			draw_circle(p + offset, 4, Color("ffe285"))
		draw_circle(p, 7, Color("bd4230"))
		draw_circle(p, 4, Color("ffdf6e"))
	if finished or _retry > 0 or ledges.is_empty(): return
	# Show the next difficult jump during the approach, before a player
	# chaining takeoffs has already committed to their next tap.
	if _spring_to > tier:
		_arrows(_spring_to, false, false)
		return
	var approaching := started and not player.is_on_floor() and tier + 2 <= TOP
	if approaching and (COURSE[tier + 2][1] > 145 or incoming(tier + 1)) and player.position.y < ledges[tier + 1].position.y + 38:
		_arrows(tier + 2, true, false)
	var crossing := incoming(tier)
	var double := high_step() or (crossing != null and not crossing.can_pass_below())
	var cue := double and started and player._air_jump_available and not player.is_on_floor() and absf(player.velocity.y) < 170
	_arrows(tier + 1, double, cue)

func _arrows(index: int, double: bool, cue: bool) -> void:
	var pos := ledges[index].position + Vector2(0, -34 + sin(_turn)*4)
	var count := 2 if double else 1
	var ink := Color("ffda82") if double else Color("a7fff1")
	for i in count:
		var v := pos + Vector2.UP * i * 15
		var line := PackedVector2Array([v + Vector2(-14, 6), v + Vector2(0, -4), v + Vector2(14, 6)])
		draw_polyline(line, Color("0b333d"), 11, true)
		draw_polyline(line, Color("fffef5") if cue else ink, 8 if cue else 6, true)

func toggle_menu() -> void:
	if finished or _retry > 0 or not is_node_ready(): return
	menu_open = not menu_open
	release()
	player.set_physics_process(not menu_open)
	if menu_open: hud.show_card(false)
	else: hud.close_card()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not menu_open: toggle_menu()

func open_stage(index: int) -> void:
	if index >= 0 and index <= campaign.highest_unlocked:
		_open_route(campaign.SCENES[index])

func open_delivery(index: int) -> void:
	_open_route(campaign.DELIVERY_SCENES[index])

func _open_route(path: String) -> void:
	if _opening_route: return
	if path == "res://ascent.tscn":
		restart()
		return
	_opening_route = true
	if get_tree().change_scene_to_file(path) != OK:
		_opening_route = false
		hud.show_route_failure()
