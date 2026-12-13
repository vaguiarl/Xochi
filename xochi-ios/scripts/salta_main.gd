extends Node2D

const Player := preload("res://scripts/salta_player.gd")
const Boat := preload("res://scripts/salta_boat.gd")
const Quay := preload("res://scripts/platform.gd")
const Hud := preload("res://scripts/salta_hud.gd")
const Background := preload("res://scripts/scenery.gd")
const FlyingFoe := preload("res://scripts/salta_flying_foe.gd")
const Crow := preload("res://scripts/salta_crow.gd")
const Calabrija := preload("res://scripts/salta_calabrija.gd")
const Moth := preload("res://scripts/salta_moth.gd")
const Kite := preload("res://scripts/salta_kite.gd")
const JUMP := preload("res://assets/audio/sfx/jump_small.ogg")
const AIR := preload("res://assets/audio/sfx/jump_super.ogg")
const FLOWER := preload("res://assets/audio/sfx/flower.ogg")
# Bundle the chosen paintings and recording with the route's threaded scene load.
@export var song: AudioStreamOggVorbis
@export var side_painting: Texture2D
@export var canal_painting: Texture2D
var _opening_route := false
var song_start := 34.0
var loop_song := true
var stage_index := 0
var flower_delivery := false
var mixed_delivery := false
var manual_view := false
var side_stage: Node2D
@export var near_deck_hops := false
var auto_run := false
var auto_run_started: bool:
	get: return is_instance_valid(player) and player.auto_run_started
var uses_side_view: bool:
	get: return not flower_delivery or mixed_delivery
var _view_dissolve: Tween
var canal_lanes: Dictionary = {}
var stage_title := "Salta"
var hint_en := "Hold › to run. Tap Salta again in the air."
var hint_es := "Mantén › para correr. Toca Salta otra vez en el aire."
var next_scene := "res://corrientes.tscn"
var campaign := preload("res://scripts/salta_campaign.gd").new()
var flower_total := 0
var checkpoint_quays := {}
# Approximate dance pulse and anchor from the percussion of each Suno master.
const REUNION_PULSE := [Vector2(102.5,40.38), Vector2(138.0,.025), Vector2(136.8,.15),
		Vector2(134.0,.13), Vector2(129.4,.09)]
const WATER_LINE := 621.0
var respawns: Array[Vector2] = [Vector2(160, 548)]
const RETRY_SECONDS := 0.27
var finish_x := 2315.0
var course_width := 2670.0

const CanalDepth := preload("res://scripts/salta_depth.gd")
var depth: CanalDepth
var rear_layer: CanvasLayer
var player: Player
var music := AudioStreamPlayer.new()
var effect := AudioStreamPlayer.new()
var world := Node2D.new()
var scenery := Background.new()
var camera := Camera2D.new()
var hud := Hud.new()
var canal_traffic := preload("res://scripts/canal_traffic.gd").new()
var ensemble := preload("res://scripts/canal_ensemble.gd").new()
var reunion := preload("res://scripts/salta_reunion.gd").new()
var boats := {}
var quays: Array[Quay] = []
var crows: Array[Crow] = []
var moths: Array[Moth] = []
var calabrijas: Array[Calabrija] = []
var kite: Kite
var kites: Array[Kite] = []
var flyers := Node2D.new()
var crow_catches := 0
var _tips_seen := {}
var _miss_kind: StringName = &"water"
var _previous_feet := Vector2.ZERO
var roof_flowers := {}
var checkpoint := 0
var misses := 0
var finished := false
var retrying := false
var menu_open := false
var locale := "en"
var _retry_left := 0.0
var _splash_at := Vector2.ZERO
var _splash_lane := 0.0
var _splash_left := 0.0

func words(en: String, es: String) -> String:
	return es if locale == "es" else en

