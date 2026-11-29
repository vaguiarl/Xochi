shader_type canvas_item;
render_mode unshaded;
// The near boats retain their depth order. Open just a small patch of paint
// around the runner when she crosses behind a closer canopy or hull.
uniform vec2 rider_center = vec2(-10000.0);
uniform vec2 rider_radius = vec2(38.0, 50.0);
varying vec2 projected;
void vertex() {
	projected = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float distance_to_rider = length((projected - rider_center) / rider_radius);
	COLOR.a *= mix(0.17, 1.0, smoothstep(0.77, 1.12, distance_to_rider));
}
