shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://shaders/map_dim_cutout.gdshaderinc"

uniform sampler2D detail : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 detail_rect;
uniform float detail_alpha = 0.0;
uniform bool atmosphere = true;

// Soft drifting clouds/mist around the map edges + subtle atmospheric vignette
uniform float mist_strength : hint_range(0.0, 1.0) = 0.28;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;

// Four octaves packed by tools/bake_menu_noise.gd, seamless in both axes.
uniform sampler2D mist_lut : filter_linear, repeat_enable;
float fbm(vec2 p) {
	return texture(mist_lut, p / 16.0).r;
}

vec3 mist(vec3 base, vec2 uv, float t) {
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

	return mix(base, out_col, out_a);
}

// Both atlas textures are opaque. Read one level in steady state, cross-fade
// only during zoom, then tint in place instead of blending full-screen layers.
void fragment() {
	vec2 duv = (UV - detail_rect.xy) / detail_rect.zw;
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	bool inside = all(greaterThanEqual(duv, vec2(0.0))) && all(lessThanEqual(duv, vec2(1.0)));
	float weight = inside ? detail_alpha : 0.0;
	vec3 base = vec3(0.0);
	if (weight < 1.0) {
		base = textureGrad(TEXTURE, UV, dx, dy).rgb;
	}
	if (weight > 0.0) {
		vec3 region = textureGrad(detail, duv, dx / detail_rect.zw, dy / detail_rect.zw).rgb;
		base = mix(base, region, weight);
	}
	base = dim_map(base, UV);
	if (atmosphere) {
		base = mist(base, SCREEN_UV, TIME * 0.018);
	}
	COLOR = vec4(base, 1.0);
}
