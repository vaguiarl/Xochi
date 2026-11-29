extends SceneTree
## Uses native PNG/WebP import payloads and the public CTEX loader, then checks
## every uploaded mip byte against independent decodes. Run with a GPU driver.
const PATH := "user://xochi-stream-mip-spec.ctex"

func _initialize() -> void:
	for codec in [1, 2]: # CompressedTexture2D::DATA_FORMAT_PNG and DATA_FORMAT_WEBP
		for spec in [[Vector2i(31, 17), true], [Vector2i(1, 19), true], [Vector2i(17, 3), false]]:
			if not check_texture(codec, spec[0], spec[1]):
				DirAccess.remove_absolute(PATH)
				quit(1)
				return
	DirAccess.remove_absolute(PATH)
	print("[StreamMips] PNG and WebP match at every byte for single, odd and one-axis mip chains.")
	quit()

func check_texture(codec: int, dimensions: Vector2i, mips: bool) -> bool:
	var level_size := dimensions
	var levels: Array[PackedByteArray] = []
	var expected := PackedByteArray()
	while true:
		var level := Image.create_empty(level_size.x, level_size.y, false, Image.FORMAT_RGBA8)
		for y in level_size.y:
			for x in level_size.x:
				var alpha := 255 if levels.size() % 2 else 96 + (x + y) % 127
				level.set_pixel(x, y, Color8((x * 7 + levels.size()) % 256, (y * 11) % 256, 197, alpha))
		# Alternate RGB and RGBA to exercise the container's requested RGBA conversion.
		if levels.size() % 2: level.convert(Image.FORMAT_RGB8)
		var bytes := level.save_png_to_buffer() if codec == 1 else level.save_webp_to_buffer(true, .83)
		var decoded := Image.new()
		var error := decoded.load_png_from_buffer(bytes) if codec == 1 else decoded.load_webp_from_buffer(bytes)
		if error != OK: return false
		decoded.convert(Image.FORMAT_RGBA8)
		expected.append_array(decoded.get_data())
		if codec == 1: bytes = "PNG ".to_ascii_buffer() + bytes
		levels.append(bytes)
		if not mips or level_size == Vector2i.ONE: break
		level_size = (level_size / 2).max(Vector2i.ONE)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null: return false
	file.store_buffer("GST2".to_ascii_buffer())
	file.store_32(1)
	file.store_32(dimensions.x)
	file.store_32(dimensions.y)
	for i in 5: file.store_32(0) # Flags, mip limit and reserved words.
	file.store_32(codec)
	file.store_16(dimensions.x)
	file.store_16(dimensions.y)
	file.store_32(levels.size() - 1)
	file.store_32(Image.FORMAT_RGBA8)
	for bytes in levels:
		file.store_32(bytes.size())
		file.store_buffer(bytes)
	file.close()

	var texture := CompressedTexture2D.new()
	if texture.load(PATH) == OK:
		var image := texture.get_image()
		if image != null and image.get_size() == dimensions and image.has_mipmaps() == mips and image.get_data() == expected:
			return true
	push_error("CTEX mip data differs: codec %d, size %s, mips %s" % [codec, dimensions, mips])
	return false
