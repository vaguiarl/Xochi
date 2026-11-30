extends Node
## The same local takes follow the percussion already in each vocal recording.
const Performer := preload("res://scripts/canal_performer.gd")
const Part := Performer.Role
const PALMAS := preload("res://assets/audio/sfx/palmas.wav")
# These short responses sit on C-major phrases of the original Fiesta master.
const FIESTA_CALLS := [10.29, 36.74]
const TRUMPET_CALL := preload("res://assets/audio/sfx/fiesta-trumpet.wav")
var trumpet: AudioStreamPlayer
var calls_played := 0
var _next_call := 0
var _last_audible := -1.0
var performers: Array[Performer] = []
var salutes := 0
var claps_played := 0
var level
var claps := AudioStreamPlayer.new()
var _elapsed := 0.0
var _first_beat := 0.0
var _beat := 0.0
var _beat_seconds := 0.5
var _latency := 0.0
var _claps_left := 0
var _clap_beat := 0.0
var _last_salute := -10.0

func build(game) -> void:
	level = game
	process_priority = -10
	_beat_seconds = level.reunion.beat_seconds
	_first_beat = level.reunion.song_accent
	_latency = AudioServer.get_output_latency()
	claps.stream = PALMAS
	add_child(claps)
	if level.stage_index == 4 or (level.flower_delivery and level.delivery_index == 3):
		trumpet = AudioStreamPlayer.new()
		trumpet.stream = TRUMPET_CALL
		add_child(trumpet)
	match level.stage_index:
		0:
			_add(Part.BASS, "Launch", 36, 90)
			_add(Part.TRUMPET, "Launch", 102, 95)
			_add(Part.FLORIST, "Mooring", 66, 92)
			_rider(Part.VIOLIN, "amor", 86)
			_add(Part.DANCER, "Arrival", 42, 94)
			if level.auto_run:
				_add(Part.DANCER, "Mercado", 195, 96)
				_add(Part.VIOLIN, "Mercado", 249, 94)
				_add(Part.VIOLIN, "Chinampa", 102, 91)
				_add(Part.BASS, "Embarcadero", 145, 98)
				_add(Part.FLORIST, "Embarcadero", 222, 91)
				_band("Arrival", 185, 96)
			elif level.flower_delivery and level.delivery_index == 3:
				_add(Part.TRUMPET, "Mooring", 152, 94)
				_add(Part.DANCER, "Mooring2", 101, 94)
				_band("Arrival", 145, 92)
			elif level.flower_delivery and level.delivery_index == 0:
				_add(Part.VIOLIN, "Mooring", 154, 84)
		1:
			_add(Part.FLORIST, "Launch", 48, 98)
			_band("Launch", 212, 96)
			_rider(Part.DANCER, "mango", 80)
			_add(Part.FLORIST, "Mooring", 50, 101)
			_add(Part.VIOLIN, "Mooring2", 40, 93)
			_add(Part.DANCER, "Mooring2", 112, 94)
			_rider(Part.VIOLIN, "nopal", 89)
			_rider(Part.FLORIST, "jacaranda", 81)
			_band("Arrival", 282, 98)
		2:
			_add(Part.VIOLIN, "Launch", 72, 95)
			_add(Part.FLORIST, "Mooring", 40, 90)
			_add(Part.DANCER, "Mooring2", 141, 90)
			_rider(Part.BASS, "estrella", 76)
			_add(Part.VIOLIN, "Mooring3", 36, 88)
			_add(Part.FLORIST, "Mooring4", 178, 93)
			_add(Part.TRUMPET, "Arrival", 36, 95)
			_add(Part.FLORIST, "Arrival", 110, 95)
		3:
			_add(Part.VIOLIN, "Launch", 82, 86)
			_add(Part.FLORIST, "Mooring2", 252, 94)
			_add(Part.TRUMPET, "Arrival", 32, 94)
			_add(Part.BASS, "Arrival", 100, 86)
		4:
			_band("Launch", 40, 105)
			_add(Part.DANCER, "Launch", 287, 101)
			_rider(Part.TRUMPET, "azucena", 82)
			_rider(Part.BASS, "cielo", 87)
			_add(Part.FLORIST, "Mooring", 48, 104)
			_add(Part.TRUMPET, "Mooring", 105, 96)
			_add(Part.DANCER, "Mooring", 164, 107)
			_rider(Part.VIOLIN, "sonrisa", 85)
			_add(Part.DANCER, "Arrival", 35, 110)
			_add(Part.FLORIST, "Arrival", 346, 101)
			_band("Arrival", 421, 103)

