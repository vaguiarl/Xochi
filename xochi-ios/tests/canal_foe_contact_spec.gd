extends "res://tests/salta_route_spec.gd"
## Exercise the real canal lanes, moving enemies, player physics and checkpoint retry.
## godot --headless --fixed-fps 60 --script res://tests/canal_foe_contact_spec.gd

var song: AudioStreamPlayback

func use_test_buttons() -> void:
	pass # Keep the fresh profile's default one-hand controls.

func run() -> void:
	for kind: StringName in [&"crow", &"moth", &"calabrija"]:
		change_scene_to_file("res://flower_run.tscn")
		await scene_changed
		level = current_scene
		player = level.player
		await step()
		song = level.music.get_stream_playback()
		if not check(level.depth.active and song != null, "Flower Run needs its rear view and song"): return
		var foe: Node2D
		match kind:
			&"crow": foe = level.crows[1]
			&"moth": foe = level.moths[0]
			&"calabrija": foe = level.calabrijas[0]
		if not check("defeated" in foe, "%s must track a stomp" % kind): return
		if not await stomp_and_replay(foe, kind): return
		level.locale = "en"
		if not await body_contact(foe, kind, "underside", Vector2(0, 82), Vector2(0, -440)): return
		level.locale = "es"
		if not await body_contact(foe, kind, "side", Vector2(47, 24), Vector2(-470, -50)): return
		if not await body_contact(foe, kind, "descending side", Vector2(47, 5), Vector2(-470, 135)): return
		if not await other_lane(foe, kind): return
		if not await safe_boat(foe, kind): return
		if not painted_helmet(foe, kind): return
	song = null
	level.music.stop()
	level.effect.stop()
	level.queue_free()
	# Give the audio mixer real time to release its Vorbis streams under --fixed-fps.
	for frame in 15:
		OS.delay_msec(16)
		await step()
	print("[Canal contacts] PASS: Crowquistador, Farolilla and Calabrija stomps, body hits, lanes, decks, replay and song")
	quit(0)

func place_player(feet: Vector2, motion: Vector2, lane: float) -> void:
	player.reset_at(feet)
	level._previous_feet = feet
	level.depth.lateral = lane
	level.depth.lateral_velocity = 0.0
	player.invulnerable = 0.0
	player.velocity = motion

func song_continues() -> bool:
	return level.music.playing and not level.music.stream_paused and level.music.get_stream_playback() == song

func stomp_and_replay(foe: Node2D, kind: StringName) -> bool:
	level.replay()
	var lane: float = level.depth.lane_at(foe)
	place_player(foe.position + Vector2(0, -58), Vector2(0, 350), lane)
	player._air_jump_available = false
	for frame in 18:
		await step()
		if foe.defeated or level.retrying: break
	if not check(foe.defeated and level.misses == 0 and player.velocity.y < 0.0 and player._air_jump_available,
			"A descending stomp on %s should defeat it, rebound and restore the air jump" % kind): return false
	# Fall through a second time. A retired foe can neither rebound nor catch Xochi.
	place_player(foe.position + Vector2(0, -58), Vector2(0, 350), lane)
	for frame in 12: await step()
	if not check(player.position.y > foe.position.y + 22.0 and player.velocity.y > 0.0 and
			foe.defeated and level.misses == 0, "%s should stay defeated after one stomp" % kind): return false
	level.replay()
	return check(not foe.defeated and song_continues(), "Replay should restore %s and preserve the song" % kind)

