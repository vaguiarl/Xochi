extends SceneTree
## Run with the Godot editor and a rendering driver to verify the atlas against
## the three imported boat paintings. Append "-- --write" to regenerate it.
const Boat := preload("res://scripts/salta_boat.gd")

func _initialize() -> void:
	var atlas := Image.create_empty(Boat.MOTIF_ATLAS_SIZE.x, Boat.MOTIF_ATLAS_SIZE.y, false, Image.FORMAT_RGB8)
	for frame in Boat.PAINTING_SIZES.size():
		var texture := load("res://assets/companion/trajinera_%d.png" % (frame + 1)) as Texture2D
		var source := texture.get_image()
		if source == null or source.get_size() != Boat.PAINTING_SIZES[frame]:
			push_error("Check the boat source size and use a rendering driver.")
			quit(1)
			return
		# The rear hull's material is opaque, including where the side painting had alpha.
		source.convert(Image.FORMAT_RGB8)
		for region: Rect2 in [Boat.STERN_UV, Boat.BROCADE_UV]:
			var size := Vector2(source.get_size())
			var first := Vector2i((region.position * size).floor()) - Vector2i.ONE
			var end := Vector2i((region.end * size).ceil()) + Vector2i.ONE
			var column := 0 if region == Boat.STERN_UV else Boat.BROCADE_COLUMN
			atlas.blit_rect(source, Rect2i(first, end - first), Vector2i(column, frame * Boat.MOTIF_ROW))
	if "--write" in OS.get_cmdline_user_args():
		quit(atlas.save_webp(Boat.MOTIF_ATLAS, false))
		return
	var saved := Image.load_from_file(ProjectSettings.globalize_path(Boat.MOTIF_ATLAS))
	if saved == null or saved.get_data() != atlas.get_data():
		push_error("Regenerate the canal motif atlas after changing boat art or sampling rectangles.")
		quit(1)
		return
	print("[BoatMotifs] All six painted regions and their filter gutters match.")
	quit()
