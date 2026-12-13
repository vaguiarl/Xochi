extends Node2D
## A second view into the live crossing. The viewport contains presentation
## meshes only. The side world's collision, audio and checkpoint state stay live.

const Crow := preload("res://scripts/salta_crow.gd")
const CrowArt := preload("res://scripts/salta_crow_art.gd")
const Calabrija := preload("res://scripts/salta_calabrija.gd")
const Moth := preload("res://scripts/salta_moth.gd")
const Kite := preload("res://scripts/salta_kite.gd")
const Performer := preload("res://scripts/canal_performer.gd")
const Craft := preload("res://scripts/salta_rear_craft.gd")
const TrafficArt := preload("res://scripts/canal_passing_art.gd")
const PLATE := "res://assets/canal-pov.webp"
const HERO := preload("res://assets/xochi-rear.webp")
const ARCHES := preload("res://assets/trajinera-arches.webp")
const FAUNA := preload("res://assets/canal-flight.webp")
const JADE_CROW_PATH := "res://assets/crow-jade.webp"
const KITE := preload("res://assets/companion/papalote-picaro.png")
const HORIZON := 0.38
const EYE_BACK := 365.0
const BASELINE := 550.0
const WATER := 584.0

var level
var surface := SubViewport.new()
var stage := Node3D.new()
var camera3 := Camera3D.new()
var backdrop := TextureRect.new()
var _waterline := ShaderMaterial.new()
var hero: Sprite3D
var contact: MeshInstance3D
var _surfaces := {}
var _creatures := {}
var _neighbors := {}
var _traffic: Array[Sprite3D] = []
var _family: Array[Sprite3D] = []
var _rings := {}
var _flower_tex: Texture2D
var _wet_tex: Texture2D
const GLINT_COUNT := 22
const GLINT_SPACING := 83.0
var _water_marks := MultiMeshInstance3D.new()
var _glint_material := ShaderMaterial.new()
var _first_glint := 0
# Use the splash annulus for the landing mark too. Widen only the inner
# edge of this instance; the dark outer lip reads on both paint and water.
const LANDING_PAINT := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 marigold : source_color = vec4(1.0, 0.875, 0.522, 1.0);
uniform vec4 turquoise : source_color = vec4(0.643, 0.957, 0.933, 1.0);
uniform vec4 edge : source_color = vec4(0.10, 0.19, 0.18, 1.0);
uniform bool over_water = false;
varying float inward;

void vertex() {
	inward = float(length(VERTEX.xz) < 0.99);
	VERTEX.xz *= mix(1.0, 0.73, inward);
}
void fragment() {
	float open_water = smoothstep(0.08, 0.17, fract(UV.x * 6.0));
	vec3 rim = over_water ? turquoise.rgb : marigold.rgb;
	ALBEDO = mix(edge.rgb, rim, smoothstep(0.30, 0.47, inward));
	ALPHA = 0.94 * (over_water ? open_water : 1.0);
}
"""
var _landing_ring: MeshInstance3D
var _landing_paint := ShaderMaterial.new()
var _landing_over_water := false
var _splash_ring: MeshInstance3D
# Hidden parts of the rider get a warm rim and a translucent jade wash.
# The depth test confines the trace to real occluders, including the bouquet.
const RIDER_TRACE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_inverted, depth_draw_never;
uniform sampler2D painting : source_color, filter_linear_mipmap;
void fragment() {
	vec4 paint = texture(painting, UV);
	vec2 step_uv = fwidth(UV) * 2.3;
	float core = min(min(texture(painting, UV + vec2(step_uv.x, 0.0)).a,
			texture(painting, UV - vec2(step_uv.x, 0.0)).a),
			min(texture(painting, UV + vec2(0.0, step_uv.y)).a,
			texture(painting, UV - vec2(0.0, step_uv.y)).a));
	float rim = 1.0 - smoothstep(0.3, 0.9, core);
	float tone = dot(paint.rgb, vec3(0.30, 0.59, 0.11));
	ALBEDO = mix(mix(vec3(0.02,0.21,0.20), vec3(0.48,0.90,0.75), tone),
			vec3(1.0,0.89,0.59), rim);
	ALPHA = paint.a * mix(0.78, 1.0, rim);
}
"""
var _kick_petals: CPUParticles3D
const DROP_COUNT := 9
var _spray := MultiMeshInstance3D.new()
var _last_splash := 0.0
var _splash_lane := 0.0
const CROW_DASHES := 8
const KITE_SEGMENTS := 9
var _cues := MultiMesh.new()
var _eye_height := 198.0
var _fiesta_reveal := 0.0
var _was_visible := false
var _clock := 0.0
var _travel := 0.0
var _last_hero := Vector2.ZERO
var _delivery_art
var _first_boat_sign: Node2D
var _lantern_night := false