func _ready() -> void:
	_configure_course()
	campaign.read_save()
	var preferences := preload("res://scripts/progress.gd").new()
	preferences.read_save()
	locale = preferences.data.locale
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var back := CanvasLayer.new()
	back.layer = -10
	add_child(back)
	scenery.corner_foliage = false
	scenery.plate_path = ""
	scenery.texture = side_painting
	scenery.preserve_plate_aspect = flower_delivery or stage_index > 0
	back.add_child(scenery)
	music.name = "SaltaSong"
	var recording := song.duplicate() as AudioStreamOggVorbis
	recording.loop = loop_song
	music.stream = recording
	music.volume_db = -6 if preferences.data.music else -80
	add_child(music)
	effect.volume_db = -20
	add_child(effect)
	world.name = "World"
	add_child(world)
	flyers.name = "OverTheCanal"
	flyers.z_index = 2
	world.add_child(flyers)
	_build_course()
	player = Player.new()
	player.auto_run = auto_run
	player.autorun_enabled = auto_run
	player.draws_side_pose = uses_side_view
	player.name = "Xochi"
	player.z_index = 3
	world.add_child(player)
	player.jumped.connect(_jump_sound)
	player.reset_at(respawns[0])
	_previous_feet = player.position
	camera.name = "Camera"
	camera.enabled = true
	add_child(camera)
	_move_camera(0.0, true)
	var front := CanvasLayer.new()
	front.layer = 5
	add_child(front)
	hud.name = "HUD"
	front.add_child(hud)
	if stage_index == 0:
		depth = CanalDepth.new()
		depth.build(self)
		depth.enable_lanes()
		canal_traffic.build(get("delivery_index") if flower_delivery else 0, player.position.x)
	hud.build(self)
	add_child(ensemble)
	ensemble.build(self)
	if depth and not flower_delivery: _ensure_side_marks()
	if not auto_run: music.play(song_start)

func start_auto_run() -> void:
	if auto_run and not menu_open and not retrying and not finished and not _opening_route:
		player.auto_run_started = true

func toggle_autorun() -> void:
	if not flower_delivery or menu_open or retrying or finished or _opening_route: return
	if auto_run and not auto_run_started:
		# At the florist this tap starts Jade, even after a manual retry.
		player.autorun_enabled = true
		start_auto_run()
		return
	player.waiting_for_tap = false
	player.autorun_enabled = not player.autorun_enabled

func toggle_canal_view() -> void:
	if depth == null or menu_open or finished or retrying or _opening_route: return
	manual_view = true
	_set_canal_view(not depth.active)

func change_delivery_view(enabled: bool, animate := true) -> void:
	if not mixed_delivery or manual_view or (depth.active == enabled and animate): return
	_set_canal_view(enabled, animate)

func _ensure_side_marks() -> void:
	if side_stage: return
	side_stage = preload("res://scripts/salta_side_lanes.gd").new()
	side_stage.name = "SideStage"
	world.add_child(side_stage)
	side_stage.build(self)

func _set_canal_view(enabled: bool, dissolve := false) -> void:
	if player.canal_controls != enabled:
		hud.begin_perspective_handoff()
		player.change_gesture_view(enabled)
	if _view_dissolve:
		_view_dissolve.kill()
		_view_dissolve = null
	if not enabled:
		_ensure_side_marks()
		side_stage.sync()
	depth.active = enabled
	if rear_layer == null:
		rear_layer = CanvasLayer.new()
		rear_layer.name = "CanalCamera"
		rear_layer.layer = 2
		add_child(rear_layer)
		var view = load("res://scripts/salta_rear_view.gd").new()
		rear_layer.add_child(view)
		view.build(self)
	hud.show_perspective()
	hud.refresh_direction()
	var rear := rear_layer.get_child(0) as Node2D
	if dissolve:
		# Blend the two live views under the HUD. No framebuffer readback,
		# simulation pause, or extra rendering once the turn has finished.
		world.show()
		scenery.show()
		rear_layer.show()
		_view_dissolve = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_view_dissolve.tween_property(rear, "modulate:a", float(enabled), .26)
		_view_dissolve.tween_callback(_finish_view_change)
	else:
		rear.modulate.a = float(enabled)
		_finish_view_change()

func _finish_view_change() -> void:
	world.visible = not depth.active
	scenery.visible = not depth.active
	rear_layer.visible = depth.active
	_view_dissolve = null

func _in_canal_lane(body: Node2D) -> bool:
	return depth == null or depth.on_lane(body)

func _quay(id: String, x: float, y: float, width: float) -> void:
	var quay := Quay.new()
	quay.name = id
	quay.configure(Rect2(x, y, width, 18), false)
	world.add_child(quay)
	quays.append(quay)

