// Projected water plane in the original illustration's pixel coordinates.
float perspective(vec2 p) {
	return max((p.y - 604.0) / 800.0, 0.15);
}

vec2 on_water(vec2 p) {
	return vec2(p.x - 515.0, -1350.0) / perspective(p);
}

// Height and two surface slopes. Floating plants sample the same swell as
// the water at their own stems, so neighbouring pads move together.
vec3 swell_at(vec2 q, float t) {
	vec3 phase = vec3(dot(q, vec2(0.010, 0.029)) - 1.57 * t,
		dot(q, vec2(-0.018, 0.036)) - 1.94 * t,
		dot(q, vec2(-0.027, -0.019)) - 1.19 * t);
	vec3 slopes = cos(phase);
	return vec3(dot(sin(phase), vec3(0.63, 0.32, 0.21)),
		dot(slopes, vec3(0.22, -0.24, -0.15)),
		dot(slopes, vec3(0.61, 0.34, -0.16)));
}
