shader_type canvas_item;
render_mode unshaded;

// Warp only distal pixels of the gills and tail. The face and planted feet
// sample their exact atlas coordinates throughout the stride.
uniform vec2 tip_lift;
varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

void fragment() {
	vec2 grid = vec2(4.0, 3.0);
	vec2 atlas_pos = UV * grid;
	vec2 cell = floor(atlas_pos);
	vec2 local = fract(atlas_pos);
	float rear = 1.0 - smoothstep(0.10, 0.47, local.x);
	float tail = rear * smoothstep(0.46, 0.64, local.y);
	float gill = rear * (1.0 - smoothstep(0.36, 0.54, local.y));
	local.y += tail * tip_lift.x + gill * tip_lift.y;
	vec2 inset = TEXTURE_PIXEL_SIZE * grid;
	vec2 sample_uv = (cell + clamp(local, inset, 1.0 - inset)) / grid;
	COLOR = texture(TEXTURE, sample_uv) * sprite_tint;
}
