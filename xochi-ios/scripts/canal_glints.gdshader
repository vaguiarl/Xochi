shader_type spatial;
render_mode unshaded, world_vertex_coords;

uniform sampler2D ink : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.77, 0.88, 0.72, 0.39);
uniform float far_phase;

void vertex() {
	VERTEX.z -= 5.0 * sin(far_phase - float(INSTANCE_ID));
}

void fragment() {
	vec4 glint = texture(ink, UV) * tint;
	ALBEDO = glint.rgb;
	ALPHA = glint.a;
}