func _band(dock: String, start: float, height: float) -> void:
	_add(Part.TRUMPET, dock, start, height)
	_add(Part.VIOLIN, dock, start + 58, height * .96)
	_add(Part.BASS, dock, start + 112, height)

func _add(role: Performer.Role, dock: String, x: float, height: float) -> void:
	_stand(role, level.world.get_node(dock), x, height)

func _rider(role: Performer.Role, boat_id: String, height: float) -> void:
	var boat: Node2D = level.boats[boat_id]
	var stern := -.34 if boat_id == "nopal" else .34
	var rider := _stand(role, boat, boat.width * stern, height)
	# Keep the player in front, but let the band play in front of the painted arch.
	rider.z_index = 1

func _stand(role: Performer.Role, support: Node2D, x: float, height: float) -> Performer:
	var performer := Performer.new()
	performer.position = Vector2(x,-4)
	# The trumpet points in toward the band. Each voice enters on its own stroke.
	performer.prepare(role, height, role != Part.VIOLIN, fposmod(performers.size() * .31, 1.0))
	support.add_child(performer)
	performers.append(performer)
	return performer

func salute(at: Vector2) -> void:
	if _elapsed - _last_salute < 1.05: return
	_last_salute = _elapsed
	salutes += 1
	level.canal_traffic.salute(at.x)
	for performer in performers:
		if absf(at.x - performer.global_position.x) <= 600:
			performer.salute()
	if _claps_left == 0:
		_claps_left = 2
		_clap_beat = floorf(_beat) + 1.0

func reset() -> void:
	for performer in performers: performer.settle()
	_claps_left = 0
	_last_salute = -10.0
	claps.stop()
	salutes = 0
	claps_played = 0
	calls_played = 0
	_next_call = 0
	_last_audible = -1.0
	if trumpet: trumpet.stop()

func _fiesta_call(audible: float) -> void:
	if audible < _last_audible - 1.0: _next_call = 0
	_last_audible = audible
	while _next_call < FIESTA_CALLS.size() and audible >= FIESTA_CALLS[_next_call]:
		var cue: float = FIESTA_CALLS[_next_call]
		_next_call += 1
		if audible - cue > .18 or level.menu_open or level.music.volume_db <= -60: continue
		var reach := get_viewport().get_visible_rect().size.x * .5 + 35.0
		for performer in performers:
			if performer.role == Part.TRUMPET and absf(performer.global_position.x - level.camera.position.x) < reach:
				performer.salute()
				trumpet.volume_db = level.music.volume_db - 4
				trumpet.play()
				calls_played += 1
				break

func _process(delta: float) -> void:
	if not is_instance_valid(level) or not is_instance_valid(level.player): return
	_elapsed += delta
	var previous := _beat
	if level.music.playing:
		var audible: float = level.music.get_playback_position() + AudioServer.get_time_since_last_mix() - _latency
		_beat = (audible - _first_beat) / _beat_seconds
		if trumpet: _fiesta_call(audible)
	else:
		_beat += delta / _beat_seconds
	if not level.menu_open and not level.canal_traffic.boats.is_empty():
		level.canal_traffic.advance(delta, level.player.position.x, _beat)
	if _beat < previous - 2.0 and _claps_left > 0: _clap_beat = floorf(_beat) + 1.0
	if _claps_left > 0 and _beat >= _clap_beat:
		if level.music.playing and level.music.volume_db > -60.0:
			claps.volume_db = -14.5 if _claps_left == 2 else -17.0
			claps.pitch_scale = 1.0 if _claps_left == 2 else .92
			claps.play()
			claps_played += 1
		_clap_beat += 1.0
		_claps_left -= 1
	var center: float = level.camera.position.x
	var reach := get_viewport().get_visible_rect().size.x * .5 + 120.0
	for performer in performers:
		if absf(performer.global_position.x - center) <= reach:
			performer.pose(_beat, delta, absf(level.player.position.x - performer.global_position.x) < 150.0)
		elif performer.throwing:
			performer.settle()
