extends Node3D
## Painted boats in the rear-view canal. Local X runs across the deck, -Z points
## towards the bow. All dimensions use the same pixels as the physics course.

const CEDAR := preload("res://assets/canal-cedar.webp")
const STONE := preload("res://assets/canal-flagstone.webp")
const QUAY_FACE := preload("res://assets/garden-quay.png")
const PINE := Color("#995f36")
const GOLD := Color("#f9cb7e")
const OCEAN := Color("#225973")
const RED := Color("#ba4042")
# The floral carvings are shared. The second fleet each paint their own roof
# and lettered cartouche, so the route is readable from the next landing.
const CHORUS_LIVERIES := {
	"jacaranda": Color("#765288"), "palma": Color("#338765"),
	"luna": Color("#454e89"), "lucero": Color("#b15c37"),
	"cielo": Color("#37879e"), "nube": Color("#6985ac"), "azucena": Color("#bb516e"),
}
const LETTERING := preload("res://assets/title.ttf")
const JADE := Color("#298879")

# Every craft in the same canal view shares these immutable surface materials.
class Materials:
	var paint := painted()
	var wood := painted(CEDAR)
	var stone := painted(STONE)
	var quay := painted(QUAY_FACE)
	var wake := StandardMaterial3D.new()
	var motifs: Dictionary[Texture2D, StandardMaterial3D] = {}

	func _init() -> void:
		wake.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wake.vertex_color_use_as_albedo = true
		wake.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wake.cull_mode = BaseMaterial3D.CULL_DISABLED

	func motif(texture: Texture2D) -> StandardMaterial3D:
		if not motifs.has(texture):
			motifs[texture] = painted(texture)
		return motifs[texture]

	static func painted(texture: Texture2D = null) -> StandardMaterial3D:
		var material := StandardMaterial3D.new()
		material.albedo_texture = texture
		material.roughness = .86
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if texture == QUAY_FACE:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			material.alpha_scissor_threshold = .42
		return material

var canopy: Node3D
var arch: Sprite3D
var flower: Sprite3D
var wake: MeshInstance3D
var _sections: Dictionary[Material, SurfaceTool] = {}
var _materials: Materials
var _holder: Node3D
var _top := 0.0

func _init(materials: Materials) -> void:
	_materials = materials


func _start(to: Node3D) -> void:
	_holder = to
	_sections.clear()


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, material: Material = null, uv := Rect2(0,0,1,1)) -> void:
	if material == null: material = _materials.paint
	if not _sections.has(material):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(material)
		_sections[material] = surface
	var target: SurfaceTool = _sections[material]
	var points := [a,b,c,d]
	var uvs: Array = []
	if material != _materials.paint:
		uvs = [uv.position, Vector2(uv.end.x,uv.position.y), uv.end, Vector2(uv.position.x,uv.end.y)]
	var normal := (b-a).cross(c-a).normalized()
	# Godot's clockwise triangles front-face the observer. Explicit normals
	# keep hand-painted highlights consistent on both sides of thin rails.
	if absf(normal.y) > .7 and normal.y < 0: normal = -normal
	target.set_normal(normal)
	target.set_color(tint)
	for i in [0,1,2,0,2,3]:
		if not uvs.is_empty(): target.set_uv(uvs[i])
		target.add_vertex(points[i])


func _finish() -> void:
	# Deck, canopy and wake move independently. Each part keeps its material surfaces.
	var mesh := ArrayMesh.new()
	for section: SurfaceTool in _sections.values():
		section.index()
		section.commit(mesh)
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	_holder.add_child(piece)
	_sections.clear()


