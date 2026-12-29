shader_type canvas_item;
#include "res://shaders/river_twilight.gdshaderinc"
#include "res://shaders/rain_water.gdshaderinc"
#include "res://shaders/dnipro_waves.gdshaderinc"

uniform sampler2D water_normal : filter_linear_mipmap, repeat_enable;
uniform float motion = 1.0;

// Trace the willow point, island and shallow crescent. Refraction fades
// out before reaching the rocks or the dry edges of the illustration.
float water(vec2 p) {
	float willow = 816.0 - 0.051 * p.x;
	float far_y = mix(willow, 748.0, smoothstep(356.0, 376.0, p.x));
	far_y += 14.0 * smoothstep(466.0, 524.0, p.x) - 13.0 * smoothstep(738.0, 791.0, p.x)
		+ 9.0 * smoothstep(800.0, 851.0, p.x);
	float near_y = 1503.0 - 63.0 * smoothstep(180.0, 450.0, abs(p.x - 487.0));
	near_y -= 21.0 * (1.0 - smoothstep(0.0, 62.0, abs(p.x - 284.0)));
	return smoothstep(far_y, far_y + 12.0, p.y) * (1.0 - smoothstep(near_y - 32.0, near_y, p.y));
}

float hash21(vec2 cell) {
	vec3 v = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash21(i), hash21(i + vec2(1,0)), f.x),
		mix(hash21(i + vec2(0,1)), hash21(i + vec2(1,1)), f.x), f.y);
}

float mist(vec2 p, float t) {
	float billow = noise2d((p - vec2(t * 5.0, 0.0)) / vec2(124.0, 39.0));
	float ribbon = noise2d((p - vec2(t * 8.5, -0.6 * t)) / vec2(65.0, 16.0));
	float h = p.y - 741.0 + (billow - 0.5) * 23.0;
	float channel = smoothstep(245.0, 328.0, p.x) * (1.0 - smoothstep(459.0, 552.0, p.x))
		+ smoothstep(708.0, 821.0, p.x);
	float veil = (1.0 - smoothstep(0.0, 56.0, abs(h))) * (0.08 + 0.23 * billow);
	float low = (1.0 - smoothstep(0.0, 19.0, abs(h - 11.0))) * ribbon * 0.22;
	return channel * (veil + low);
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	const float horizon = 0.445;
	vec4 base = vec4(landscape(TEXTURE, UV, horizon), 1.0);
	float t = TIME * motion;
	float wet = water(p);
	if (wet > 0.0 && motion > 0.0) {
		vec2 q = on_water(p);
		float k = perspective(p);
		vec3 wave = swell_at(q, t);
		vec2 a = texture(water_normal, q / 1520.0 + t * vec2(-0.009, -0.016)).rg - 0.5;
		vec2 b = texture(water_normal, q / 869.0 + t * vec2(0.015, -0.012) + a * 0.012).rg - 0.5;
		vec2 n = wave.yz * 0.36 + a * 0.54 + b * 0.29;
		float shallows = smoothstep(1250.0, 1490.0, p.y);
		vec2 d = vec2(n.x * 5.0, n.y * 7.0 + wave.x * 1.4) * k * (1.0 - 0.55 * shallows);
		vec3 col = landscape(TEXTURE, clamp(UV + d * TEXTURE_PIXEL_SIZE * wet, vec2(0.0), vec2(1.0)), horizon);
		float sunrise = 1.0 - smoothstep(20.0, 327.0, abs(p.x - 630.0));
		float crest = smoothstep(0.27, 0.60, n.y - abs(n.x) * 0.35);
		col += vec3(0.83, 0.89, 0.97) * n.y * 0.058;
		col += mix(vec3(1.0, 0.83, 0.67), vec3(0.47, 0.68, 0.91), night) * crest * (0.032 + 0.073 * sunrise);
		col = rain_on_water(col, UV, horizon, wet, TIME, SCREEN_PIXEL_SIZE.y);
		base.rgb = mix(base.rgb, col, wet);
	}
	if (p.y > 670.0 && p.y < 811.0 && motion > 0.0) {
		base.rgb = mix(base.rgb, mix(vec3(0.95, 0.88, 0.84), vec3(0.25, 0.39, 0.59), night), mist(p, t));
	}
	COLOR = base;
}