func _boat(id: String, title: String, center: Vector2, drift: Vector2, width: float, art: int, phase: float, flower: bool) -> void:
	var boat := Boat.new()
	boat.name = id.capitalize()
	boat.prepare(id, title, center, drift, width, art, phase, flower, uses_side_view)
	world.add_child(boat)
	boats[id] = boat
	if flower: flower_total += 1

func _configure_course() -> void:
	pass

func _build_course() -> void:
	_quay("Launch", 0, 550, 375)
	_checkpoint_quay(1145, 550, 215, 1210)
	_quay("Arrival", 2200, 510, course_width - 2200)
	_place_reunion(Vector2(2420, 510))
	_boat("fiesta", "La Fiesta", Vector2(580,558), Vector2(31,5), 222, 1, 0.0, false)
	_boat("sol", "El Sol", Vector2(850,520), Vector2(40,5), 278, 2, PI, true)
	_boat("amor", "Amor", Vector2(1615,530), Vector2(38,7), 188, 3, 1.2, false)
	_boat("luna", "La Fiesta", Vector2(1925,548), Vector2(48,6), 204, 1, 3.9, true)
	_crow(389, 516, 440, 1.6)
	_crow(1374, 1505, 446, 0.4, true)
	_moth(Vector2(1065, 365), 2.6)
	_moth(Vector2(2130, 411), 0.7)
	_kite(1733, 1811, 447, 2.6)
	# The low spar and the sugar skull offer two heights on the way to Luna.
	if not flower_delivery: _calabrija(Vector2(1710, 245), -72, 0.35)
	_pennants(Vector2(1240,550))
	_pennants(Vector2(2390,510))

func _checkpoint_quay(x: float, y: float, width: float, spawn_x: float) -> void:
	var index := respawns.size()
	_quay("Mooring" if index == 1 else "Mooring%d" % index, x, y, width)
	checkpoint_quays[quays.back()] = index
	respawns.append(Vector2(spawn_x, y - 2))

func _place_reunion(at: Vector2) -> void:
	reunion.name = "FriendsAtTheQuay"
	reunion.position = at
	reunion.music = music
	reunion.beat_seconds = 60.0 / REUNION_PULSE[stage_index].x
	reunion.song_accent = REUNION_PULSE[stage_index].y
	world.add_child(reunion)

func _pennants(at: Vector2) -> void:
	var pennants := preload("res://scripts/salta_papel.gd").new()
	pennants.position = at
	if stage_index == 0: pennants.music = music
	world.add_child(pennants)

func _crow(left: float, right: float, y: float, phase: float, reverse := false) -> void:
	var crow := Crow.new()
	crow.home_lane = -52.0 if crows.is_empty() else 42.0
	crow.draws_side_pose = uses_side_view
	crow.configure(left, right, y, phase, reverse)
	flyers.add_child(crow)
	crows.append(crow)

func _calabrija(center: Vector2, home_lane: float, phase := 0.0, direction := 1.0) -> Calabrija:
	var skull := Calabrija.new()
	skull.configure(center, home_lane, phase, direction)
	flyers.add_child(skull)
	calabrijas.append(skull)
	return skull

func _moth(center: Vector2, phase: float) -> void:
	var moth := Moth.new()
	moth.draws_side_pose = uses_side_view
	moth.configure(center, phase)
	flyers.add_child(moth)
	moths.append(moth)

func _kite(left: float, right: float, y: float, phase: float) -> void:
	var flier := Kite.new()
	flier.configure(left, right, y, phase)
	flyers.add_child(flier)
	kites.append(flier)
	if kite == null: kite = flier

func _over_open_water(x: float) -> bool:
	# Shelter follows the painted hull, including its lip and canopy. A boat
	# passing under Xochi can rescue a near landing during an enemy's attack.
	for boat: Boat in boats.values():
		if _in_canal_lane(boat) and absf(x - boat.position.x) <= boat.width * 0.5 + 14.0: return false
	for quay in quays:
		if _in_canal_lane(quay) and x >= quay.position.x - 14.0 and x <= quay.position.x + quay.width + 14.0: return false
	return true

func _feet_for_flyer(foe: Node2D, feet: Vector2, previous := false) -> Vector2:
	if side_stage and not depth.active:
		return side_stage.feet_in_foe_row(feet, depth.previous_lateral if previous else depth.lateral, foe)
	return feet

