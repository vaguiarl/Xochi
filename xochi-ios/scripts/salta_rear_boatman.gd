extends Node3D
## The punta stays in the canal bed while La Fiesta travels past it.
const ART := preload("res://assets/trajinero-rear.webp")
const GRIPS := [Vector2(17.4,58),Vector2(26,63),Vector2(17.8,37)]
var boat
var worker := Sprite3D.new()
var pole := MeshInstance3D.new()
var planted := false
var planted_tip := Vector3.ZERO

func build(source, half_width: float) -> void:
	boat = source
	position = Vector3(-half_width * .78,0,boat.width * .39)
	worker.texture = ART
	worker.hframes = 3
	worker.pixel_size = .264
	worker.centered = false
	worker.offset = Vector2(-128,-4)
	worker.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	worker.shaded = false
	worker.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	worker.alpha_scissor_threshold = .29
	worker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	worker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(worker)
	var bamboo := CylinderMesh.new()
	bamboo.height = 1
	bamboo.radial_segments = 8
	bamboo.rings = 0
	bamboo.top_radius = .85
	bamboo.bottom_radius = 1.25
	var varnish := StandardMaterial3D.new()
	varnish.albedo_color = Color("#d1a263")
	varnish.roughness = .63
	bamboo.material = varnish
	pole.mesh = bamboo
	add_child(pole)
	pole.hide()

func _process(_delta: float) -> void:
	if boat and get_viewport().render_target_update_mode != SubViewport.UPDATE_DISABLED: _pose()

func _pose() -> void:
	pole.show()
	var age: float = boat.stroke_age()
	var recovering: float = boat.PLANT_SECONDS + boat.PUSH_SECONDS
	var working: bool = age < boat.STROKE_END
	var sweep: float = smoothstep(boat.PLANT_SECONDS, recovering, age) if working else 0.0
	var rise: float = smoothstep(recovering, recovering + .48, age) if working else 0.0
	var row := 0
	if working and age < recovering + .48: row = 2 if sweep > .55 else 1
	worker.frame = row
	var grip: Vector2 = GRIPS[row]
	var hand := Vector3(grip.x,grip.y,1)
	var idle := Vector3(-17,4,14+sin(boat.clock*1.9)*2)
	var tip := idle
	if working and age < recovering + .48:
		var wet := Vector3(-16,-32,12)
		if not planted and age >= boat.PLANT_SECONDS:
			planted = true
			planted_tip = to_global(wet + Vector3.BACK * boat.PUSH_DISTANCE * sweep)
		if planted: wet = to_local(planted_tip)
		tip = idle.lerp(wet, smoothstep(0,boat.PLANT_SECONDS,age) * (1.0 - rise))
	else:
		planted = false
	var up := (hand-tip).normalized()
	var top := hand+up*13.0
	pole.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)).scaled_local(Vector3(1,tip.distance_to(top),1)),(tip+top)*.5)
