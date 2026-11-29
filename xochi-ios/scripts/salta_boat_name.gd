extends Node2D
## Enamel lettering and marigold studs sit above the repeated names in the
## original paintings. All seven Jade Run boats share the canal view's colors.
const LIVERIES := {
	"jacaranda": Color("#765288"), "palma": Color("#338765"),
	"luna": Color("#454e89"), "lucero": Color("#b15c37"),
	"cielo": Color("#37879e"), "nube": Color("#6985ac"), "azucena": Color("#bb516e"),
}
const FACE := preload("res://assets/title.ttf")
const GOLD := Color("#ffda89")
var caption: String
var color: Color
var frame: int

func build(boat) -> void:
	caption = boat.display_name.to_upper()
	color = LIVERIES[boat.boat_id]
	frame = boat.arch_frame
	position = boat.painted_origin
	scale = Vector2.ONE * boat.painted_size.x / 660.0

func _draw() -> void:
	# The crown on La Fiesta sits slightly higher than on El Sol and Amor.
	var cx := 223.0 if frame == 0 else 211.0
	var cy := 160.0 if frame == 0 else 165.0
	var arch := PackedVector2Array()
	for i in 25:
		var unit := Vector2.from_angle(lerpf(PI, TAU, i / 24.0))
		arch.append(Vector2(cx, cy) + unit * Vector2(58, 78))
	for i in range(24, -1, -1):
		var unit := Vector2.from_angle(lerpf(PI, TAU, i / 24.0))
		arch.append(Vector2(cx, cy) + unit * Vector2(37, 52))
	draw_colored_polygon(arch, color.darkened(.37))
	for i in 7:
		var unit := Vector2.from_angle(PI + (i + .5) * PI / 7)
		draw_circle(Vector2(cx, cy) + unit * Vector2(48, 65), 3.4, GOLD, true, -1, true)
	var plaque := Rect2(cx - 57, 4, 114, 24)
	draw_rect(plaque, color.darkened(.55))
	draw_rect(plaque, GOLD, false, 1.5)
	var px := 20
	while FACE.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > plaque.size.x - 8:
		px -= 1
	draw_string(FACE, Vector2(plaque.position.x, 16 + FACE.get_ascent(px) * .35), caption,
			HORIZONTAL_ALIGNMENT_CENTER, plaque.size.x, px, GOLD)
