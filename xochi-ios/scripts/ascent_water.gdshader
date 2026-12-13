shader_type canvas_item;
render_mode unshaded;

uniform sampler2D grain : filter_linear, repeat_enable;
uniform vec2 clock; // Game time and proximity to the surface.
uniform vec3 impact = vec3(0.0, 0.0, -10.0); // Local impact and game time.
uniform float half_width;
uniform float bubbles;

varying vec2 point;
varying float alpha;
varying float spray_kind;

void vertex() {
	point = VERTEX;
	alpha = 1.0;
	spray_kind = 0.0;
	if (UV.x > -1.5) {
		float id = VERTEX.x - UV.x;
		vec4 seed = fract((id + 1.0) * vec4(0.618034, 0.34769, 0.12971, 0.75961));
		seed = fract((seed.wxyz + seed.yzwx) * seed * 12.763);
		if (id < bubbles) {
			float age = fract(seed.x + clock.x * (0.21 + 0.33 * seed.z));
			float lift = 1.0 - age;
			float x = half_width * (2.0 * (id + seed.y * 3.0) / bubbles - 1.0);
			x += 8.0 * sin(clock.x * 3.0 + id + lift * 4.0);
			float y = lift * lift * (50.0 + 235.0 * seed.w) - 11.0 * seed.z;
			float size = 1.2 + 3.8 * seed.y * seed.y;
			VERTEX = vec2(x, y) + UV * size;
			alpha = smoothstep(0.0, 0.56, age) * smoothstep(0.0, 0.14, lift) * (0.46 + 0.54 * seed.w);
		} else {
			float age = clamp(clock.x - impact.z, 0.0, 0.44);
			if (id == bubbles) {
				// The first spray quad is the sheet of water below the droplets.
				float rise = 1.0 - (age - 0.18) * (age - 0.18) / 0.0576;
				float width = 35.0 + age * 350.0;
				VERTEX = impact.xy + vec2(UV.x * width, (UV.y - 0.71) * 42.0 * max(rise, 0.0));
				spray_kind = 1.0;
			} else {
				float side = mod(id, 2.0) * 2.0 - 1.0;
				vec2 speed = vec2(80.0 + seed.x * 530.0, 310.0 + seed.w * 375.0);
				vec2 offset = vec2(side * (7.0 + age * speed.x), age * (1210.0 * age - speed.y));
				float size = (1.6 + seed.z * 4.1) * (1.0 - smoothstep(0.19, 0.42, age));
				vec2 drop = UV * vec2(size * 0.84, size * 1.17);
				drop.x -= side * drop.y * (0.45 - age);
				VERTEX = impact.xy + offset + drop;
				spray_kind = 2.0;
				alpha = 1.0 - smoothstep(0.0, 19.0, offset.y);
			}
		}
	}
}