func _touch_flyer(foe: FlyingFoe, previous_feet: Vector2, kind: StringName) -> bool:
	if foe.defeated or not _in_canal_lane(foe): return false
	var from := _feet_for_flyer(foe, previous_feet, true)
	var to := _feet_for_flyer(foe, player.position)
	match foe.contact(from, to, player.velocity.y > 0.0):
		FlyingFoe.Contact.STOMP:
			foe.defeat()
			ensemble.salute(player.position)
			player.bounce_from_foe(auto_run and foe is Crow and foe.shortcut)
			_play_effect(AIR, -23)
		FlyingFoe.Contact.HIT:
			if kind == &"crow": crow_catches += 1
			_miss(kind)
		_:
			return false
	return true

func _air_encounter(previous_feet: Vector2) -> void:
	var feet := player.position
	if player.invulnerable > 0.0: return
	for crow in crows:
		if _touch_flyer(crow, previous_feet, &"crow"): return
	for moth in moths:
		if _touch_flyer(moth, previous_feet, &"moth"): return
	for skull in calabrijas:
		if _touch_flyer(skull, previous_feet, &"calabrija"): return
	if not _over_open_water(feet.x): return
	for flier in kites:
		if not _in_canal_lane(flier): continue
		var to := _feet_for_flyer(flier, feet)
		if player.velocity.y > 0 and flier.can_bounce(_feet_for_flyer(flier, previous_feet, true), to):
			flier.bounced()
			ensemble.salute(feet)
			player.bounce_from_foe()
			_play_effect(AIR, -23)
			return
		if flier.threatens(to):
			_miss(&"kite")
			return
	for moth in moths:
		if not _in_canal_lane(moth): continue
		var to := _feet_for_flyer(moth, feet)
		if moth.puff_reaches(to):
			player.brush_pollen(moth.brush(to))
			return

func _jump_sound(hyper: bool) -> void:
	_play_effect(AIR if hyper or player._air_jump_flash > 0.2 else JUMP, -24)

func _play_effect(clip: AudioStream, volume: float) -> void:
	effect.volume_db = volume
	effect.stream = clip
	effect.play()

func _physics_process(delta: float) -> void:
	if menu_open or finished: return
	if depth and not retrying: depth.before_physics(delta)
	for crow in crows:
		if not retrying:
			crow.observe(delta, player.position.x, depth.lateral if depth else crow.home_lane,
					depth.lateral_velocity if depth else 0.0, player.velocity.x, not player.is_on_floor())
		crow.advance(delta)
	for moth in moths: moth.advance(delta)
	for skull in calabrijas: skull.advance(delta)
	for kite in kites: kite.advance(delta)
	var previous_feet := _previous_feet
	_previous_feet = player.position
	if _splash_left > 0:
		_splash_left = maxf(0, _splash_left - delta)
		queue_redraw()
	if retrying:
		_retry_left -= delta
		if _retry_left <= 0:
			retrying = false
			player.reset_at(respawns[checkpoint])
			if depth: depth.reset_to_checkpoint()
			_after_retry()
			_previous_feet = player.position
			player.show()
			if _miss_kind == &"water": player.shake_off_water()
			hud.refresh_direction()
			_move_camera(0.0, true)
		return
	# Reset repositions the body, but Godot retains the preceding slide list
	# until its next physics move. A replay on a deck must not pole it away.
	if not player.moved_since_reset: return
	_course_tick(delta)
	if retrying or finished: return
	if player.position.y >= WATER_LINE or player.position.x < -14:
		_miss()
		return
	if not player.is_on_floor():
		player.supporting_boat = null
		_air_encounter(previous_feet)
		return
	for i in player.get_slide_collision_count():
		var floor_hit := player.get_slide_collision(i)
		if floor_hit.get_normal().y > -.8: continue
		var surface := floor_hit.get_collider()
		if not _in_canal_lane(surface): continue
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
				ensemble.salute(player.position)
				_tips_seen[surface.boat_id] = true
				_play_effect(FLOWER, -17)
				hud.announce(words("Canopy flower", "Flor del techo") + "   %d / %d" % [roof_flowers.size(), flower_total])
			elif not _tips_seen.has(surface.boat_id):
				_tips_seen[surface.boat_id] = true
				match surface.boat_id:
					"jacaranda":
						ensemble.salute(player.position)
					"sol":
						hud.announce(words("Farolilla’s pollen gives you a push.", "El polen de Farolilla te empuja."), 2.4)
					"amor":
						hud.announce(words("Papalote Pícaro! Bounce off his back.", "¡Papalote Pícaro! Rebota en su lomo."), 2.4)
		elif checkpoint_quays.get(surface, 0) > checkpoint and _can_claim_checkpoint():
			checkpoint = checkpoint_quays[surface]
			ensemble.salute(player.position)
			hud.default_hint = ""
			hud.announce(words("Mooring reached", "Llegaste al embarcadero"))
		elif surface.name == &"Arrival" and player.position.x >= finish_x and _can_finish():
			_finish()

