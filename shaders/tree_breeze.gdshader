shader_type canvas_item;
#include "res://shaders/river_light.gdshaderinc"

uniform float wind = 1.0;
varying float leaf_light;

// Smooth irregular gusts, delayed along the length of a limb.
float breeze(float t) {
	return 0.32 + 0.68 * smoothstep(-0.65, 0.95,
		0.72 * sin(t * 0.97) + 0.44 * sin(t * 1.57 + 0.8) + 0.29 * sin(t * 0.41));
}

void vertex() {
	VERTEX.y = -VERTEX.y;
	float reach = smoothstep(0.09, 0.61, UV.x);
	float lower = smoothstep(0.227, 0.277, UV.y);
	float t = TIME - UV.x * 0.46 - lower * 0.36;
	float gust = breeze(t);
	float upper_swing = 0.011 * sin(t * 1.54) + 0.004 * sin(t * 2.83);
	float lower_swing = 0.014 * sin(t * 1.86 + 0.35) + 0.005 * sin(t * 3.17);
	float angle = (mix(upper_swing, lower_swing, lower) * gust + 0.006 * (gust - 0.5)) * reach * wind;
	vec2 joint = vec2(-0.42, mix(-0.28, -0.10, lower)) * vec2(305.0, 694.0);
	vec2 arm = VERTEX - joint;
	VERTEX = joint + mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * arm;

	// Local motion within each spray. Each tip feels the same gust but with
	// different spring and damping, leaving the rigid fork and trunk still.
	float leaf = smoothstep(0.10, 0.56, UV.x) * (1.0 - smoothstep(0.42, 0.49, UV.y));
	float cluster = sin(UV.x * 22.0 + UV.y * 17.0) + 0.7 * cos(UV.y * 52.0 - UV.x * 10.0);
	float phase = t * 3.7 + 1.9 * cluster;
	float flutter = sin(t * 6.4 + 3.2 * cluster) * 0.35 + sin(phase);
	float flex = leaf * wind * breeze(t - 0.19);
	VERTEX += vec2(flutter, 0.64 * cos(phase + 0.45)) * flex;
	leaf_light = flex * flutter;
}

void fragment() {
	// Sunlit groups turn slightly toward and away from the sky.
	float green = smoothstep(0.0, 0.085, COLOR.g - COLOR.r * 0.8);
	COLOR.rgb *= 1.0 + 0.065 * leaf_light * green;
	COLOR.rgb = moonlit(COLOR.rgb);
}