func build(game) -> void:
	level = game
	_lantern_night = level.flower_delivery and level.delivery_index == 2
	backdrop.texture = level.canal_painting if level.flower_delivery else load(PLATE)
	_waterline.shader = preload("res://scripts/canal_waterline.gdshader")
	backdrop.material = _waterline
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.show_behind_parent = true
	add_child(backdrop)
	surface.transparent_bg = true
	surface.own_world_3d = true
	surface.msaa_3d = Viewport.MSAA_2X
	surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(surface)
	surface.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c7d7ff") if _lantern_night else Color("#ffe9cd")
	env.ambient_light_energy = .70 if _lantern_night else .87
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var climate := WorldEnvironment.new()
	climate.environment = env
	stage.add_child(climate)
	var sunlight := DirectionalLight3D.new()
	sunlight.light_color = Color("#b5d5ff") if _lantern_night else Color("#ffdfae")
	sunlight.light_energy = .85 if _lantern_night else .84
	if level.mixed_delivery:
		env.ambient_light_color = Color("#e3cce8")
		sunlight.light_color = Color("#ffc481")
	sunlight.rotation_degrees = Vector3(-57,-31,-12)
	sunlight.shadow_enabled = true
	sunlight.directional_shadow_max_distance = 1350
	stage.add_child(sunlight)
	camera3.fov = 61.0
	camera3.near = 13.0
	camera3.far = 3300.0
	camera3.rotation_degrees.x = -8.0
	stage.add_child(camera3)
	camera3.current = true
	_wet_tex = _radial_ink()
	_flower_tex = _marigold()
	var craft_materials := Craft.Materials.new()
	for quay in level.quays:
		var model := Craft.new(craft_materials)
		stage.add_child(model)
		model.build_quay(level.depth.half_width(quay), quay.width, WATER - quay.position.y)
		_surfaces[quay] = model
	for boat in level.boats.values():
		var model := Craft.new(craft_materials)
		stage.add_child(model)
		model.build_boat(boat,level.depth.half_width(boat),ARCHES,level.auto_run)
		if boat.can_stroke:
			var boatman := preload("res://scripts/salta_rear_boatman.gd").new()
			model.add_child(boatman)
			boatman.build(boat,level.depth.half_width(boat))
		model.flower = _sprite(_flower_tex,26.0 / 64.0)
		model.flower.reparent(model)
		model.flower.position = Vector3(0,-boat.roof_y+13,-(boat.roof_span.x+boat.roof_span.y)*.5)
		_surfaces[boat] = model
	var moth_ring := TorusMesh.new()
	moth_ring.inner_radius = .975
	moth_ring.outer_radius = 1.0
	moth_ring.rings = 44
	moth_ring.ring_segments = 5
	# The water and landing marks need only the two edges of a thin annulus.
	var water_ring := CylinderMesh.new()
	water_ring.top_radius = .975
	water_ring.bottom_radius = 1.0
	water_ring.height = .001
	water_ring.radial_segments = 44
	water_ring.rings = 0
	water_ring.cap_top = false
	water_ring.cap_bottom = false
	for foe in level.flyers.get_children():
		var art: Sprite3D
		if foe is Calabrija:
			art = _sprite(Calabrija.PORTRAIT, Calabrija.WIDTH / Calabrija.FRAME_WIDTH)
			art.hframes = 2
			art.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		elif foe is Kite:
			art = _sprite(KITE, 86.0 / 344.0)
		else:
			art = _sprite(FAUNA, 1.0 / 1.37)
			art.hframes = 6
			art.vframes = 3
		_creatures[foe] = art
		if foe is Crow:
			# Fixed-Y billboarding discards the in-plane head tilt.
			art.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			foe.shortcut_changed.connect(_set_crow_livery.bind(art))
			if foe.shortcut: _set_crow_livery(true, art)
		if foe is Moth:
			_rings[foe] = _ring_mesh(moth_ring)
	for boat in level.canal_traffic.boats:
		var art := _sprite(TrafficArt.FLOTILLA, boat.width / TrafficArt.FLOTILLA.get_width())
		art.vframes = TrafficArt.ROWS
		art.frame = boat.kind
		art.centered = false
		var frame_size := TrafficArt.FLOTILLA.get_size() / Vector2(1, TrafficArt.ROWS)
		art.offset = -frame_size * Vector2(.5, 1.0 - TrafficArt.WATERLINE)
		art.flip_h = boat.facing * signf(boat.lane) < 0
		art.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		# Keep the broadside painting at a three-quarter bearing as it passes.
		art.rotation.y = signf(boat.lane) * -.32
		art.material_override = TrafficArt.paint(true, _lantern_night)
		_traffic.append(art)
	for person in level.ensemble.performers:
		var sprite := _sprite(person.portrait.texture,person.height_scale)
		sprite.hframes = person.portrait.hframes
		sprite.vframes = person.portrait.vframes
		sprite.centered = false
		sprite.offset = Vector2(-128,-12)
		_neighbors[person] = sprite
	for friend in [level.reunion.get_node("Baby"),level.reunion.get_node("Rabbitbrije")]:
		var sprite := _sprite(friend.texture,absf(friend.scale.x))
		sprite.hframes = friend.hframes
		sprite.vframes = friend.vframes
		sprite.centered = false
		sprite.offset = Vector2(friend.offset.x,-friend.texture.get_height()/float(friend.vframes)-friend.offset.y)
		_family.append(sprite)
	hero = _sprite(HERO,79.0/256.0)
	hero.hframes = 4
	hero.centered = false
	hero.offset = Vector2(-128,-5)
	if level.auto_run:
		# The camera pans along the canal without yaw. A fixed sprite plane
		# lets Xochi lean from her planted foot as she kicks off the helmet.
		hero.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		var shader := Shader.new()
		shader.code = RIDER_TRACE
		var trace := ShaderMaterial.new()
		trace.shader = shader
		trace.set_shader_parameter("painting", HERO)
		trace.render_priority = 1
		hero.material_overlay = trace
	if level.flower_delivery:
		_delivery_art = load("res://scripts/flower_run_art.gd").new()
		stage.add_child(_delivery_art)
		_delivery_art.build(level, _surfaces, hero)
		if level.auto_run: _make_kick_petals()
		if level.needs_delivery_sign():
			var sign := preload("res://scripts/first_boat_sign.gd").new()
			sign.name = "FirstBoatSign"
			sign.boat_name = level.delivery_target_name()
			sign.lettering = level.hud.race.body_font
			add_child(sign)
			_first_boat_sign = sign
	contact = _shadow()
	var landing_shader := Shader.new()
	landing_shader.code = LANDING_PAINT
	_landing_paint.shader = landing_shader
	_landing_ring = _ring_mesh(water_ring, _landing_paint)
	_landing_ring.scale = Vector3(24, 1, 18)
	_splash_ring = _ring_mesh(water_ring)
	var drop := SphereMesh.new()
	drop.radius = 1.45
	drop.height = 4.6
	drop.radial_segments = 6
	drop.rings = 3
	var water_color := StandardMaterial3D.new()
	water_color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# The first splash stays on the canal's alpha pass. Keep the droplets fully colored.
	water_color.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_color.albedo_color = Color("#b6f2ea")
	drop.material = water_color
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.mesh = drop
	drops.instance_count = DROP_COUNT
	# Covers the widest arc and highest bead over the .49-second splash.
	drops.custom_aabb = AABB(Vector3(-55, -3, -55), Vector3(110, 42, 110))
	_spray.multimesh = drops
	_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(_spray)
	var cue_material := StandardMaterial3D.new()
	cue_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cue_material.vertex_color_use_as_albedo = true
	cue_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cue_quad := QuadMesh.new()
	cue_quad.size = Vector2.ONE
	cue_quad.material = cue_material
	_cues.transform_format = MultiMesh.TRANSFORM_3D
	_cues.use_colors = true
	_cues.mesh = cue_quad
	_cues.instance_count = level.crows.size() * CROW_DASHES + level.kites.size() * KITE_SEGMENTS
	_cues.visible_instance_count = 0
	var cue_model := MultiMeshInstance3D.new()
	cue_model.multimesh = _cues
	cue_model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(cue_model)
	var glint_plane := PlaneMesh.new()
	glint_plane.size = Vector2.ONE
	_glint_material.shader = preload("res://scripts/canal_glints.gdshader")
	_glint_material.set_shader_parameter("ink", _wet_tex)
	glint_plane.material = _glint_material
	# The glints sit on the water underneath the hull wakes and Xochi's contact ring.
	glint_plane.material.render_priority = -1
	var glints := MultiMesh.new()
	glints.transform_format = MultiMesh.TRANSFORM_3D
	glints.mesh = glint_plane
	glints.instance_count = GLINT_COUNT
	# A batch follows the camera by whole glint intervals. Its local bounds
	# cover the lateral sine waves and the longest glint even at their extremes.
	glints.custom_aabb = AABB(Vector3(-360, -1, -GLINT_COUNT * GLINT_SPACING),
			Vector3(720, 2, GLINT_COUNT * GLINT_SPACING + 12))
	_water_marks.multimesh = glints
	_water_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(_water_marks)
	_place_glints(floori((level.player.position.x - EYE_BACK) / GLINT_SPACING))
	_last_hero = level.player.position
	_sync(0.0)
	queue_redraw()


