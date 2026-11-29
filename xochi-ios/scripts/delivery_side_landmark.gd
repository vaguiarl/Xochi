extends Node2D
## Painted side profiles of the canal's shared navigational landmarks. Lamp
## brackets are children of their actual roof/quay. The float follows the
## ferry's clock even while a different camera is on screen.
var ferry
var mark_x := 0.0
var arm := 1
var glow := false

func _process(_delta: float) -> void:
	if ferry and is_visible_in_tree():
		position = Vector2(mark_x, 584 - 1.65 * sin(ferry.clock * 2.45))
		rotation = .07 * sin(ferry.clock * 1.63)

func _draw() -> void:
	if ferry:
		draw_colored_polygon(PackedVector2Array([Vector2(-12,-5),Vector2(-9,-11),Vector2(8,-11),
				Vector2(14,0),Vector2(8,6),Vector2(-8,6)]), Color("#b84432"))
		draw_line(Vector2(-12,-4), Vector2(11,-4), Color("#fff0c5"), 4, true)
		draw_line(Vector2(0,-8), Vector2(0,-44), Color("#fff0c5"), 4, true)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-42),Vector2(24,-39),Vector2(16,-34),
				Vector2(23,-29),Vector2(0,-31)]), Color("#dc5530"))
		for i in 11:
			var at := Vector2(0,-47) + Vector2.from_angle(i * TAU / 11) * 6
			draw_circle(at, 4.6, Color("#f59b26"), true, -1, true)
		draw_circle(Vector2(0,-47), 4.5, Color("#ffe077"), true, -1, true)
		return
	var lamp := Vector2(14 * arm, -29)
	if glow:
		draw_circle(lamp, 29, Color("#ffc04d19"), true, -1, true)
		draw_circle(lamp, 18, Color("#ffca5638"), true, -1, true)
	draw_line(Vector2.ZERO, Vector2(0,-44), Color("#8d6238"), 3.5, true)
	draw_line(Vector2(0,-42), Vector2(lamp.x,-42), Color("#e8b461"), 2.5, true)
	draw_line(Vector2(lamp.x,-42), lamp, Color("#a77341"), 1.5, true)
	draw_colored_polygon(PackedVector2Array([lamp+Vector2(0,-11),lamp+Vector2(8,-6),
			lamp+Vector2(7,7),lamp+Vector2(0,11),lamp+Vector2(-7,7),lamp+Vector2(-8,-6)]), Color("#a77742"))
	draw_colored_polygon(PackedVector2Array([lamp+Vector2(-6,-5),lamp+Vector2(6,-5),
			lamp+Vector2(5,5),lamp+Vector2(-5,5)]), Color("#ffdd83"))
	draw_line(lamp+Vector2(-2,-5), lamp+Vector2(-1,5), Color("#fff7be"), 2, true)
