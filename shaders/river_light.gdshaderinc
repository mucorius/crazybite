uniform float night : hint_range(0.0, 1.0) = 0.0;

// Banks enter shadow before the last light disappears from the sky.
vec3 moonlit(vec3 c) {
	if (night <= 0.0) { return c; }
	float value = dot(c, vec3(0.23, 0.65, 0.12));
	vec3 shade = c * vec3(0.14, 0.30, 0.47) + value * vec3(0.055, 0.14, 0.29);
	shade += vec3(0.20, 0.22, 0.24) * smoothstep(0.44, 1.0, value);
	float bank_darkness = night * (1.0 + 0.56 * (1.0 - night));
	return mix(c, shade, bank_darkness);
}
