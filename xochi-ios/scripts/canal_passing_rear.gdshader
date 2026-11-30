shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "res://scripts/canal_passing_crew.gdshaderinc"
uniform float visibility = 1.0;

void fragment() {
	vec4 paint = canal_paint(UV);
	ALBEDO = paint.rgb;
	ALPHA = paint.a * visibility;
}
