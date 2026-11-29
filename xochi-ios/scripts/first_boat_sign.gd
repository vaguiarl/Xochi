extends Node2D
## A little painted nameboard tied to the marigold pennant. Its lettering stays
## readable from the quay while the screen position follows the actual boat.
var boat_name: String
var lettering: Font

func _draw() -> void:
	var text_width := ceilf(lettering.get_string_size(boat_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)
	var left := -text_width - 36.0
	var board := PackedVector2Array([
		Vector2(left, -36), Vector2(left + 6, -42), Vector2(-20, -42), Vector2(-12, -34),
		Vector2(-12, -24), Vector2(0, -2), Vector2(-26, -9), Vector2(left + 6, -9), Vector2(left, -15)
	])
	draw_colored_polygon(board, Color("#154846"))
	board.append(board[0])
	draw_polyline(board, Color("#ffdc96"), 2.3, true)
	draw_string(lettering, Vector2(left + 11, -16), boat_name, HORIZONTAL_ALIGNMENT_LEFT,
			-1, 26, Color("#fff1ce"))
