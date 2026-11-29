@tool
extends EditorPlugin

class CanalTextureExport extends EditorExportPlugin:
	# These are opaque scenery. The painted characters, arches and fine colored edges
	# have their own alpha-preserving WebP imports.
	const ART := [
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

	func _get_name() -> String:
		return "CanalTextures"

	func _export_file(path: String, _type: String, features: PackedStringArray) -> void:
		if not features.has("ios") or path not in ART:
			return
		var cache_dir := "res://.godot/canal_astc8_v1/%d" % Engine.get_version_info().hex
		if DirAccess.make_dir_recursive_absolute(cache_dir) != OK:
			push_warning("Could not cache %s. Using its standard texture import." % path)
			return
		var cache := cache_dir.path_join(FileAccess.get_md5(path) + ".res")
		if not FileAccess.file_exists(cache):
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image == null or image.is_empty() or image.detect_alpha() != Image.ALPHA_NONE:
				push_warning("Expected opaque canal artwork in %s. Using its standard texture import." % path)
				return
			image.convert(Image.FORMAT_RGB8)
			image.generate_mipmaps()
			if image.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_SRGB, Image.ASTC_FORMAT_8x8) != OK:
				push_warning("Could not encode %s. Using its standard texture import." % path)
				return
			var texture := PortableCompressedTexture2D.new()
			# Serialize the editor's compressed bytes without pinning a CPU copy on iPhone.
			var previous := PortableCompressedTexture2D.is_keeping_all_compressed_buffers()
			PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
			texture.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_ASTC)
			var pending := cache.get_basename() + ".%d.res" % OS.get_process_id()
			var error := ResourceSaver.save(texture, pending)
			PortableCompressedTexture2D.set_keep_all_compressed_buffers(previous)
			if error == OK:
				error = DirAccess.rename_absolute(pending, cache)
			if error != OK:
				DirAccess.remove_absolute(pending)
				push_warning("Could not save %s. Using its standard texture import." % path)
				return
		var data := FileAccess.get_file_as_bytes(cache)
		if not data.is_empty():
			add_file(path + ".astc8.res", data, true)

var exporter := CanalTextureExport.new()

func _enter_tree() -> void:
	add_export_plugin(exporter)

func _exit_tree() -> void:
	remove_export_plugin(exporter)
