shader_type canvas_item;

// The same moonlit reflection appears in the duel and in the Fiesta reunion.
void fragment() {
	float light = dot(COLOR.rgb, vec3(0.31, 0.57, 0.12));
	vec3 moon = mix(vec3(0.12, 0.12, 0.30), vec3(0.80, 0.82, 1.0), light);
	COLOR.rgb = mix(COLOR.rgb, moon, 0.80);
}