func _sprite(texture: Texture2D, size: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = size
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.alpha_scissor_threshold = .31
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	stage.add_child(sprite)
	return sprite


# Both atlases use the same 144px registration and the same ten flight poses.
# Keeping the variant on the regular sprite preserves its depth, fade and stomp.
func _set_crow_livery(shortcut: bool, sprite: Sprite3D) -> void:
	var pose := sprite.frame
	sprite.texture = load(JADE_CROW_PATH) if shortcut else FAUNA
	sprite.hframes = 5 if shortcut else 6
	sprite.vframes = 2 if shortcut else 3
	sprite.frame = pose


func _make_kick_petals() -> void:
	_kick_petals = CPUParticles3D.new()
	_kick_petals.emitting = false
	# One folded cempasúchil petal for the whole pool, broad at its
	# scalloped rim and narrow where it meets the flower head.
	var petal := SurfaceTool.new()
	petal.begin(Mesh.PRIMITIVE_TRIANGLES)
	petal.set_material(_delivery_art.petals.multimesh.mesh.surface_get_material(0))
	var rim := PackedVector2Array([Vector2(-.7,-4), Vector2(-2.4,-1.3), Vector2(-2.8,2.7),
		Vector2(-1.6,3.7), Vector2(-.4,3.2), Vector2(.8,4.1), Vector2(2.5,3.3), Vector2(1.9,.5)])
	for i in rim.size():
		petal.set_color(Color("#e2a04a"))
		petal.add_vertex(Vector3(0, -.65, .35))
		for corner in [rim[i], rim[(i + 1) % rim.size()]]:
			petal.set_color(Color.WHITE if corner.y > 0 else Color("#e99344"))
			petal.add_vertex(Vector3(corner.x, corner.y, 0))
	_kick_petals.mesh = petal.commit()
	_kick_petals.amount = 12
	_kick_petals.lifetime = .39
	_kick_petals.spread = 36
	_kick_petals.gravity = Vector3(0, -120, 0)
	_kick_petals.scale_amount_min = 1.5
	_kick_petals.scale_amount_max = 2.2
	_kick_petals.angle_min = -75
	_kick_petals.angle_max = 75
	_kick_petals.angular_velocity_min = -155
	_kick_petals.angular_velocity_max = 155
	var taper := Curve.new()
	taper.add_point(Vector2(0, 1))
	taper.add_point(Vector2(.45, .92))
	taper.add_point(Vector2(1, 0))
	_kick_petals.scale_amount_curve = taper
	var marigolds := Gradient.new()
	marigolds.colors = PackedColorArray([Color("#f46618"), Color("#ffd45d")])
	_kick_petals.color_initial_ramp = marigolds
	_kick_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(_kick_petals)


func _pose_kick() -> void:
	var boost: float = level.player.jade_boost_fraction
	var speed: float = maxf(level.player.velocity.x, 0.0)
	var lean := sin(PI * boost) * smoothstep(0.0, 100.0, speed)
	hero.rotation.z -= deg_to_rad(16.0) * lean
	hero.scale = Vector3(1.0 - .04 * lean, 1.0 + .06 * lean, 1.0)
	var shedding := boost > 0.06 and speed > 100.0 and hero.visible
	if shedding:
		_kick_petals.position = hero.position + Vector3(13, -2, 7)
		_kick_petals.direction = Vector3(-level.depth.lateral_velocity * .4, -35, speed * .32).normalized()
		_kick_petals.initial_velocity_min = speed * .18
		_kick_petals.initial_velocity_max = speed * .38
	_kick_petals.emitting = shedding


func _radial_ink() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1,1,1,.64),Color(1,1,1,.36),Color(1,1,1,0)])
	ramp.offsets = PackedFloat32Array([0,.54,1])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.width = 64
	texture.height = 64
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(.99,.5)
	texture.fill = GradientTexture2D.FILL_RADIAL
	return texture


