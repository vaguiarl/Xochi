extends "res://tests/salta_route_spec.gd"
## A full two-nod warning precedes the fixed-lane swoop. Both camera rigs
## display the same sombrero tilt at the same place through a mid-tell switch.
func run() -> void:
	change_scene_to_file("res://flower_run.tscn")
	await scene_changed
	level = current_scene
	player = level.player
	await step()
	var skull = level.calabrijas.front()
	skull.configure(skull.home, skull.home_lane, skull.TELL_AT, -1)
	var launch: Vector2 = skull.position
	var lane: float = level.depth.lane_at(skull)
	var nods := 0
	var dipped := false
	var deepest := launch.y
	var furthest := launch.x
	for tick in 216:
		skull.advance(1.0 / 60.0)
		if not check(is_equal_approx(level.depth.lane_at(skull), lane), "Calabrija held her committed lane"): return
		if skull.state == &"tell":
			if not check(is_equal_approx(launch.x, skull.position.x), "No forward attack during the tell"): return
			var down: bool = absf(skull.brim_tilt) > .33
			if down and not dipped: nods += 1
			dipped = down
			if tick == 12:
				var rear = level.rear_layer.get_child(0)
				rear._update_cast(0)
				var portrait: Sprite3D = rear._creatures[skull]
				if not check(portrait.texture == skull._face.texture and portrait.flip_h == skull._face.flip_h
						and is_equal_approx(-portrait.rotation.z, skull._face.rotation)
						and is_equal_approx(portrait.position.x, lane), "The moving 3D sombrero matches the painted tell"): return
				level.toggle_canal_view()
				if not check(level.side_stage.slices.has(skull) and not level.depth.active
						and skull.state == &"tell" and not skull.defeated, "Switch preserved the living tell in its side row"): return
		if skull.state == &"swoop":
			deepest = maxf(deepest, skull.position.y)
			furthest = minf(furthest, skull.position.x)
	if not check(nods == 2 and deepest > launch.y + 45 and furthest < launch.x - 117,
			"Two sombrero nods must precede a sweep across the gap"): return
	skull.encore = true
	var at: Vector2 = skull.position
	var contact := preload("res://scripts/salta_flying_foe.gd").Contact
	if not check(skull.state == &"encore" and skull._face.frame == 1 and
			skull.contact(at + Vector2(48,20), at + Vector2(0,20), false) == contact.NONE and
			skull.contact(at + Vector2(0,-36), at, true) == contact.STOMP,
			"Fiesta's flowered crown welcomes side contact and offers a stomp spring"): return
	level.music.stop()
	level.effect.stop()
	level.queue_free()
	for frame in 12:
		OS.delay_msec(16)
		await step()
	print("[Calabrija] PASS: two-nod tell, locked lane, committed swoop, matched camera poses and friendly Fiesta crown")
	quit(0)