func _miss(kind: StringName = &"water") -> void:
	misses += 1
	_miss_kind = kind
	if boats.has("fiesta"): boats["fiesta"].reset_stroke()
	retrying = true
	_retry_left = RETRY_SECONDS
	_splash_left = 0.49
	_splash_at = Vector2(player.position.x, minf(player.position.y, WATER_LINE))
	_splash_lane = depth.lateral if depth else 0.0
	player.active = false
	player.clear_input()
	if auto_run:
		player.auto_run_started = false
		hud.clear_touches()
	elif player.tap_to_jump():
		# Keep the one-thumb rhythm on a retry. Wait safely for the same
		# world input instead of sending the player back to the top bar.
		player.waiting_for_tap = true
		hud.clear_touches()
	elif flower_delivery and player.autorun_enabled:
		# After a missed crossing, wait for a deliberate move at the quay.
		# Otherwise the same hands-free run can burn the whole delivery clock.
		player.autorun_enabled = false
		hud.clear_touches()
		if kind == &"water":
			hud.show_contact_tip(words("Tap Auto to run again, or steer.", "Toca Auto para volver a correr o toma el control."))
	player.hide()
	match kind:
		&"crow":
			hud.show_contact_tip(words("Crowquistador! Land on his helmet.", "¡Crowquistador! Cae sobre su casco."))
		&"moth":
			hud.show_contact_tip(words("Farolilla! Land on her from above.", "¡Farolilla! Cae sobre ella desde arriba."))
		&"calabrija":
			hud.show_contact_tip(words("Calabrija! Land on her sombrero.", "¡Calabrija! Cae sobre su sombrero."))
		&"shadow":
			hud.announce(words("Wait on the quay. Jump when the flower opens.", "Espera en el muelle. Salta cuando se abra la flor."))
		&"kite":
			hud.announce(words("Papalote Pícaro! Try landing on top.", "¡Papalote Pícaro! Cae sobre su lomo."))
		_:
			hud.announce("¡Otra vez!", 0.85)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(player): return
	if finished: player.dance_phase = reunion.dance_phase
	if not retrying: _move_camera(delta, false)

func _move_camera(delta: float, snap: bool) -> void:
	var screen := get_viewport_rect().size
	var half_width := minf(screen.x / 2, course_width / 2)
	var target := clampf(player.position.x + screen.x * .15, half_width, course_width - half_width)
	camera.position.x = target if snap else lerpf(camera.position.x, target, 1.0 - exp(-delta * 7))
	camera.position.y = 360.0
	scenery.scroll = maxf(0, camera.position.x - screen.x / 2)
	if snap: camera.reset_smoothing()

func _draw() -> void:
	if not side_stage: draw_miss(self, _splash_at)

func draw_miss(art: Node2D, origin: Vector2) -> void:
	if _splash_left <= 0: return
	var t := .49 - _splash_left
	if _miss_kind != &"water":
		# An airborne catch scatters feathers or scraps of paper at the contact.
		var tint := Color("#f5c065") if _miss_kind == &"crow" else Color("#66eddb")
		if _miss_kind == &"shadow": tint = Color("#d7baff")
		tint.a = _splash_left / .49
		for i in 9:
			var direction := Vector2.from_angle(TAU * i / 9)
			var at := origin + Vector2(0, -25 + 120*t*t) + direction * (9 + 95*t)
			art.draw_line(at, at + direction.rotated(.5) * 6, tint, 3.0, true)
		return
	for i in 12:
		var spread := (float(i % 6) + 1) * 30.0
		var impulse := Vector2(spread if i % 2 else -spread, -125.0 - (i * 37) % 210)
		var at := origin + impulse * t + Vector2(0, 450.0 * t * t)
		art.draw_circle(at, 4 * _splash_left / .49, Color("c8fff3"))
	art.draw_arc(origin, 6 + 60 * t, PI + .2, TAU - .2, 16, Color(.75,1,.93,_splash_left), 2.5)