func _shadow() -> MeshInstance3D:
	var patch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	patch.mesh = plane
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color("#183f48")
	ink.albedo_texture = _wet_tex
	patch.material_override = ink
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(patch)
	return patch


func _ring_mesh(geometry: Mesh, paint: Material = null) -> MeshInstance3D:
	var nodes := MeshInstance3D.new()
	nodes.mesh = geometry
	if paint == null:
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.albedo_color = Color(1,.76,.28,.85)
		paint = glow
	nodes.material_override = paint
	nodes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(nodes)
	return nodes


func _marigold() -> ImageTexture:
	var img := Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var point := Vector2(x-31.5,y-31.5)
			var radius := point.length()
			if radius < 19.5 + 8.0 * absf(sin(point.angle()*4.0)):
				var tone := .47 + .53 * sin(point.angle()*8.0 + radius*.21)
				var color := Color("#df7432").lerp(Color("#ffd563"),tone)
				if radius < 7.0: color = Color("#ffdf80")
				img.set_pixel(x,y,color)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _position_delivery_sign() -> void:
	var sign = _first_boat_sign
	var mast: Vector3 = _delivery_art.cloth.global_position
	sign.visible = not level.finished and not level.retrying and not camera3.is_position_behind(mast)
	if not sign.visible: return
	var target: String = level.delivery_target_name()
	if target != sign.boat_name:
		sign.boat_name = target
		sign.queue_redraw()
	sign.position = camera3.unproject_position(mast)
	# Retire the flag when the basket is underfoot, before it covers Xochi.
	if level.delivery_leg % 2 == 1 and sign.position.y > surface.size.y * .57:
		sign.visible = false


