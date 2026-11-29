extends Node2D

# Two dock posts carry a short line of papel picado behind the landing surface.
# These marcato accents were measured in the game's recording of Salta.
const CHORUS_ACCENTS := [33.95, 35.56, 36.29, 37.30, 37.75, 38.35, 39.37, 40.38,
	41.26, 42.00, 42.43, 43.48, 44.34, 44.77, 45.66, 46.68, 47.11, 47.85,
	48.44, 49.02, 49.75, 50.34]
const PAPER_COLORS := [Color("#ee735b"), Color("#e6b945"), Color("#42b6ad"),
	Color("#cd6b9a"), Color("#e8a956")]

var music: AudioStreamPlayer
var pulse_seconds := 0.0
var pulse_origin := 0.0
var wind_time := 0.0
var flags: Array[Sprite2D] = []
static var paper_texture: ImageTexture

func _ready() -> void:
	z_index = -1
	if paper_texture == null:
		paper_texture = _make_cutout()
	for i in PAPER_COLORS.size():
		var flag := Sprite2D.new()
		flag.texture = paper_texture
		flag.centered = false
		flag.offset.x = -paper_texture.get_width() * 0.5
		flag.position = _line_point((float(i) + 0.5) / PAPER_COLORS.size())
		flag.modulate = PAPER_COLORS[i]
		flag.scale = Vector2(0.43, 0.44)
		add_child(flag)
		flags.append(flag)

func _process(delta: float) -> void:
	wind_time += delta
	var accent := 0.0
	if is_instance_valid(music) and music.playing:
		var playhead := music.get_playback_position() + AudioServer.get_time_since_last_mix()
		if pulse_seconds > 0.0:
			var age := fposmod(playhead - pulse_origin, pulse_seconds)
			accent = exp(-age * 10.0)
		elif playhead >= CHORUS_ACCENTS.front() and playhead < CHORUS_ACCENTS.back() + 0.4:
			var i := CHORUS_ACCENTS.bsearch(playhead, false) - 1
			var age := playhead - float(CHORUS_ACCENTS[i])
			accent = maxf(1.0 - age / 0.4, 0.0) * exp(-age * 5.0)
	for i in flags.size():
		var gust := sin(wind_time * 2.8 - i * 0.72 + position.x * 0.005)
		flags[i].skew = 0.11 * gust + 0.22 * accent
		flags[i].scale.y = 0.44 - 0.035 * gust - 0.05 * accent

func _line_point(t: float) -> Vector2:
	return Vector2(lerpf(-86.0, 86.0, t), -135.0 + 40.0 * t * (1.0 - t))

func _draw() -> void:
	for x: float in [-86.0, 86.0]:
		draw_line(Vector2(x, 2), Vector2(x, -141), Color("#52392c"), 4.0, true)
		draw_line(Vector2(x - 1, -8), Vector2(x - 1, -141), Color("#c79359"), 1.5, true)
	var cord := PackedVector2Array()
	for i in 17:
		cord.append(_line_point(i / 16.0))
	draw_polyline(cord, Color("#644d3f"), 2.0, true)

static func _make_cutout() -> ImageTexture:
	# Punch a flower and a row of diamonds through the paper, then scallop the hem.
	var image := Image.create_empty(64, 46, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var u := (x + 0.5) / 64.0
			var v := (y + 0.5) / 46.0
			if v > 0.91 + 0.08 * sin(PI * fmod(u * 6.0, 1.0)):
				continue
			var flower := Vector2((u - 0.5) * 1.4, v - 0.49)
			if flower.length() < 0.14 + 0.055 * cos(flower.angle() * 6.0):
				continue
			if absf(fmod(u * 6.0, 1.0) - 0.5) + absf(v - 0.78) * 3.5 < 0.26:
				continue
			if minf(absf(u - 0.18), absf(u - 0.82)) * 1.4 + absf(v - 0.45) < 0.12:
				continue
			var shade := 0.89 + 0.09 * sin(PI * u)
			if v < 0.09:
				shade *= 0.78
			image.set_pixel(x, y, Color(shade, shade, shade, 1.0))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