func _finish() -> void:
	if finished: return
	finished = true
	player.active = false
	player.clear_input()
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	reunion.greet()
	if stage_index != 4: ensemble.salute(reunion.global_position)
	_save_clear()
	hud.show_card(true)

func _save_clear() -> void:
	campaign.complete(stage_index)

func _can_claim_checkpoint() -> bool:
	return true

func toggle_menu() -> void:
	if finished or _opening_route: return
	menu_open = not menu_open
	player.clear_input()
	player.active = not menu_open and not retrying
	for boat in boats.values(): boat.frozen = menu_open
	if menu_open: hud.show_card(false)
	else: hud.close_card()

func replay() -> void:
	if _opening_route: return
	menu_open = false
	retrying = false
	finished = false
	_retry_left = 0
	_splash_left = 0
	checkpoint = 0
	misses = 0
	crow_catches = 0
	_tips_seen.clear()
	for foe in flyers.get_children(): foe.reset_flight()
	roof_flowers.clear()
	reunion.reset_greeting()
	ensemble.reset()
	player.waiting_for_tap = false
	_on_course_replay()
	if boats.has("fiesta"): boats["fiesta"].reset_stroke()
	for boat in boats.values():
		boat.frozen = false
		boat.flower_taken = false
	player.reset_at(respawns[0])
	if depth: depth.reset_to_checkpoint()
	_previous_feet = player.position
	player.show()
	hud.clear_touches()
	hud.close_card()
	hud.show_instruction()
	_move_camera(0, true)
	queue_redraw()

func _course_tick(_delta: float) -> void:
	pass

func _can_finish() -> bool:
	return true

func _after_retry() -> void:
	for crow in crows:
		if not crow.defeated: crow.reset_flight()

func _on_course_replay() -> void:
	pass

func open_delivery(index: int) -> void:
	if index >= 0 and index < campaign.DELIVERY_SCENES.size():
		_open_route(campaign.DELIVERY_SCENES[index])

func open_next_stage() -> void:
	if finished and not next_scene.is_empty():
		_open_route(next_scene)

func open_stage(index: int) -> void:
	if index >= 0 and index <= campaign.highest_unlocked and index < campaign.SCENES.size():
		_open_route(campaign.SCENES[index])

func open_chapters() -> void:
	_open_route("res://companion.tscn")

func _open_route(path: String) -> void:
	if _opening_route: return
	_opening_route = true
	var error := ResourceLoader.load_threaded_request(path, "PackedScene")
	if error != OK:
		_route_failed(path)
		return
	if is_instance_valid(hud.overlay):
		hud.overlay.process_mode = Node.PROCESS_MODE_DISABLED
	_finish_route_request(get_tree(), weakref(self), path)

# The initiating scene may disappear while a read is in progress. Consume the
# request exactly once even then, so Godot can release its cached result.
static func _finish_route_request(tree: SceneTree, source: WeakRef, path: String) -> void:
	var show_status_at := Time.get_ticks_msec() + 180
	var showed_status := false
	await tree.process_frame
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var previous = source.get_ref()
		if not showed_status and Time.get_ticks_msec() >= show_status_at and previous != null and previous == tree.current_scene:
			previous.hud.show_route_loading()
			showed_status = true
		await tree.process_frame
	var route := ResourceLoader.load_threaded_get(path) as PackedScene
	var previous = source.get_ref()
	if previous == null or previous != tree.current_scene: return
	if route == null or tree.change_scene_to_packed(route) != OK:
		previous._route_failed(path)

func _route_failed(path: String) -> void:
	push_error("Could not open route: " + path)
	_opening_route = false
	hud.show_route_failure()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_ESCAPE:
		toggle_menu()
		get_viewport().set_input_as_handled()
	elif auto_run and not auto_run_started and not player._keyboard_blocked:
		if event.physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S, KEY_X, KEY_Z]:
			start_auto_run()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		if not finished and not menu_open: toggle_menu()

func _exit_tree() -> void:
	music.stop()
	effect.stop()