func _map3(forward: float, lateral: float, side_y: float) -> Vector3:
	return Vector3(lateral, BASELINE-side_y, -forward)


func project_point(forward: float, lateral: float, side_y: float) -> Vector2:
	return camera3.unproject_position(_map3(forward,lateral,side_y))


func depth_scale(forward: float) -> float:
	var z := clampf(forward + camera3.position.z, camera3.near, camera3.far)
	return surface.size.y / (2.0 * tan(deg_to_rad(camera3.fov)*.5)*z)


func _process(delta: float) -> void:
	if not is_instance_valid(level): return
	var showing := is_visible_in_tree()
	# A hidden CanvasLayer does not change children’s local visible flag.
	var owner_layer := get_canvas_layer_node()
	if owner_layer: showing = showing and owner_layer.visible
	if not showing:
		surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_was_visible = false
		return
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sync(delta)
	_was_visible = true


func _sync(delta: float) -> void:
	var viewport_size := Vector2i(get_viewport_rect().size.round())
	if viewport_size.x > 0 and viewport_size.y > 0 and viewport_size != surface.size:
		surface.size = viewport_size
		# The draw command holds a live ViewportTexture. Only its rectangle
		# changes when the viewport resizes.
		queue_redraw()
	var feet: Vector2 = level.player.position
	var lateral := float(level.depth.lateral)
	var now := Vector2(feet.x,lateral)
	if _was_visible and now.distance_to(_last_hero)<60 and level.player.is_on_floor():
		_travel += now.distance_to(_last_hero)
	_last_hero = now
	_clock += delta if not level.menu_open else 0.0
	var target_eye := 198.0 + .28*clampf(BASELINE-feet.y,0,370)
	var follow_rate := 4.5
	if _lantern_night:
		# Clear the raised roof and terrace while keeping both feet and the
		# next landing visible through the ascent.
		target_eye = 198.0 + .82 * maxf(0, BASELINE - feet.y)
	elif level.auto_run:
		# Rise and widen the shot together so the restored jump, the dahlia
		# roof and Xochi's landing mark share one continuous camera move.
		target_eye = 198.0 + .39 * maxf(0, BASELINE - feet.y)
		follow_rate = 6.0
	_eye_height = lerpf(_eye_height,target_eye,1.0-exp(-delta*follow_rate)) if _was_visible else target_eye
	var back := EYE_BACK
	if level.auto_run:
		back += 1.82 * maxf(0.0, _eye_height - 239.0)
	var focus_x := feet.x
	camera3.position = Vector3(lateral*.32,_eye_height,-feet.x+back)
	if level.auto_run and (level.finished or _fiesta_reveal > 0.0):
		# Swing past the boat arches to see the flower handoff on the quay.
		# Replay immediately restores the running camera at the florist.
		_fiesta_reveal = minf(1.0, _fiesta_reveal + delta / .52) if level.finished else 0.0
		var reveal := smoothstep(0.0, 1.0, _fiesta_reveal)
		# A late air jump can land beyond the family. Let Xochi run into
		# the wide shot while the camera stays with the flowers and receiver.
		focus_x = lerpf(feet.x, minf(feet.x, level.reunion.position.x), reveal)
		camera3.position += Vector3(105 * reveal, 105 * reveal, feet.x - focus_x - 68 * reveal)
		camera3.rotation_degrees = Vector3(-8.0 - 20.0 * reveal, 16.0 * reveal, 0)
	for source in _surfaces:
		var ship: Craft = _surfaces[source]
		ship.visible = source.position.x >= feet.x-830 and source.position.x < feet.x+2300
		if not ship.visible: continue
		var lane := float(level.depth.lane_at(source))
		ship.position = _map3(source.position.x,lane,source.position.y)
		if ship.canopy:
			# Remove only the roof directly across the sightline to a deck rider.
			# Its posts and gunwales stay visible. A rider on the higher collision
			# surface sees the entire painted canopy underfoot.
			var behind_roof: bool = feet.x >= source.position.x+source.roof_span.x-8 and feet.x <= source.position.x+source.roof_span.y+22
			var under: bool = feet.y > source.position.y+source.roof_y+9
			var near_lane: bool = absf(lateral-lane)<level.depth.half_width(source)*.81+10
			ship.canopy.visible = not (behind_roof and under and near_lane)
			ship.flower.visible = source.has_flower and not source.flower_taken
			ship.wake.scale.x = 1.0 + .043*sin(_clock*2.2+source.phase_offset)
			ship.wake.position.z = 1.8*sin(_clock*2.6+source.phase_offset)
			if source.cross_drift != 0.0:
				# Trail the last fifth of a second of cross-canal motion. The
				# painted gunwales stay aligned with the landable deck.
				var wake_lag: float = source.cross_offset_at(source.clock - .2) - source.cross_offset_at(source.clock)
				ship.wake.position.x = 0.0 if source.frozen else wake_lag
	hero.visible = level.player.visible
	hero.position = _map3(feet.x,lateral,feet.y)
	var running := absf(level.player.velocity.x) + absf(level.depth.lateral_velocity)
	hero.frame = 3 if not level.player.is_on_floor() else (1+posmod(floori(_travel/28),2) if running>16 else 0)
	hero.rotation.z = clampf(-level.depth.lateral_velocity*.00034,-.1,.1)
	if _kick_petals: _pose_kick()
	if _delivery_art:
		_delivery_art.pose(level.delivery_leg, _clock, _travel)
		if _first_boat_sign:
			_position_delivery_sign()
	var ground := float(level.depth.ground_y_at(feet.x,lateral,feet.y))
	var height := maxf(ground-feet.y,0)
	contact.visible = hero.visible
	contact.position = _map3(feet.x,lateral,(WATER if ground >= level.WATER_LINE else ground)-.8)
	contact.scale = Vector3(55+height*.065,1,34+height*.05)
	_landing_ring.visible = hero.visible and height > 4.0
	_landing_ring.position = contact.position + Vector3.UP * .75
	var over_water: bool = ground >= level.WATER_LINE
	if over_water != _landing_over_water:
		_landing_over_water = over_water
		_landing_paint.set_shader_parameter("over_water", over_water)
	_update_splash(lateral)
	for i in _traffic.size():
		var boat = level.canal_traffic.boats[i]
		var art := _traffic[i]
		var ahead: float = boat.along - focus_x
		art.visible = boat.active and ahead > -180 and ahead < 1780
		if not art.visible: continue
		art.position = _map3(boat.along, boat.lane, boat.water_y)
		art.rotation.z = -boat.roll
		var ink := art.material_override as ShaderMaterial
		ink.set_shader_parameter(&"visibility", smoothstep(-180, -35, ahead) * (1.0 - smoothstep(1400, 1780, ahead)))
		TrafficArt.gesture(boat, ink)
	_update_cast(focus_x)
	_update_telegraphs()
	var first_glint := floori((feet.x - EYE_BACK) / GLINT_SPACING)
	if first_glint != _first_glint:
		_place_glints(first_glint)
	_glint_material.set_shader_parameter("far_phase", _clock + first_glint + GLINT_COUNT - 1)
	var view := get_viewport_rect().size
	var zoom := maxf((view.x+40.0)/backdrop.texture.get_width(),view.y/backdrop.texture.get_height())
	backdrop.size = backdrop.texture.get_size()*zoom
	backdrop.position = Vector2((view.x-backdrop.size.x)*.5-lateral*.035,
		clampf(view.y*HORIZON-backdrop.size.y*.4,view.y-backdrop.size.y,0.0))
	_waterline.set_shader_parameter("journey",clampf(inverse_lerp(level.respawns[0].x, level.finish_x, feet.x), 0, 1))
	_waterline.set_shader_parameter("strafe",lateral/level.depth.BANK)
	_waterline.set_shader_parameter("wake_time",_clock)


