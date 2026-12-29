shader_type canvas_item;

// Soft drifting clouds/mist around the map edges + subtle atmospheric vignette
uniform float mist_strength : hint_range(0.0, 1.0) = 0.28;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 4; i++) {
		v += amp * noise2(p);
		p *= 2.07;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.018;

	// Edge weight: wisps mostly near left, right, top & bottom borders (keeps center crystal clear)
	vec2 centered = (uv - 0.5) * 2.0;
	float edge_dist = length(centered * vec2(1.05, 0.92));
	float edge_mask = smoothstep(0.42, 1.18, edge_dist);

	float n1 = fbm(uv * vec2(3.6, 5.2) + vec2(t * 1.4, -t * 0.45));
	float n2 = fbm(uv * vec2(6.4, 9.0) - vec2(t * 0.9, t * 0.65));
	float cloud = smoothstep(0.44, 0.84, n1 * 0.65 + n2 * 0.35);

	float mist_a = cloud * edge_mask * mist_strength;
	float vig = smoothstep(0.58, 1.38, edge_dist) * vignette_strength;

	// Blend soft pale mist with deep slate vignette
	vec3 mist_col = vec3(0.76, 0.83, 0.86);
	vec3 vig_col = vec3(0.03, 0.06, 0.09);
	float out_a = clamp(mist_a + vig * (1.0 - mist_a * 0.6), 0.0, 0.72);
	vec3 out_col = mix(vig_col, mist_col, clamp(mist_a / max(out_a, 0.001), 0.0, 1.0));

	COLOR = vec4(out_col, out_a);
}
