uniform float rain : hint_range(0.0, 1.0) = 0.0;

vec3 impact_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

// One impact per cell. The crown collapses first, leaving two widening
// wavefronts. Their radius and jitter fit within the cell even at full spread.
float impact(vec2 p, float t, float aa) {
	vec2 cell = floor(p);
	vec3 seed = impact_hash(vec3(cell, 13.0));
	float clock = t * (0.82 + seed.x * 0.47) + seed.y;
	float age = fract(clock);
	vec3 drop = impact_hash(vec3(cell, floor(clock)));
	vec2 d = fract(p) - 0.5 - (drop.xy - 0.5) * 0.35;
	// Vary the specular response around the ring as it crosses wave slopes.
	float dist = length(d);
	float sheen = 0.78 + 0.22 * sin(d.x * 17.0 + seed.y * 6.28 + d.y * 11.0);
	dist *= 1.0 + 0.035 * sin(d.x * 28.0 + seed.z * 6.28);
	float radius = 0.012 + (0.36 - 0.085 * age) * age;
	float w = 0.012 + aa;
	vec3 diff = abs(vec3(dist - radius) + vec3(0.0, w * 1.65, 0.073));
	vec3 rings = 1.0 - smoothstep(vec3(0.0), vec3(w * 1.3), diff);
	float slope = rings.x - rings.y * 0.75 + rings.z * 0.49 * smoothstep(0.27, 0.42, age);
	float splash = (1.0 - smoothstep(0.03, 0.11, dist)) * (1.0 - smoothstep(0.0, 0.15, age));
	float strength = smoothstep(0.0, 0.035, age) * (1.0 - smoothstep(0.13, 0.92, age));
	return (slope * 0.33 * sheen + splash * 0.75) * strength * (0.48 + seed.z * 0.52)
		* smoothstep(drop.z * 0.91, drop.z * 0.91 + 0.09, rain);
}

vec3 rain_on_water(vec3 col, vec2 uv, float horizon_y, float coverage, float t, float pixel_size) {
	if (rain <= 0.0 || coverage <= 0.0) { return col; }
	float depth = max(0.0, uv.y - horizon_y);
	float k = 0.29 + 1.64 * depth;
	vec2 plane = vec2((uv.x - 0.5) * 0.5625, -1.32) / k;
	float aa = min(0.057, pixel_size * 12.0 / (k * k));
	float rings = impact(plane * 14.0, t * 1.17, aa);
	rings += impact(plane * 22.0 + vec2(5.43, 3.19), t * 1.61, aa * 1.25) * 0.56;
	rings *= coverage * smoothstep(0.0, 0.11, depth) * (0.52 + 0.48 * rain);
	vec3 light = mix(vec3(0.92, 0.97, 1.0), vec3(0.45, 0.66, 0.87), night);
	return col + light * max(rings, 0.0) + col * min(rings, 0.0);
}