vec4 canal(vec2 p) {
	float t = clock.x;
	vec3 deep = vec3(0.018, 0.095, 0.174);
	if (p.y > 420.0) {
		return vec4(deep, 1.0);
	}

	// Keep the crest within a few pixels of the gameplay waterline.
	float swell = 3.6 * sin(p.x * 0.031 + t * 2.7) + 2.1 * sin(p.x * 0.061 - t * 3.8);
	vec4 chop = texture(grain, vec2(p.x * 0.074 + t * 1.74, t * 1.9) / 64.0);
	float d = p.y - swell - (chop.x - 0.5) * 6.0;
	float age = t - impact.z;
	if (age < 0.58) {
		float wake = abs(abs(p.x - impact.x) - 460.0 * age);
		d += (1.0 - smoothstep(0.0, 37.0, wake)) * (1.0 - smoothstep(0.1, 0.58, age)) * 13.0;
	}

	// Broad strokes in the current, then short, brighter marks across them.
	vec4 wash = texture(grain, vec2(p.x * 0.013 - 0.59 * t, p.y * 0.092 + t * 0.54) / 64.0);
	vec2 flow = vec2(p.x + wash.z * 25.0 + 13.0 * t, p.y + wash.w * 6.0 - 2.1 * t);
	vec4 ripple = texture(grain, flow * vec2(0.044, 0.34) / 64.0);
	vec4 fleck = texture(grain, (flow + ripple.yx * 5.0) * vec2(0.118, 0.57) / 64.0);
	float shine = ripple.x * 0.64 + fleck.z * 0.36;
	float line = smoothstep(0.61, 0.82, shine);
	float near = 1.0 - smoothstep(0.0, 155.0, d);
	float light = 0.32 * wash.x + 0.16 * ripple.y + 0.13 * fleck.x + 0.26 * near;
	vec3 water = mix(vec3(0.002, 0.123, 0.244), vec3(0.045, 0.665, 0.683), light);
	water += vec3(0.17, 0.34, 0.28) * line * (0.26 + 0.74 * near);

	// Lanterns stretch down the canal in broken ribbons of gold and rose.
	float mirror = p.x + (wash.y - 0.5) * 86.0 + (ripple.g - 0.5) * 39.0 + (fleck.r - 0.5) * 11.0;
	float gold = abs(fract((mirror + 6.0) / 477.0) - 0.5) * 477.0;
	float rose = abs(fract((mirror + 151.0) / 602.0) - 0.5) * 602.0;
	float amber = smoothstep(0.38, 0.94, clock.y);
	float glint = smoothstep(0.39, 0.81, shine + 0.12 * (wash.x - 0.5));
	float flicker = (0.26 + 0.74 * near) * (0.12 + 0.88 * glint);
	water = mix(water, vec3(0.98, 0.34, 0.57), flicker * (1.0 - smoothstep(3.0, 33.0, rose)));
	water = mix(water, vec3(1.0, 0.751, 0.303), flicker * (1.0 - smoothstep(4.0, 39.0, gold)));
	water = mix(water, deep, smoothstep(30.0, 420.0, d));
	float opacity = 0.69 + smoothstep(6.0, 144.0, d) * 0.31;

	// A luminous crest and torn foam below it, separate from the reflections.
	float surf = 1.0 - smoothstep(0.0, 39.0, d);
	water = mix(water, vec3(0.19, 0.92, 0.827), surf * surf * (0.53 + 0.37 * wash.y));
	float foam = 1.0 - smoothstep(2.1, 4.4, abs(d) - 3.7 * (fleck.y - 0.5));
	foam = max(foam, smoothstep(0.61, 0.79, shine) * surf * (0.46 + chop.y));
	vec3 tip = mix(vec3(0.805, 1.0, 0.931), vec3(1.0, 0.79, 0.33),
			amber * smoothstep(0.43, 0.8, chop.w * 0.58 + wash.x * 0.42));
	water = mix(water, tip, foam);
	opacity = mix(opacity, 1.0, max(foam, surf * 0.79));
	return vec4(water, opacity * smoothstep(-5.2, -2.7, d + (fleck.x - 0.5) * 3.7));
}

// Two curved fans break apart as the displaced water falls back.
vec4 splash_fan(vec2 uv) {
	float age = clock.x - impact.z;
	vec4 spray = texture(grain, (uv * vec2(11.0, 6.0) + age * 9.0) / 64.0);
	float h = (0.71 - uv.y) / 1.71 + 0.16 * (spray.x - 0.5);
	float bend = 0.38 + h * (0.06 + 0.33 * h);
	float width = (0.45 - 0.47 * h) * (1.0 - age * 1.8);
	float edge = width - abs(abs(uv.x) - bend) + (spray.y - 0.5) * 0.14;
	float fade = smoothstep(-0.14, 0.07, h) * (1.0 - smoothstep(0.19, 0.41, age));
	float crest = 1.0 - smoothstep(0.005, 0.079, edge - spray.w * 0.04);
	vec3 tint = mix(vec3(0.10, 0.83, 0.79), vec3(0.86, 1.0, 0.94), crest);
	return vec4(tint, smoothstep(-0.03, 0.004, edge) * fade * (0.57 + 0.43 * crest));
}

void fragment() {
	if (UV.x < -1.5) {
		COLOR = canal(point);
	} else if (spray_kind > 0.5 && spray_kind < 1.5) {
		COLOR = splash_fan(UV);
	} else {
		float r = dot(UV, UV);
		float rim = smoothstep(0.07, 0.62, r);
		float pearl = 1.0 - smoothstep(0.03, 0.23, dot(UV + 0.33, UV + 0.33));
		vec3 tint = mix(vec3(0.16, 0.91, 0.88), vec3(0.89, 1.0, 0.94), max(pearl, rim));
		float opacity = alpha * (0.29 + 0.71 * max(rim, pearl));
		if (spray_kind > 1.5) {
			tint = mix(tint, vec3(0.8, 1.0, 0.97), 0.54);
			opacity = alpha;
		}
		COLOR = vec4(tint, opacity * (1.0 - smoothstep(0.63, 1.0, r)));
	}
}