# The transparent batch is ordered far to near. The shader advances its
# reflections every frame; only a canal-interval crossing changes the layout.
func _place_glints(first: int) -> void:
	_first_glint = first
	_water_marks.position = _map3(first * GLINT_SPACING, 0, WATER)
	for i in GLINT_COUNT:
		var index := first + i
		var side := 247.0 * sin(index * 1.92) + 94.0 * cos(index * .49)
		var size := Vector3(14 + 9 * sin(index * .7), 1, 3.4)
		var at := Vector3(side, 0, -i * GLINT_SPACING)
		_water_marks.multimesh.set_instance_transform(GLINT_COUNT - 1 - i, Transform3D(Basis.from_scale(size), at))


func _update_cast(forward: float) -> void:
	for foe in _creatures:
		var sprite: Sprite3D = _creatures[foe]
		if foe is not Kite and foe.defeated:
			sprite.hide()
			if foe is Moth:
				_rings[foe].hide()
			continue
		var lane := float(level.depth.lane_at(foe))
		sprite.position = _map3(foe.position.x,lane,foe.position.y)
		var relative := float(foe.position.x)-forward
		var fade := smoothstep(-66.0,-12.0,relative)
		sprite.visible = fade > .03 and relative < 2000
		sprite.modulate = Color(1,1,1,fade)
		if foe is Crow:
			var age: float = foe.pose_time
			var tick := floori(age * 10.0)
			match foe.pose:
				&"watch": sprite.frame = 1 if age < .27 else 2
				&"bait": sprite.frame = 0 if fmod(age, .24) < .12 else 2
				&"warning": sprite.frame = 4 + tick % 2
				&"dive": sprite.frame = 6
				&"fooled": sprite.frame = 8 if age < .24 else 7 + tick % 3
				&"recover": sprite.frame = 7 + tick % 3
				_: sprite.frame = tick % 4
			sprite.rotation.y = camera3.rotation.y
			sprite.rotation.z = -deg_to_rad(CrowArt.lean_degrees(foe.pose, age)) * foe.facing
			sprite.flip_h = foe.facing < 0
		elif foe is Calabrija:
			sprite.frame = int(foe.encore)
			sprite.flip_h = foe.direction < 0.0
			sprite.rotation.y = camera3.rotation.y
			sprite.rotation.z = -foe.brim_tilt
			sprite.scale = Vector3(foe.stretch.x, foe.stretch.y, 1.0)
			sprite.modulate = Color(foe.ink, fade)
		elif foe is Moth:
			sprite.frame = 10+floori(foe.phase/.07)%4 if foe.state!=&"gather" else 14+clampi(floori(foe._gather*4),0,3)
			var ring: MeshInstance3D = _rings[foe]
			ring.visible = sprite.visible and foe.state == &"puff"
			if ring.visible:
				ring.position = sprite.position
				# The pollen forms a hoop in the up/forward plane of the lane.
				ring.rotation = Vector3(PI/2,.42,0)
				ring.scale = Vector3.ONE * maxf(foe.ring_radius,1)
		else:
			sprite.rotation.z = foe.rotation
			if foe.state == &"warning": sprite.modulate = Color(1,.8,.60,fade)
	for person in _neighbors:
		var sprite: Sprite3D = _neighbors[person]
		var support = person.get_parent()
		var sign_edge := -1.0 if person.role in [0,3] else 1.0
		var edge := float(level.depth.lane_at(support)) + sign_edge*float(level.depth.half_width(support))*.73
		var along := float(person.global_position.x)
		var receiving: bool = _delivery_art != null and (
				(person.role == Performer.Role.FLORIST and support == level.quays[1]) or
				(person.role == Performer.Role.DANCER and support == level.quays.back()))
		if receiving:
			# The receiver stands beside the basket, with the approach lane open.
			var stop := 0 if person.role == Performer.Role.FLORIST else 1
			var where: Vector2 = _delivery_art.receivers[stop]
			along = where.x
			edge = where.y
		sprite.position = _map3(along,edge,person.global_position.y+person.portrait.position.y)
		sprite.frame = person.portrait.frame
		sprite.flip_h = receiving or person.portrait.scale.x < 0
		sprite.rotation.z = person.portrait.rotation
		var relative := along-forward
		# Neighbors cheer from the edge. When camera, performer and Xochi align,
		# keep the agency and landing of the playable character visible.
		var screen_gap := absf(edge-float(level.depth.lateral)) + maxf(relative,0)*.75
		var fade := maxf(.14,smoothstep(28.0,84.0,screen_gap)) if relative < 55 else 1.0
		sprite.modulate.a = fade
		sprite.visible = relative > -EYE_BACK+108 and relative < 2000
	for i in _family.size():
		var actor := level.reunion.get_child(i) as Sprite2D
		var sprite := _family[i]
		var quay_lane := float(level.depth.lane_at(level.quays.back()))
		sprite.position = _map3(actor.global_position.x, quay_lane + (-1 if i == 0 else 1) * 44.0, actor.global_position.y)
		sprite.frame = actor.frame
		sprite.flip_h = actor.scale.x < 0


