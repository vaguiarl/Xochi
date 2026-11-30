extends Control
## Screen coordinates point down. The thumb pushes toward the horizon to advance.
var axis := Vector2.ZERO
var side_view := false

func set_point(point: Vector2) -> void:
	var radius := minf(size.x, size.y) * .40
	var raw := (point - get_global_rect().get_center()) / radius
	if side_view:
		# Retain the vertical reading only for a held-thumb camera handoff.
		axis = raw.clamp(Vector2(-1, -1), Vector2.ONE)
		if absf(axis.x) < .12: axis.x = 0.0
	else:
		axis = raw.limit_length(1.0) if raw.length() > .12 else Vector2.ZERO
	queue_redraw()

func neutral() -> void:
	axis = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var center := size * .5
	var radius := minf(size.x, size.y) * .48
	draw_circle(center, radius, Color("133b3be0"), true, -1, true)
	draw_arc(center, radius, 0, TAU, 72, Color("dfca9e"), 2.4, true)
	for i in 4:
		if side_view and i % 2 == 0: continue
		var heading := Vector2.UP.rotated(i * PI / 2.0)
		var side := heading.orthogonal()
		var mark := center + heading * (radius - 10)
		draw_polyline(PackedVector2Array([mark - heading*5 + side*5, mark, mark - heading*5 - side*5]), Color("ecdcb7bd"), 2.2, true)
	var knob := center + (Vector2(axis.x, 0) if side_view else axis) * (radius - 24)
	draw_circle(knob + Vector2(0,2), 21, Color("092e30c9"), true, -1, true)
	draw_circle(knob, 20, Color("34746a"), true, -1, true)
	draw_arc(knob, 20, 0, TAU, 36, Color("ffda8f"), 2, true)
