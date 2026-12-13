extends Node2D
## Project the same trail ahead of the approaching runner in either camera.
## Petals trace the arc. Only the full marigold at its crest scores.
var level
var rear
var bloom_texture: Texture2D

func build(game) -> void:
	level = game
	rear = level.rear_layer.get_child(0)
	bloom_texture = rear._flower_tex

func _process(_delta: float) -> void:
	if level.menu_open or level.finished: return
	queue_redraw()

func _screen(point: Vector2, lane: float) -> Vector2:
	if level.depth.active:
		return rear.project_point(point.x, lane, point.y)
	return level.world.get_global_transform_with_canvas() * level.side_stage.project_point(point, lane)

func _draw() -> void:
	if level.retrying or level.delivery_leg != 3: return
	var feet: Vector2 = level.player.position
	var elapsed: float = level.delivery_elapsed
	if level.high_water:
		_show_lifts(feet.x, elapsed)
	for index in level.blooms.size():
		var bloom: Vector3 = level.blooms[index]
		var ahead := bloom.x - feet.x
		if level.gathered[index] or ahead < -70 or ahead > 990: continue
		var fade := smoothstep(-70, 0, ahead) * (1.0 - smoothstep(740, 990, ahead))
		var center := Vector2(bloom.x, bloom.y)
		var scale_factor: float = clampf(rear.depth_scale(bloom.x), .65, 1.35) if level.depth.active else 1.0
		for step in range(-5, 6):
			if step == 0: continue
			var offset := step * 38.0
			if ahead + offset < -12: continue
			var lift := sin(elapsed * 5.0 - step * .72) * 3.0
			var at := _screen(center + Vector2(offset, offset * offset * .0037 + lift), bloom.z)
			_petal(at, scale_factor, step * .52 + elapsed * 2, fade)
		var pos := _screen(center, bloom.z)
		_flower(pos, scale_factor * (1.0 + .06 * sin(elapsed * 7)), fade)
	var age: float = elapsed - level.burst_time
	if age >= 0 and age < .52:
		var progress := age / .52
		var origin := _screen(feet - Vector2(0, 38), level.depth.lateral)
		for i in 14:
			var angle := TAU * i / 14.0 + progress * .8
			var distance := (1.0 - (1.0 - progress) ** 2) * (56 + 18 * (i % 3))
			var tip := origin + Vector2.from_angle(angle) * distance
			_petal(tip, 1.2, angle + progress * 4, 1.0 - progress)
	draw_set_transform(Vector2.ZERO)

func _petal(at: Vector2, amount: float, angle: float, opacity: float) -> void:
	draw_set_transform(at, angle, Vector2(amount, amount * .58))
	draw_circle(Vector2.ZERO, 9, Color("83371b", .9 * opacity), true, -1, true)
	draw_circle(Vector2.ZERO, 7.5, Color("ffb21e", opacity), true, -1, true)
	draw_circle(Vector2(-2, -1), 4, Color("fff3a0", opacity), true, -1, true)

func _flower(at: Vector2, amount: float, opacity: float) -> void:
	draw_set_transform(at, 0, Vector2.ONE * amount)
	draw_circle(Vector2.ZERO, 33, Color("ffd552", .22 * opacity), true, -1, true)
	draw_circle(Vector2.ZERO, 24, Color("793120", opacity), true, -1, true)
	draw_arc(Vector2.ZERO, 24, 0, TAU, 36, Color("fff6ac", opacity), 2.0, true)
	draw_texture_rect(bloom_texture, Rect2(-26, -26, 52, 52), false, Color(1, 1, 1, opacity))
	draw_circle(Vector2.ZERO, 6, Color("974317", opacity), true, -1, true)
	draw_circle(Vector2(-1, -2), 3, Color("fff2a8", opacity), true, -1, true)

func _show_lifts(x: float, elapsed: float) -> void:
	for i in level.LIFT_MARKS.size():
		var at: Vector3 = level.LIFT_MARKS[i]
		var ahead := at.x - x
		if ahead > 820 or ahead < -40: continue
		var opacity := smoothstep(-40, 60, ahead) * (1.0 - smoothstep(620, 820, ahead))
		var pos := _screen(Vector2(at.x, at.y), at.z)
		var amount := clampf(rear.depth_scale(at.x), .68, 1.15) if level.depth.active else 1.0
		pos.y += sin(elapsed * 6.0 - i * .8) * 3
		draw_set_transform(pos, 0, Vector2.ONE * amount)
		var rim := Color("073c40", opacity)
		draw_circle(Vector2.ZERO, 21, rim, true, -1, true)
		draw_arc(Vector2.ZERO, 21, 0, TAU, 24, Color("ffdf8b", opacity), 2.0, true)
		for row in [-4, 5]:
			var tip := Vector2(0, row - 4)
			var ink := Color("74f6d6" if row < 0 else "fff6bc", opacity)
			draw_line(tip + Vector2(-10, 7), tip, ink, 4, true)
			draw_line(tip, tip + Vector2(10, 7), ink, 4, true)
	draw_set_transform(Vector2.ZERO)
