shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float rain;
uniform float night;

vec3 lens_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

float cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(lens_hash(vec3(i, 2.0)).x, lens_hash(vec3(i + vec2(1,0), 2.0)).x, f.x),
		mix(lens_hash(vec3(i + vec2(0,1), 2.0)).x, lens_hash(vec3(i + vec2(1,1), 2.0)).x, f.x), f.y);
}

// A bead clings to the lens before slipping down and leaving smaller drops.
// xy holds the refraction vector, z the bright rim and shaded meniscus.
vec3 bead(vec2 pos, float t, float rate) {
	vec2 cell = floor(pos);
	vec3 seed = lens_hash(vec3(cell, 38.0));
	float clock = t * rate * (0.87 + seed.x * 0.31) + seed.y;
	float age = fract(clock);
	vec3 rnd = lens_hash(vec3(cell, floor(clock)));
	float activity = smoothstep(0.0, 0.045, age) * (1.0 - smoothstep(0.5, 0.80, age));
	activity *= smoothstep(rnd.z * 1.15, rnd.z * 1.15 + 0.22, rain);
	vec2 d = fract(pos) - vec2(0.13 + 0.74 * rnd.x, 0.13 + 0.39 * rnd.y);
	float slip = smoothstep(0.20, 0.76, age) * seed.z * 0.36;
	d.x += 0.015 * sin(d.y * 19.0 + seed.y * 6.28);
	d.y -= slip;
	float radius = 0.018 + 0.061 * pow(rnd.y, 2.0);
	float trail = 0.0;
	if (d.y < -radius && d.y > -slip) {
		vec2 tiny = vec2(d.x, fract((d.y + slip) * 22.0) / 22.0 - 0.023);
		trail = (1.0 - smoothstep(0.002, 0.014, length(tiny))) * 0.16;
	}
	d.y /= radius * (1.10 + 0.32 * seed.z);
	d.x /= radius;
	d.x *= 1.0 - 0.14 * d.y;
	float dist = length(d);
	float film = 1.0 - smoothstep(0.69, 1.02, dist);
	float rim = smoothstep(0.36, 0.74, dist) * (1.0 - smoothstep(0.74, 1.08, dist));
	float sparkle = 1.0 - smoothstep(0.0, 0.27, length(d - vec2(-0.31, -0.52)));
	return vec3(d * film * radius, sparkle * 0.54 + rim * (d.y * 0.32 - 0.11) + trail) * activity;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 pos = uv * vec2(aspect, 1.0);
	vec3 drops = bead(pos * 6.3, TIME, 0.21);
	drops += bead(pos * 12.5 + 2.71, TIME, 0.36) * vec3(0.48, 0.48, 0.65);
	// Leave the casting area clear enough to see the float.
	drops *= mix(0.24, 1.0, smoothstep(0.08, 0.27, length(pos - vec2(aspect * 0.5, 0.57))));
	vec2 offset = drops.xy * vec2(1.0 / aspect, 1.0) * 0.32;
	vec3 col = texture(scene, uv - offset).rgb;
	vec2 wind = pos * vec2(5.5, 8.0) + vec2(TIME * 0.025, 0.0);
	float clouds = cloud_noise(wind) * 0.68 + cloud_noise(wind * 2.7) * 0.32;
	float sky = 1.0 - smoothstep(0.12, 0.53, uv.y);
	float haze = 1.0 - smoothstep(0.0, 0.20, abs(uv.y - 0.46));
	float value = dot(col, vec3(0.22, 0.68, 0.10));
	vec3 storm = mix(col, vec3(value), 0.39 + 0.26 * sky);
	storm *= mix(vec3(0.66, 0.75, 0.84), vec3(0.75, 0.84, 0.97), night);
	float veil = 0.05 + haze * 0.19 + sky * (0.20 + 0.38 * clouds);
	storm = mix(storm, mix(vec3(0.39, 0.48, 0.57), vec3(0.085, 0.15, 0.23), night), veil);
	storm += (clouds - 0.5) * sky * mix(0.15, 0.08, night);
	col = mix(col, storm, rain);
	col *= 1.0 + min(drops.z, 0.0) * 0.92;
	col += max(drops.z, 0.0) * vec3(0.80, 0.92, 1.0) * (1.0 - 0.48 * night);
	COLOR = vec4(col, 1.0);
}