func body_contact(foe: Node2D, kind: StringName, approach: String, offset: Vector2, motion: Vector2) -> bool:
	level.replay()
	place_player(foe.position + offset, motion, level.depth.lane_at(foe))
	for frame in 16:
		await step()
		if level.retrying or foe.defeated: break
	if not check(level.retrying and level.misses == 1 and level._miss_kind == kind and not foe.defeated,
			"%s contact with %s should cost one retry and leave the foe alive" % [approach, kind]): return false
	var caption: Label = level.hud.race.guide_caption
	var foe_name: String = {&"crow": "Crowquistador", &"moth": "Farolilla", &"calabrija": "Calabrija"}[kind]
	var direction: String = level.words("Land", "Cae")
	for frame in 30:
		if not check(caption.is_visible_in_tree() and caption.text.contains(foe_name) and
				caption.text.contains(direction), "The %s retry should explain the stomp in %s" % [kind, level.locale]): return false
		if not check(song_continues(), "The song stopped during the %s retry" % kind): return false
		await step()
		if not level.retrying: break
	if not check(not level.retrying and player.active and player.visible and level.misses == 1 and
			player.position.distance_to(level.respawns[level.checkpoint]) < 12.0 and song_continues(),
			"%s should return Xochi to her checkpoint once with the song still playing" % kind): return false
	if approach == "side":
		level.replay()
		await step()
		return check(caption.is_visible_in_tree() and not caption.text.contains(foe_name),
				"Replay should immediately restore the route instructions")
	for frame in 120: await step()
	return check((not caption.is_visible_in_tree() or not caption.text.contains(foe_name)) and song_continues(),
			"The hit guide should clear while the song and run continue")

func other_lane(foe: Node2D, kind: StringName) -> bool:
	level.replay()
	place_player(foe.position + Vector2(0, -58), Vector2(0, 350), level.depth.lane_at(foe) - 120.0)
	for frame in 14: await step()
	return check(not foe.defeated and level.misses == 0 and player.position.y > foe.position.y + 22.0,
			"Passing through %s at a different canal depth should be safe" % kind)

func safe_boat(foe: Node2D, kind: StringName) -> bool:
	level.replay()
	var boat: Node2D = level.boats["fiesta" if kind == &"calabrija" else "sol"]
	place_player(boat.position + Vector2(-80, -8), Vector2.ZERO, level.depth.lane_at(foe))
	for frame in 24:
		await step()
		if player.is_on_floor() and level.depth.standing_surface() == boat: break
	if not check(player.is_on_floor() and level.depth.standing_surface() == boat and level.depth.on_lane(foe),
			"Safe deck fixture should stand on its boat in the %s lane" % kind): return false
	var center := player.position - Vector2(0, 25)
	if kind == &"crow":
		foe.configure(center.x, center.x, center.y + foe.PATROL_HEIGHT, 0.0)
	elif kind == &"calabrija":
		foe.configure(center + Vector2(60, 28), foe.home_lane, 0, 1)
	else:
		foe.configure(center, foe.GATHER_AT)
	for frame in 4: await step()
	return check(level.depth.standing_surface() == boat and not foe.defeated and level.misses == 0,
			"Standing on the trajinera should keep Xochi safe when %s passes" % kind)


func painted_helmet(foe: Node2D, kind: StringName) -> bool:
	level.replay()
	level.toggle_canal_view()
	var side = level.side_stage
	var rider_lane: float = minf(level.depth.lane_at(foe) + 160.0, level.depth.BANK)
	place_player(foe.position, Vector2.DOWN * 240.0, rider_lane)
	level.depth.previous_lateral = rider_lane
	foe.previous_position = foe.position
	side.sync()
	if not check(not level._touch_flyer(foe, player.position + Vector2.UP * 30.0, kind),
			"Separated side-view paintings of Xochi and %s should pass each other" % kind): return false
	# Use the actual drawing transforms to place a descending footfall across
	# the painted top, deliberately keeping the two actors in different rows.
	var portrait: Node2D = side.slices[foe]
	var rider: Node2D = side.slices[player]
	var top := portrait.to_global(foe.position + Vector2.DOWN * foe.TOP)
	var from := rider.to_local(top + Vector2.UP * 7.0)
	player.position = rider.to_local(top + Vector2.DOWN * 7.0)
	return check(level._touch_flyer(foe, from, kind) and foe.defeated and level.misses == 0
			and player.velocity.y < 0.0, "Crossing %s's painted head should rebound in side view" % kind)
