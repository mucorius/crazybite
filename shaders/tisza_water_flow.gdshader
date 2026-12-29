shader_type canvas_item;
#include "res://shaders/river_twilight.gdshaderinc"
#include "res://shaders/rain_water.gdshaderinc"

uniform sampler2D current_field : filter_linear, repeat_disable;
uniform sampler2D water_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D breakup : filter_linear_mipmap, repeat_enable;
uniform sampler2D water_mask : filter_linear, repeat_disable;
uniform sampler2D wood : source_color, filter_linear, repeat_disable;
uniform float water_strength = 1.0;
uniform float flow_speed = 1.0;
const vec2 SIZE = vec2(450.0, 800.0);

// Field covers only the lower half of the illustration.
vec4 current_at(vec2 p) {
	return texture(current_field, (p - vec2(0.0, 400.0)) / vec2(450.0, 400.0));
}

// Trace along a curved path in canvas space before projecting onto the water.
// At the shoreline stay on the last valid tangent, never sample dry terrain.
vec2 backtrace(vec2 p, vec2 v, float dt) {
	vec2 mid = current_at(p - v * (0.5 * dt)).xy;
	return p - mix(v, mid, smoothstep(0.3, 1.5, length(mid))) * dt;
}

// Project the horizontal water plane about the distant bend. At the bottom
// edge the lateral size and longitudinal spacing match the original ripples.
float wave_scale(float y) {
	return max(y - 240.0, 1.0) / (SIZE.y - 240.0);
}

vec2 wave_uv(vec2 p) {
	float k = wave_scale(p.y);
	float x = 145.0 + (p.x - 145.0) / k;
	float z = SIZE.y - 346.0;
	float y = log(z) + (p.y - SIZE.y) / (z * k);
	return vec2(x / 535.0, y * 1.31);
}

vec2 foam_uv(vec2 p) {
	return vec2(p.x / 535.0, log(max(p.y - 346.0, 30.0)) * 1.31);
}

// Two overlapping parcels keep the horizon and bank reflections in place.
// Each parcel carries all ripple sizes, with a little relative phase drift.
vec2 ripples(vec2 uv, float age) {
	vec2 a = texture(water_normal, uv + vec2(0.001, 0.002) * age).rg - 0.5;
	vec2 b = texture(water_normal, uv * 2.13 + a * 0.022 - vec2(0.004, 0.003) * age).rg - 0.5;
	vec2 c = texture(water_normal, uv * 4.08 + b * 0.016 + vec2(0.006, -0.003) * age).rg - 0.5;
	return a * 1.04 + b * 0.70 + c * 0.26;
}

float foam_patch(vec2 uv) {
	float gaps = texture(breakup, uv).r;
	float bubbles = texture(breakup, uv * vec2(3.9, 2.6) + 0.38).r;
	return smoothstep(0.42, 0.94, gaps) * (0.21 + 0.79 * bubbles);
}

// Low drifting mist, confined to the distant bend behind the foreground sprites.
float mist_hash(vec2 cell) {
	vec3 v = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float mist_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(mist_hash(cell), mist_hash(cell + vec2(1, 0)), f.x),
		mix(mist_hash(cell + vec2(0, 1)), mist_hash(cell + vec2(1, 1)), f.x), f.y);
}

float mist(vec2 p, float t) {
	float broad = mist_noise((p - vec2(t * 3.2, 0.0)) / vec2(71.0, 24.0));
	float wisp = mist_noise((p - vec2(t * 5.3, -t * 0.6)) / vec2(32.0, 9.0));
	float edge = 1.0 - smoothstep(128.0, 302.0, p.x);
	float height = p.y - (401.0 + 0.08 * (p.x - 125.0)) + 12.0 * (broad - 0.5);
	float veil = 1.0 - smoothstep(0.0, 36.0, abs(height));
	float ribbon = 1.0 - smoothstep(0.0, 13.0, abs(height - 9.0 + 5.0 * wisp));
	return edge * (veil * (0.055 + 0.13 * broad) + ribbon * 0.12 * wisp);
}