func _box(x1: float, x2: float, z1: float, z2: float, low: float, high: float, color: Color, material: Material = null, uv := Rect2(0,0,1,1)) -> void:
	var a := Vector3(x1,high,z1)
	var b := Vector3(x2,high,z1)
	var c := Vector3(x2,high,z2)
	var d := Vector3(x1,high,z2)
	var drop := Vector3.DOWN*(high-low)
	_face(a,b,c,d,color,material,uv)
	_face(a+drop,b+drop,b,a,color.darkened(.12),material,uv)
	_face(b+drop,c+drop,c,b,color.darkened(.11),material,uv)
	_face(c+drop,d+drop,d,c,color.darkened(.18),material,uv)
	_face(d+drop,a+drop,a,d,color.darkened(.04),material,uv)


func build_quay(width: float, length: float, water_depth := 65.0) -> void:
	_start(self)
	var half := width
	# The cap is level with the physics surface. Separate repeating UVs keep
	# the paving's scale fixed on both long launch docks and short moorings.
	_box(-half,half,0,-length,-19,0,Color.WHITE,_materials.stone,Rect2(0,0,width*2/200.0,length/200.0))
	for edge in [-1.0,1.0]:
		var x: float = half*edge
		_face(Vector3(x,0,0),Vector3(x,0,-length),Vector3(x,-64,-length),Vector3(x,-64,0),
			Color.WHITE,_materials.quay,Rect2(.03,.13,.92,.83))
	for z: float in [0,-length]:
		_face(Vector3(-half,0,z),Vector3(half,0,z),Vector3(half,-65,z),Vector3(-half,-65,z),
			Color.WHITE,_materials.quay,Rect2(.02,.125,.96,.855))
	# The lantern terrace stands on masonry piers, down to the waterline.
	if water_depth > 92.0:
		var spacing := 100.0
		var piers := ceili(length / spacing) + 1
		for i in piers:
			var z := -lerpf(10.0, length - 10, float(i) / (piers - 1))
			for side in [-1, 1]:
				var x := float(side) * (half - 14.0)
				_box(x-9,x+9,z+9,z-9,-water_depth-4,-53,Color("#947c69"),_materials.stone,Rect2(0,0,.25,1.15))
				_box(x-13,x+13,z+12,z-12,-75,-58,Color("#dbc597"))
	# Light end stones and turquoise glazed inserts give both moorings readable lips.
	for z: float in [-3,-length+4]:
		_box(-half,half,z+2,z-2,-2,.55,Color("#e6cd92"))
		for i in 7:
			var cx := lerpf(-half+13,half-13,(i+.5)/7.0)
			_box(cx-4,cx+4,z+2,z-2,.6,.95,JADE)
	_finish()


