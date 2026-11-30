@tool
extends EditorPlugin

class CanalTextureExport extends EditorExportPlugin:
	const OPAQUE_ART := [
		"res://assets/canal-cedar.webp",
		"res://assets/canal-espejo.webp",
		"res://assets/canal-fiesta.webp",
		"res://assets/canal-flagstone.webp",
		"res://assets/canal-mercado.webp",
		"res://assets/canal-pov.webp",
		"res://assets/faroles-pov.webp",
		"res://assets/mercado-pov.webp",
		"res://assets/trenza-pov.webp",
	]

	# The foe atlas and Farolilla's side portrait use their normal RGBA imports.
	# A black card can hide both the wing outline and the stomp target on GL.
	# A smaller ASTC block preserves the outlines of the remaining cutouts.
	const CUTOUT_ART := [
		"res://assets/canal-neighbors.webp",
		"res://assets/chinampa-friends.webp",
		"res://assets/companion/papalote-picaro.png",
		"res://assets/flower-run.webp",
		"res://assets/garden-quay.png",
		"res://assets/mariachi.webp",
		"res://assets/trajinera-arches.webp",
		"res://assets/trajinero-rear.webp",
		"res://assets/xochi-rear.webp",
		"res://assets/xochi-salta.png",
	]

	func _get_name() -> String:
		return "CanalTextures"

	func _export_file(path: String, _type: String, features: PackedStringArray) -> void:
		var cutout := path in CUTOUT_ART
		if not features.has("ios") or (not cutout and path not in OPAQUE_ART):
			return
		# The simulator's ANGLE backend expands ASTC on the CPU. Use the usual 2D import there.
		if cutout and features.has("xochi_simulator"):
			return
		var cache_dir := "res://.godot/canal_astc8_v1/%d" % Engine.get_version_info().hex
		if DirAccess.make_dir_recursive_absolute(cache_dir) != OK:
			push_warning("Could not cache %s. Using its standard texture import." % path)
			return
		var cache_suffix := ".cutout4_v1.res" if cutout else ".res"
		var cache := cache_dir.path_join(FileAccess.get_md5(path) + cache_suffix)
		if not FileAccess.file_exists(cache):
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image == null or image.is_empty():
				push_warning("Could not read %s. Using its standard texture import." % path)
				return
			if cutout:
				# The encoder pads to whole blocks. Atlas regions and frames require exact dimensions.
				if image.get_width() % 4 != 0 or image.get_height() % 4 != 0:
					push_warning("Unaligned cutout %s. Using its standard texture import." % path)
					return
				image.convert(Image.FORMAT_RGBA8)
				image.fix_alpha_edges()
			elif image.detect_alpha() == Image.ALPHA_NONE:
				image.convert(Image.FORMAT_RGB8)
			else:
				push_warning("Expected opaque canal artwork in %s. Using its standard texture import." % path)
				return
			image.generate_mipmaps()
			var block_size := Image.ASTC_FORMAT_4x4 if cutout else Image.ASTC_FORMAT_8x8
			if image.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_SRGB, block_size) != OK:
				push_warning("Could not encode %s. Using its standard texture import." % path)
				return
			var texture := PortableCompressedTexture2D.new()
			# Serialize the editor's compressed bytes without pinning a CPU copy on iPhone.
			var previous := PortableCompressedTexture2D.is_keeping_all_compressed_buffers()
			PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
			texture.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_ASTC)
			var pending := cache.get_basename() + ".%d.res" % OS.get_process_id()
			# Transparent blocks repeat in cutouts. Compress the serialized resource for delivery.
			var flags := ResourceSaver.FLAG_COMPRESS if cutout else 0
			var error := ResourceSaver.save(texture, pending, flags)
			PortableCompressedTexture2D.set_keep_all_compressed_buffers(previous)
			if error == OK:
				error = DirAccess.rename_absolute(pending, cache)
			if error != OK:
				DirAccess.remove_absolute(pending)
				push_warning("Could not save %s. Using its standard texture import." % path)
				return
		var data := FileAccess.get_file_as_bytes(cache)
		if not data.is_empty():
			var remap_suffix := ".astc4.res" if cutout else ".astc8.res"
			add_file(path + remap_suffix, data, true)

var exporter := CanalTextureExport.new()

func _enter_tree() -> void:
	add_export_plugin(exporter)

func _exit_tree() -> void:
	remove_export_plugin(exporter)