void fragment() {
	vec2 p = UV * SIZE;
	vec2 mask = texture(water_mask, UV).rg;
	const float horizon = 0.50;
	vec4 base = vec4(landscape(TEXTURE, UV, horizon), 1.0);
	if (mask.r > 0.005) {
		float depth = max(p.y - 393.0, 12.0);
		float near_f = smoothstep(0.0, 300.0, depth);
		vec4 flow = current_at(p);
		float t = TIME * flow_speed;
		float bank = 1.0 - smoothstep(0.01, 0.20, min(flow.z, 1.0 - flow.z));
		float shallows = mask.g * smoothstep(525.0, 740.0, p.y);
		// The parcel lifetime must also cover the slower motion in the distance.
		float phase = t / 5.2;
		vec2 age = (fract(phase + vec2(0.0, 0.5)) - 0.5) * 5.2;
		vec2 a = backtrace(p, flow.xy, age.x);
		vec2 b = backtrace(p, flow.xy, age.y);
		vec2 seed_a = floor(phase) * vec2(0.37, 0.23);
		vec2 seed_b = floor(phase + 0.5) * vec2(0.37, 0.23) + 0.5;
		float blend = smoothstep(0.0, 2.6, abs(age.x));
		vec2 n = mix(ripples(wave_uv(a) + seed_a, age.x), ripples(wave_uv(b) + seed_b, age.y), blend);
		n *= inversesqrt(1.0 - 2.0 * blend * (1.0 - blend));
		float scale = mix(0.63, 1.0, smoothstep(12.0, 105.0, depth));
		n *= scale * water_strength * (1.0 - 0.20 * bank - 0.09 * shallows);
		vec2 shifted = p + n * vec2(2.7, 2.0) * (0.62 + near_f) * wave_scale(p.y) * mask.r;
		shifted = mix(p, shifted, texture(water_mask, shifted / SIZE).r);
		vec3 col = landscape(TEXTURE, clamp(shifted / SIZE, vec2(0.0), vec2(1.0)), horizon);
		float exposed = smoothstep(0.12, 0.88, mask.r);
		vec2 branch = (shifted - vec2(237.0, 625.0)) / vec2(218.0, 79.0);
		if (all(greaterThanEqual(branch, vec2(0.0))) && all(lessThanEqual(branch, vec2(1.0)))) {
			vec4 bark = texture(wood, branch);
			exposed *= 1.0 - bark.a;
			col = mix(col, moonlit(bark.rgb), bark.a * 0.75);
		}
		col = mix(col, mix(vec3(0.195, 0.235, 0.183), vec3(0.039, 0.098, 0.147), night), mask.g * 0.47);
		float gold = 1.0 - smoothstep(15.0, 108.0, abs(p.x - 142.0));
		float glint = smoothstep(0.23, 0.52, n.y - abs(n.x) * 0.32);
		col += mix(vec3(1.0, 0.88, 0.68), vec3(0.49, 0.67, 0.91), night) * glint * (0.065 + 0.12 * gold);
		col += vec3(0.64, 0.77, 0.82) * n.y * mix(0.14, 0.070, night);
		// Elongated surface seams travel by elapsed time on the same streamline.
		// Short-lived froth forms in shear zones and breaks up over the shoal.
		vec2 stream = vec2((flow.w - t) / 32.0, flow.z * 1.65);
		// Fade subpixel strands where perspective compresses the lanes.
		float resolved = 1.0 - smoothstep(0.025, 0.080, length(fwidth(stream)));
		float threads = foam_patch(stream + n * 0.008) * resolved;
		float flecks = mix(foam_patch(foam_uv(a) + seed_a + n * 0.008), foam_patch(foam_uv(b) + seed_b + n * 0.008), blend);
		float shear = smoothstep(0.10, 0.38, abs(n.y) + abs(n.x) * 0.45);
		float coverage = (threads * (0.15 + 0.08 * bank) + flecks * (0.09 + 0.34 * shear + 0.09 * shallows));
		col = mix(col, mix(vec3(0.91, 0.94, 0.89), vec3(0.34, 0.49, 0.65), night), coverage * scale * water_strength);
		// Exclude the exposed stones which break the surface at the near bank.
		if (rain > 0.0 && p.y > 700.0) {
			float rock = min(length((p - vec2(198.0, 730.0)) / vec2(15.0, 8.0)),
				length((p - vec2(248.0, 747.0)) / vec2(15.0, 8.0)));
			rock = min(rock, length((p - vec2(163.0, 718.0)) / vec2(11.0, 6.0)));
			exposed *= smoothstep(0.86, 1.14, rock);
		}
		col = rain_on_water(col, UV, horizon, exposed, TIME, SCREEN_PIXEL_SIZE.y);
		base.rgb = mix(base.rgb, col, mask.r);
	}
	if (p.x < 302.0 && p.y > 348.0 && p.y < 460.0 && water_strength > 0.0) {
		base.rgb = mix(base.rgb, mix(vec3(0.89, 0.91, 0.90), vec3(0.24, 0.39, 0.56), night), mist(p, TIME) * water_strength);
	}
	COLOR = base;
}