func build_boat(boat: Node, half: float, arch_sheet: Texture2D, chorus := false) -> void:
	var motif := _materials.motif(boat.motif_painting)
	_start(self)
	var length := float(boat.width)
	var arch_frame := int(boat.arch_frame)
	var primary: Color = [Color("#2d6980"), Color("#bd6932"), JADE][arch_frame]
	var trim: Color = [Color("#df7390"), Color("#ecc44d"), RED][arch_frame]
	var named := chorus and CHORUS_LIVERIES.has(boat.boat_id)
	if named:
		primary = CHORUS_LIVERIES[boat.boat_id]
		trim = GOLD if boat.boat_id == "azucena" else trim.lerp(primary, .26)
	var zrows := [length*.50,length*.44,-length*.27,-length*.45,-length*.50]
	var widths := [.91,1.0,1.0,.98,.91]
	var uv_start := 0.0
	for i in 4:
		var q1: float = widths[i]*half
		var q2: float = widths[i+1]*half
		var z1: float = zrows[i]
		var z2: float = zrows[i+1]
		var uv_length := (z1-z2)/138.0
		_face(Vector3(-q1,0,z1),Vector3(q1,0,z1),Vector3(q2,0,z2),Vector3(-q2,0,z2),
			Color("#e8c7a7"),_materials.wood,Rect2(0,uv_start,1,uv_length))
		uv_start += uv_length
		for side in [-1.0,1.0]:
			var p := Vector3(q1*side,0,z1)
			var q := Vector3(q2*side,0,z2)
			var lower := Vector3(-side*4,-22,0)
			_face(p,q,q+lower,p+lower,primary)
			_face(p+lower,q+lower,q+lower*1.43,p+lower*1.43,OCEAN.darkened(.24))
			_face(p,q,q+Vector3.DOWN*3,p+Vector3.DOWN*3,GOLD)
			_face(p+Vector3.UP*2,q+Vector3.UP*2,q+Vector3(-side*4,2,0),p+Vector3(-side*4,2,0),trim)
	for z: float in [zrows[0],zrows[4]]:
		var h := half*.91
		_face(Vector3(-h,0,z),Vector3(h,0,z),Vector3(h-4,-23,z),Vector3(-h+4,-23,z),
			Color.WHITE,motif,boat.stern_uv)
		_box(-h,h,z+1,z-1,-3,.5,GOLD)
	# Four marigolds and a rising ribbon on the painted stern. All decoration is
	# flush with this one panel, leaving its width and edge unambiguous.
	for i in 4:
		var cx := half * (-.49 + float(i)*.325)
		var stern := length*.50+.16
		for petal in 5:
			var angle := petal*TAU/5.0
			var center := Vector3(cx+2.15*cos(angle),-11.0+2.15*sin(angle),stern)
			_face(center+Vector3(-1.65,-1.3,0),center+Vector3(1.65,-1.3,0),
				center+Vector3(1.65,1.3,0),center+Vector3(-1.65,1.3,0),trim.lightened(.2))
		_box(cx-1.0,cx+1.0,stern+.32,stern+.12,-12,-10,GOLD)
	# Removable cedar bench boards sit at the sides; their open center and
	# the painted teak floor leave Xochi's landing surface in view.
	for side in [-1.0,1.0]:
		var inner: float = side*(half*.68)
		var outer: float = side*(half*.89)
		var x1 := minf(inner,outer)
		var x2 := maxf(inner,outer)
		for z: float in [length*.21,-length*.19]:
			_box(x1,x2,z+4,z-4,0,5.4,primary)
		_box(x1-.5,x2+.5,length*.25,-length*.23,5.4,7.0,Color("#e2b77b"),_materials.wood)
	# Painted longitudinal rails flank a continuous deck and leave the stern
	# open. Fine cedar grain and the brass trim survive minification.
	for side in [-1.0,1.0]:
		var x: float = side*(half-4)
		_box(x-1.65,x+1.65,length*.36,-length*.29,0,3.2,trim)
		for z: float in [length*.33,-length*.28]:
			_box(x-2.2,x+2.2,z+1.6,z-1.6,0,5.1,GOLD)
	# Roof and posts are exactly registered to the side level's roof collider.
	_top = -boat.roof_y
	var near_z := -float(boat.roof_span.x)
	var far_z := -float(boat.roof_span.y)
	var roof_half := half*.78
	for x: float in [-roof_half+2,roof_half-2]:
		for z: float in [near_z-2,far_z+2]:
			_box(x-1.45,x+1.45,z+1.55,z-1.55,0,_top,Color("#8c4932"),_materials.wood)
			_box(x-1.65,x+1.65,z+1.65,z-1.65,5,8,GOLD)
			_box(x-1.65,x+1.65,z+1.65,z-1.65,_top-10,_top-7,trim)
	_finish()
	canopy = Node3D.new()
	add_child(canopy)
	_start(canopy)
	_box(-roof_half,roof_half,near_z,far_z,_top-3,_top,primary.lightened(.15))
	var colors := [primary,trim,GOLD]
	var strips := 11
	for i in strips:
		var x1 := lerpf(-roof_half,roof_half,float(i)/strips)
		var x2 := lerpf(-roof_half,roof_half,float(i+1)/strips)
		var stripe: Color = colors[2 if i%5==2 else (1 if i%3==1 else 0)]
		_face(Vector3(x1,_top+.24,near_z),Vector3(x2,_top+.24,near_z),
			Vector3(x2,_top+.24,far_z),Vector3(x1,_top+.24,far_z),stripe)
	# The brocade through the center comes from this boat's original painted
	# floral canopy. Side stripes preserve the readable landing silhouette.
	var span := roof_half*.74
	_face(Vector3(-span,_top+.36,near_z-3),Vector3(span,_top+.36,near_z-3),
		Vector3(span,_top+.36,far_z+3),Vector3(-span,_top+.36,far_z+3),
		Color.WHITE,motif,boat.brocade_uv)
	_box(-roof_half,roof_half,near_z+1.35,near_z-1,_top-3,_top+.65,GOLD)
	_box(-roof_half,roof_half,far_z+1,far_z-1.35,_top-3,_top+.65,GOLD)
	_finish()
	if arch_sheet:
		arch = Sprite3D.new()
		arch.texture = arch_sheet
		arch.vframes = 3
		arch.frame = arch_frame
		arch.pixel_size = (roof_half*2.28)/576.0
		arch.position = Vector3(0,_top+192*arch.pixel_size*.35,far_z)
		arch.double_sided = true
		arch.shaded = false
		arch.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		arch.alpha_scissor_threshold = .36
		canopy.add_child(arch)
		if named: _paint_name(boat.display_name, primary)
	_build_wake(half,length)


