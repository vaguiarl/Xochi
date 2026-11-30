// Atlas coordinates run from the top of the musician's hat down to the water.
// Each displacement falls to zero before it reaches the wood of the gunwale.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 motion;

float area(vec2 p, vec2 center, vec2 half_size) {
	vec2 local = (p - center) / half_size;
	return 1.0 - smoothstep(0.55, 1.0, dot(local, local));
}

vec4 canal_paint(vec2 uv) {
	float row = min(floor(uv.y * 3.0), 2.0);
	vec2 p = vec2(uv.x, uv.y * 3.0 - row);
	vec2 lookup = p;
	float vapor = 0.0;
	if (row < 0.5) {
		// The girl and seller reach for the same bouquet. The bucket beside
		// the girl stays planted as their hands lift on a nearby greeting.
		float flowers = area(p, vec2(0.416,0.406), vec2(0.151,0.285));
		lookup.y += flowers * (motion.x * 0.012 + motion.w * 0.048);
		lookup.x += flowers * motion.w * 0.009;
	} else if (row < 1.5) {
		float ladle = area(p, vec2(0.413,0.42), vec2(0.102,0.234));
		lookup.y += ladle * (cos(motion.z * 6.283) * 0.025 + motion.w * 0.020);
		// Two slender curls rise from the open pot and vanish beneath the hat.
		if (p.x > 0.335 && p.x < 0.485 && p.y > 0.20 && p.y < 0.52) {
			float h = (0.52 - p.y) / 0.32;
			float wave = motion.z * 6.283;
			float center = 0.374 + 0.011 * sin(h * 9.0 - wave) + h * 0.018;
			float other = 0.436 + 0.009 * sin(h * 7.0 - wave + 2.1);
			float thin = min(abs(p.x - center), abs(p.x - other));
			vapor = (1.0 - smoothstep(0.001, 0.009, thin)) * sin(3.14159 * h)
				* (0.28 + 0.12 * sin(h * 8.0 - wave));
		}
	} else {
		// The violinist bows across the string, the trumpeter lifts the bell,
		// and the guitarrón player rocks on the downbeat.
		float trumpet = area(p, vec2(0.265,0.34), vec2(0.143,0.279));
		float bow = area(p, vec2(0.49,0.41), vec2(0.111,0.279));
		float bass = area(p, vec2(0.702,0.50), vec2(0.140,0.325));
		lookup.y += trumpet * (motion.x * 0.025 + motion.w * 0.045);
		lookup.x += (bow * 0.014 - bass * 0.007) * motion.x;
		lookup.y += bow * 0.023 * motion.x + bass * 0.020 * motion.y;
	}
	vec4 paint = texture(atlas, vec2(lookup.x, (row + clamp(lookup.y, 0.002, 0.998)) / 3.0));
	paint.rgb *= tint.rgb;
	paint.rgb = mix(paint.rgb, tint.rgb, vapor / max(0.001, paint.a + vapor));
	paint.a = paint.a + (1.0 - paint.a) * vapor;
	// A contact shadow and two broken ripples sit in the transparent strip
	// below the hull. The gunwale hides the inner edge as the boat rolls.
	if (p.y > 0.85 && p.x > 0.022 && p.x < 0.98) {
		float x = (p.x - 0.5) / 0.48;
		float line = 0.968 - 0.113 * x * x;
		float band = smoothstep(0.02, 0.23, 1.0 - abs(x));
		float thickness = abs(p.y - line);
		float occlusion = (1.0 - smoothstep(0.0, 0.022, thickness)) * 0.38;
		float ripple = (1.0 - smoothstep(0.003, 0.011, abs(p.y - line - 0.015)))
				* smoothstep(0.1, 0.75, sin(x * 14.0 - motion.z * 6.283)) * 0.48;
		float water = (occlusion + ripple) * band * (1.0 - paint.a);
		vec3 ink = mix(vec3(0.035,0.12,0.12), vec3(0.71,0.83,0.70), ripple / max(0.001, occlusion + ripple));
		paint.rgb = mix(paint.rgb, ink, water / max(0.001, paint.a + water));
		paint.a += water;
	}
	return paint;
}
