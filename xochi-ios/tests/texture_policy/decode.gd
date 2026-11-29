extends SceneTree
## Recreate the two native candidates in the editor, independently of export caches.
## The originals are the same opaque paintings used by the iOS exporter.

func _initialize() -> void:
	var output := OS.get_cmdline_user_args()[0]
	var names := ["canal-cedar", "canal-espejo", "canal-fiesta", "canal-flagstone",
		"canal-mercado", "canal-pov", "faroles-pov", "mercado-pov", "trenza-pov"]
	for name_: String in names:
		var path := ProjectSettings.globalize_path("res://assets/%s.webp" % name_)
		var source := Image.load_from_file(path)
		if source == null or source.is_empty():
			quit(1)
			return
		source.convert(Image.FORMAT_RGB8)
		for block: int in [4, 8]:
			var candidate := source.duplicate() as Image
			var format := Image.ASTC_FORMAT_4x4 if block == 4 else Image.ASTC_FORMAT_8x8
			if candidate.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_SRGB, format) != OK:
				quit(1)
				return
			var filename := output.path_join("%s-%d.png" % [name_, block])
			if candidate.decompress() != OK or candidate.save_png(filename) != OK:
				quit(1)
				return
	quit()