func _paint_name(boat_name: String, color: Color) -> void:
	# Keep the carved flowers and finials on the original arch. The new
	# enameled nameplate covers the original lettering, including its shadow.
	var plate := Node3D.new()
	plate.position.z = 1.2
	plate.scale = Vector3.ONE * arch.pixel_size
	arch.add_child(plate)
	_start(plate)
	for rim in [true, false]:
		var half := 155.0 if rim else 151.0
		var z := 0.0 if rim else 1.2
		var pigment := GOLD if rim else color.darkened(.48)
		for i in 12:
			var a := (i / 6.0) - 1.0
			var b := ((i + 1) / 6.0) - 1.0
			var low := -14.0 if rim else -10.0
			var high := 65.0 if rim else 61.0
			_face(Vector3(a*half, low+8*a*a, z), Vector3(b*half, low+8*b*b, z),
					Vector3(b*half, high-26*b*b, z), Vector3(a*half, high-26*a*a, z), pigment)
	_finish()
	var nameboard := Label3D.new()
	nameboard.text = boat_name.to_upper()
	nameboard.font = LETTERING
	nameboard.font_size = 55
	nameboard.pixel_size = minf(1.0, 274.0 / LETTERING.get_string_size(nameboard.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 55).x)
	nameboard.outline_size = 4
	nameboard.modulate = Color("#ffe699")
	nameboard.outline_modulate = Color("#542f27")
	nameboard.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	nameboard.position = Vector3(0, 24, 2.8)
	nameboard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.add_child(nameboard)


func _build_wake(half: float, length: float) -> void:
	wake = MeshInstance3D.new()
	var ripple := SurfaceTool.new()
	ripple.begin(Mesh.PRIMITIVE_TRIANGLES)
	ripple.set_material(_materials.wake)
	for side in [-1.0,1.0]:
		for band in 2:
			var previous := Vector3.ZERO
			for i in 14:
				var u := float(i)/13.0
				var point := Vector3(side*(half*(.57+(.56+.2*band)*sin(u*PI*.78)) + 13*u*u),-23,
					lerpf(-length*.42,length*(.72+.18*band),u))
				if i>0:
					var offset := Vector3(side*(1.15+sin(PI*u)*1.9),0,.7)
					ripple.set_color(Color(.84,.98,.88,.13+.30*sin(PI*u)))
					for v in [previous,point,point+offset,previous,point+offset,previous+offset]: ripple.add_vertex(v)
				previous = point
	ripple.index()
	wake.mesh = ripple.commit()
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wake)
