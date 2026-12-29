shader_type canvas_item;

uniform float water_strength : hint_range(0.0, 0.005) = 0.0014;
uniform float fire_flicker_strength : hint_range(0.0, 1.0) = 0.24;
uniform float lantern_glow_strength : hint_range(0.0, 1.0) = 0.12;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.46;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Fast 2-octave FBM tuned for mobile GPUs (smooth 60-120 FPS)
float fbm2(vec2 p) {
	float v = 0.62 * noise(p);
	v += 0.38 * noise(p * 2.07 + vec2(13.1, 7.7));
	return v;
}

float soft_ellipse(vec2 uv, vec2 center, vec2 radius) {
	vec2 d = (uv - center) / radius;
	float dist = dot(d, d);
	return 1.0 - smoothstep(0.35, 1.0, dist);
}

void fragment() {
	vec2 uv = UV;
	vec4 col = texture(TEXTURE, uv);

	// Only run dynamic effects in the active middle band (skips ~55% of mobile GPU pixels!)
	if (uv.y >= 0.40 && uv.y <= 0.855) {
		float t = TIME;
		vec4 base_col = col;
		vec2 sample_uv = uv;
		float water_mask = 0.0;
		float shore_water = 0.0;

		// 1. Water ripples (strictly inside water band y: 0.465..0.85, zero rock/shore wobble)
		if (water_strength > 0.0001 && uv.y >= 0.465 && uv.y <= 0.85 && uv.x >= 0.28) {
			float upper_lake = smoothstep(0.47, 0.495, uv.y) * (1.0 - smoothstep(0.545, 0.58, uv.y))
				* smoothstep(0.30, 0.40, uv.x);
			float mid_right_water = smoothstep(0.54, 0.565, uv.y) * (1.0 - smoothstep(0.59, 0.62, uv.y))
				* smoothstep(0.70, 0.78, uv.x);

			float diag_shore = smoothstep(0.47 + max(0.0, uv.y - 0.72) * 1.15, 0.56 + max(0.0, uv.y - 0.72) * 1.15, uv.x);
			float lower_cove = smoothstep(0.715, 0.745, uv.y) * (1.0 - smoothstep(0.815, 0.845, uv.y))
				* diag_shore * (1.0 - smoothstep(0.88, 0.95, uv.x));

			float boat_mask = soft_ellipse(uv, vec2(0.73, 0.655), vec2(0.24, 0.085));
			float dock_mask = soft_ellipse(uv, vec2(0.56, 0.59), vec2(0.17, 0.045));
			float cove_rock_mask = soft_ellipse(uv, vec2(0.80, 0.805), vec2(0.07, 0.045));
			float cool_water_guard = 1.0 - smoothstep(0.05, 0.16, base_col.r - base_col.b);

			float open_water = clamp(max(upper_lake, mid_right_water) - boat_mask - dock_mask, 0.0, 1.0);
			shore_water = clamp(lower_cove - boat_mask - dock_mask - cove_rock_mask, 0.0, 1.0) * cool_water_guard;
			water_mask = max(open_water, shore_water);

			if (water_mask > 0.001) {
				float w1 = sin(uv.y * 145.0 - t * 2.1 + uv.x * 16.0);
				float w2 = sin(uv.y * 230.0 + t * 1.4 - uv.x * 28.0);
				float shore_roll = sin(uv.y * 115.0 - t * 1.85 + uv.x * 14.0);
				float wave = (w1 * 0.62 + w2 * 0.30 + shore_roll * 0.18 * shore_water);
				float amp = water_strength * (1.0 + 0.22 * shore_water);
				sample_uv.x += wave * amp * water_mask;
				sample_uv.y += cos(uv.y * 110.0 - t * 1.6) * (amp * 0.32) * water_mask;
			}
		}

		// 2. Campfire flame distortion + heat haze (ONLY runs on tiny campfire rect ~1.5% of pixels!)
		float flame_region = 0.0;
		float height_t = 0.0;
		bool in_fire_box = (fire_flicker_strength > 0.001 && uv.x >= 0.22 && uv.x <= 0.52 && uv.y >= 0.565 && uv.y <= 0.745);
		if (in_fire_box) {
			float is_flame_color = smoothstep(0.32, 0.75, base_col.r) * smoothstep(0.12, 0.52, base_col.r - base_col.b);
			flame_region = soft_ellipse(uv, vec2(0.368, 0.646), vec2(0.048, 0.036));
			float flame_weight = flame_region * is_flame_color;
			height_t = clamp((0.672 - uv.y) / 0.052, 0.0, 1.0);

			if (flame_weight > 0.001) {
				float up_turb = fbm2(vec2(uv.x * 36.0, uv.y * 26.0 + t * 3.8)) - 0.5;
				float fine_lick = noise(vec2(uv.x * 78.0 - t * 0.9, uv.y * 54.0 + t * 6.8)) - 0.5;
				float sway = (up_turb * 0.0046 + fine_lick * 0.0022) * (0.20 + 0.95 * height_t * height_t);
				float lift = (up_turb * 0.0032 + fine_lick * 0.0012) * height_t;
				sample_uv.x += sway * flame_weight;
				sample_uv.y += lift * flame_weight;
			} else {
				float haze_region = soft_ellipse(uv, vec2(0.368, 0.602), vec2(0.042, 0.034));
				if (haze_region > 0.001) {
					float haze_n = noise(vec2(uv.x * 65.0, uv.y * 45.0 + t * 4.5)) - 0.5;
					sample_uv.x += haze_n * 0.0011 * haze_region;
					sample_uv.y += haze_n * 0.0006 * haze_region;
				}
			}
		}

		if (sample_uv != uv) {
			col = texture(TEXTURE, sample_uv);
		}

		// Water surface highlights
		if (water_mask > 0.001) {
			float shimmer = sin(uv.y * 190.0 - t * 2.4 + sin(uv.x * 25.0 + t * 0.7)) * 0.5 + 0.5;
			float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
			col.rgb += vec3(0.16, 0.14, 0.12) * shimmer * smoothstep(0.25, 0.75, lum) * water_mask * 0.18;

			if (shore_water > 0.001) {
				float lap = pow(sin(uv.y * 118.0 - t * 2.0 + sin(uv.x * 14.0 - t * 0.6)) * 0.5 + 0.5, 3.0);
				float edge_focus = smoothstep(0.66, 0.48, uv.x) * 0.65 + 0.35;
				col.rgb += vec3(0.20, 0.22, 0.26) * lap * shore_water * edge_focus * 0.14;
			}
		}

		// 3. Drifting lakeside mist (ONLY runs inside narrow mist band y: 0.405..0.535)
		if (mist_strength > 0.001 && uv.y >= 0.405 && uv.y <= 0.535) {
			float mist_v = smoothstep(0.405, 0.452, uv.y) * (1.0 - smoothstep(0.478, 0.535, uv.y));
			float mist_h = smoothstep(0.02, 0.22, uv.x) * (1.0 - smoothstep(0.82, 0.99, uv.x));
			float mist_zone = mist_v * (0.45 + 0.55 * mist_h);
			if (mist_zone > 0.002) {
				float wisp_a = fbm2(vec2(uv.x * 5.2 - t * 0.115, uv.y * 19.0 + t * 0.028));
				float wisp_b = fbm2(vec2(uv.x * 9.5 - t * 0.055 + wisp_a * 1.15, uv.y * 28.0 - t * 0.018));
				float fog_density = smoothstep(0.34, 0.72, wisp_a * 0.60 + wisp_b * 0.40);
				float center_warm = exp(-pow((uv.x - 0.50) * 2.8, 2.0));
				vec3 mist_col = mix(vec3(0.72, 0.81, 0.90), vec3(0.86, 0.80, 0.80), center_warm * 0.55);
				col.rgb = mix(col.rgb, mist_col, fog_density * mist_zone * mist_strength);
			}
		}

		// 4. Campfire glow & shadow-preserving rock firelight (localized to fire box)
		if (in_fire_box) {
			float fire_energy = 0.65
				+ 0.24 * noise(vec2(t * 2.9, 1.3))
				+ 0.14 * noise(vec2(t * 7.6, 4.9))
				+ 0.07 * noise(vec2(t * 16.5, 8.2));
			float delta_e = (fire_energy - 0.76);

			float post_flame_col = smoothstep(0.30, 0.78, col.r) * smoothstep(0.10, 0.50, col.r - col.b);
			float flame_intensity = flame_region * post_flame_col;
			if (flame_intensity > 0.001) {
				float local_flame_wave = fbm2(vec2(uv.x * 42.0, uv.y * 34.0 + t * 4.6));
				vec3 temp_tint = mix(vec3(1.0, 0.88, 0.45), vec3(1.0, 0.40, 0.06), clamp(height_t * 1.15, 0.0, 1.0));
				float pulse = (local_flame_wave - 0.42) * 0.75 + delta_e * 1.3;
				col.rgb += temp_tint * flame_intensity * pulse * fire_flicker_strength * 1.65;
			}

			float coal_bed = soft_ellipse(uv, vec2(0.368, 0.666), vec2(0.036, 0.014));
			if (coal_bed > 0.001) {
				float coal_breath = sin(t * 1.8) * 0.5 + 0.5;
				col.rgb += vec3(0.95, 0.28, 0.04) * coal_bed * (0.15 + 0.25 * coal_breath) * fire_flicker_strength;
			}

			vec2 spill_d = (uv - vec2(0.368, 0.668)) * vec2(0.68, 2.20);
			float spill_falloff = exp(-dot(spill_d, spill_d) * 9.5) * (1.0 - flame_intensity * 0.7);
			if (spill_falloff > 0.002) {
				float surface_lit = smoothstep(0.06, 0.42, dot(col.rgb, vec3(0.45, 0.35, 0.20)));
				col.rgb += vec3(1.0, 0.48, 0.12) * spill_falloff * surface_lit * delta_e * fire_flicker_strength * 1.8;
			}
		}

		// 5. Lantern warmth (localized strictly to lantern rect)
		if (lantern_glow_strength > 0.001 && uv.x >= 0.08 && uv.x <= 0.32 && uv.y >= 0.64 && uv.y <= 0.78) {
			vec2 lantern_d = (uv - vec2(0.200, 0.708)) * vec2(0.95, 1.95);
			float lantern_wash = exp(-dot(lantern_d, lantern_d) * 32.0);
			float l_flicker = 0.85 + 0.15 * sin(t * 2.6 + 0.4);
			float lantern_warm = smoothstep(0.25, 0.75, col.r - col.b * 0.6);
			col.rgb += vec3(1.0, 0.68, 0.24) * lantern_wash * (0.45 + 0.55 * lantern_warm) * (l_flicker - 0.72) * lantern_glow_strength * 2.2;
		}
	}

	COLOR = col;
}
