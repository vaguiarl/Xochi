shader_type canvas_item;
render_mode unshaded;

// The far end of the canal stays fixed while the nearby banks pass the lens.
// Source UVs belong only to the prerendered vista. Boats and landing cues use
// the actual camera and are composited in the following draw.
uniform float journey : hint_range(0.0, 1.0) = 0.0;
uniform float strafe : hint_range(-1.0, 1.0) = 0.0;
uniform float wake_time = 0.0;

varying float plate_opacity;

void vertex() {
	plate_opacity = COLOR.a;
}

void fragment() {
	vec2 vanishing = vec2(0.5, 0.40);
	vec2 offset = UV - vanishing;
	float edge = smoothstep(0.08, 0.49, abs(offset.x));
	float near_water = smoothstep(0.405, 0.99, UV.y);
	float depth = max(edge * 0.78, near_water);
	vec2 lookup = vanishing + offset / (1.0 + 0.14 * journey * depth);
	lookup.x += strafe * (0.003 + 0.010 * depth);
	// Reflections move fastest under the stern. Leave the trees and flowers
	// along the banks sharply in place, including where they meet the water.
	if (UV.y > 0.422) {
		float shore = 0.41 + 0.19 * pow(abs(offset.x)*2.0,1.7);
		float water = smoothstep(shore + 0.012, shore + 0.073, UV.y);
		if (water > 0.0) {
			float roll = sin(lookup.y*122.0 + wake_time*1.65 + sin(lookup.x*17.0));
			float ripple = sin(lookup.y*270.0 - wake_time*2.35 + lookup.x*13.0);
			lookup.x += water * (0.0008*roll + 0.0005*ripple) * (0.28+near_water);
			lookup.y += water * 0.00052 * sin(lookup.x*50.0 + wake_time*.68 + lookup.y*57.0);
		}
	}
	COLOR = texture(TEXTURE,clamp(lookup,vec2(0.001),vec2(0.999)));
	COLOR.a *= plate_opacity;
}
