shader_type canvas_item;
render_mode unshaded;
#include "res://scripts/canal_passing_crew.gdshaderinc"

void fragment() {
	COLOR = canal_paint(UV);
}
