shader_type canvas_item;
#include "res://shaders/river_twilight.gdshaderinc"
#include "res://shaders/rain_water.gdshaderinc"

uniform sampler2D low_sun : source_color, filter_linear, repeat_disable;
uniform sampler2D water_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D caustics : filter_linear_mipmap, repeat_enable;
uniform float daylight_weight = 0.0;
uniform bool motion = true;

// Curved lip of the beach in the common 941 x 1672 illustration coordinates.
float beach(float x) {
	return 1563.0 - 0.176 * x - 12.0 * smoothstep(143.0, 248.0, x)
		+ 16.0 * smoothstep(274.0, 504.0, x) - 33.0 * smoothstep(531.0, 735.0, x)
		- 10.0 * smoothstep(744.0, 844.0, x);
}

vec3 lake_color(sampler2D midday, vec2 uv) {
	if (daylight_weight >= 1.0) { return texture(midday, uv).rgb; }
	vec3 low = landscape(low_sun, uv, 0.466);
	if (daylight_weight <= 0.0) { return low; }
	return mix(low, texture(midday, uv).rgb, daylight_weight);
}

// Three shallow-angle wave trains moving towards the sand and across one
// another. Projecting on the lake plane compresses the ripples in the distance.
vec3 swell(vec2 q, float t) {
	vec3 phase = vec3(dot(q, vec2(0.005, 0.022)) - t * 1.35,
		dot(q, vec2(-0.013, 0.034)) - t * 1.81,
		dot(q, vec2(0.026, 0.054)) - t * 2.26);
	vec3 slope = cos(phase);
	return vec3(dot(sin(phase), vec3(0.68, 0.29, 0.13)),
		dot(slope, vec3(0.15, -0.17, 0.13)), dot(slope, vec3(0.58, 0.31, 0.17)));
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 sample_uv = UV;
	vec3 shine = vec3(0.0);
	float wet_sand = 0.0;
	float t = TIME;
	float distance_to_beach = beach(p.x) - p.y;
	if (motion && p.y > 785.0 && distance_to_beach > -32.0) {
		float k = (p.y - 663.0) / 850.0;
		vec2 q = vec2(p.x - 470.0, -1600.0) / k;
		vec3 wave = swell(q, t);
		vec2 small = texture(water_normal, q / 1120.0 - t * vec2(0.008, 0.020)).rg - 0.5;
		vec2 fine = texture(water_normal, q / 621.0 + t * vec2(0.011, -0.018) + small * 0.015).rg - 0.5;
		vec2 n = wave.yz * 0.39 + small * 0.64 + fine * 0.31;
		float wet = smoothstep(785.0, 800.0, p.y) * smoothstep(7.0, 45.0, distance_to_beach);
		float shallow = 1.0 - smoothstep(53.0, 309.0, distance_to_beach);
		vec2 offset = vec2(6.5 * n.x, 10.0 * n.y + wave.x * 2.4) * k * wet;
		offset *= 1.0 - shallow * 0.58;

		// Swash arrives at different times along the beach, then drains away.
		// Keep the dry sand fixed and leave a brief dark band behind the lip.
		if (distance_to_beach < 95.0) {
			float phase = 1.35 * t - 0.004 * p.x + 0.55 * sin(p.x * 0.012 - t * 0.52);
			float runup = 9.0 * sin(phase) + 3.2 * sin(1.81 * t + p.x * 0.013)
				+ 1.6 * sin(t * 2.26 - p.x * 0.026);
			float lip = distance_to_beach + runup;
			float wash = smoothstep(-32.0, -10.0, distance_to_beach) * (1.0 - smoothstep(12.0, 95.0, distance_to_beach));
			offset.y -= wash * (runup + 2.4 * fine.x);
			wet_sand = smoothstep(-21.0, -10.0, distance_to_beach) * (1.0 - smoothstep(-7.0, 1.0, lip));
			float lace = 1.0 - smoothstep(0.0, 5.0, abs(lip - 2.0 + small.y * 5.0));
			shine += vec3(1.0, 0.96, 0.9) * lace * smoothstep(0.03, 0.35, fine.x + small.y) * 0.23;
		}
		sample_uv = clamp(UV + offset * TEXTURE_PIXEL_SIZE, vec2(0.0), vec2(1.0));

		float path = 1.0 - smoothstep(12.0, 68.0 + 105.0 * k, abs(p.x - 464.0));
		float crest = smoothstep(0.32, 0.65, n.y - abs(n.x) * 0.49);
		vec3 tint = mix(vec3(1.0, 0.82, 0.59), vec3(0.77, 0.92, 1.0), max(night, daylight_weight));
		shine += wet * (tint * crest * (0.058 + 0.26 * path) + vec3(0.73, 0.87, 0.95) * n.y * 0.075);
		if (shallow > 0.0) {
			vec2 bed = q / 960.0 + n * 0.024;
			float focus = texture(caustics, bed + vec2(0.0, -0.009 * t)).r;
			shine += vec3(1.0, 0.93, 0.67) * focus * shallow * wet * (0.033 + 0.075 * daylight_weight);
		}
	}
	vec3 col = lake_color(TEXTURE, sample_uv);
	if (motion && p.y > 752.0 && p.y < 808.0) {
		// Narrow banks of mist in the two gaps between the wooded islands.
		float channel = smoothstep(243.0, 313.0, p.x) * (1.0 - smoothstep(458.0, 553.0, p.x))
			+ smoothstep(661.0, 710.0, p.x) * (1.0 - smoothstep(762.0, 827.0, p.x));
		float wisps = texture(water_normal, vec2(p.x - t * 4.1, p.y * 3.0) / 1100.0).r;
		float veil = 1.0 - smoothstep(0.0, 22.0, abs(p.y - 774.0 + 12.0 * (wisps - 0.5)));
		col = mix(col, mix(vec3(0.97, 0.90, 0.87), vec3(0.39, 0.54, 0.73), night),
			channel * veil * wisps * (0.29 - 0.21 * daylight_weight));
	}
	col = rain_on_water(col, UV, 0.468, smoothstep(17.0, 35.0, distance_to_beach), TIME, SCREEN_PIXEL_SIZE.y);
	COLOR = vec4(col * (1.0 - 0.12 * wet_sand) + shine, 1.0);
}
