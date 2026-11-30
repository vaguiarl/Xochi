extends RefCounted
## Both cameras share the registered hulls and the gestures painted into them.
const FLOTILLA := preload("res://assets/canal-neighbors.webp")
const SIDE := preload("res://scripts/canal_passing_side.gdshader")
const REAR := preload("res://scripts/canal_passing_rear.gdshader")
const WATERLINE := 184.0 / 192.0
const ROWS := 3

static func paint(rear: bool, night: bool) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = REAR if rear else SIDE
	ink.set_shader_parameter(&"atlas", FLOTILLA)
	ink.set_shader_parameter(&"tint", Color("#aab9d0") if night else Color("#f6eedf"))
	return ink

static func gesture(boat, material: ShaderMaterial) -> void:
	var beat: float = boat.beat
	material.set_shader_parameter(&"motion", Vector4(sin(beat * PI), sin(beat * TAU),
			boat.stroke, boat.greeting))