func _update_splash(lane: float) -> void:
	var left := float(level._splash_left)
	if left > _last_splash: _splash_lane = lane
	_last_splash = left
	var wet: bool = left > 0 and level._miss_kind == &"water"
	_splash_ring.visible = wet
	_spray.visible = wet
	if not wet: return
	var t := .49 - left
	var center := _map3(level._splash_at.x,_splash_lane,WATER)
	_splash_ring.position = center
	_splash_ring.scale = Vector3(8+86*t,2,6+72*t)
	_splash_ring.material_override.albedo_color = Color(.73,.98,.95,left/.49)
	_spray.position = center
	for i in DROP_COUNT:
		var ray := Vector2.from_angle(i*TAU/DROP_COUNT)
		var radius := t * (48.0 + (i*23)%60)
		var offset := Vector3(ray.x*radius,maxf(0,t*(120+(i*47)%96)-340*t*t),ray.y*radius)
		_spray.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, offset))


func _cue_strip(index: int, a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var along := b - a
	var across := along.cross(camera3.global_position - a).normalized() * width
	# The unit quad's local Y spans the segment and local X faces its painted width toward the camera.
	var basis := Basis(across, along, across.cross(along).normalized())
	_cues.set_instance_transform(index, Transform3D(basis, (a + b) * .5))
	_cues.set_instance_color(index, color)


func _update_telegraphs() -> void:
	var used := 0
	for crow in level.crows:
		if crow.defeated or crow.pose != &"warning" or crow.position.x < level.player.position.x-60: continue
		var lane: float = crow.target_lane
		for i in CROW_DASHES:
			var t := (i + 1.0) / (CROW_DASHES + 1.0)
			var a: Vector2 = crow._dive_point(t-.012)
			var b: Vector2 = crow._dive_point(t+.012)
			_cue_strip(used, _map3(a.x,lane,a.y), _map3(b.x,lane,b.y), 3.4, Color("#ffe295"))
			used += 1
	for kite in level.kites:
		if kite.position.x < level.player.position.x-60: continue
		var lane := float(level.depth.lane_at(kite))
		var last_point: Vector2 = kite.position+kite._ribbon_point(0)
		for i in range(1, KITE_SEGMENTS + 1):
			var point: Vector2 = kite.position+kite._ribbon_point(float(i)/KITE_SEGMENTS)
			_cue_strip(used, _map3(last_point.x,lane,last_point.y), _map3(point.x,lane,point.y),
				5.8 if kite.state == &"snare" else 3.2, Color("#e988a0"))
			used += 1
			last_point = point
	_cues.visible_instance_count = used


func _draw() -> void:
	if is_instance_valid(level):
		draw_texture_rect(surface.get_texture(),Rect2(Vector2.ZERO,get_viewport_rect().size),false)
