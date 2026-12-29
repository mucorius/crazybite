shader_type canvas_item;

// Living Tisza Mountain River shader (v3 — foreshortened painterly mountain rapids):
// - Dual-phase flow-map advection so the painted water surface physically streams downstream
// - Properly foreshortened perspective wavelets (wider horizontally, compressed along sightline)
//   matching the hand-painted Makoto Shinkai / Ghibli brushwork (zero diagonal laser stripes!)
// - Frothy whitewater wakes & bubbling ripples behind emergent stones, eddy & over the sunken branch
// - Gentle refractive shimmer + subtle moving dappled light over the shallow cobbles & stick
// - Organic rolling mountain wind swaying overhanging tree canopies & riverbank grass (zero sky smear)
// - Soft drifting morning valley mist over the distant river bend

uniform sampler2D water_mask : filter_linear, repeat_disable;
uniform sampler2D wind_mask  : filter_linear, repeat_disable;

uniform float flow_speed     : hint_range(0.0, 3.0) = 1.25;
uniform float water_strength : hint_range(0.0, 2.0) = 1.0;
uniform float wind_strength  : hint_range(0.0, 2.0) = 1.0;
uniform float mist_strength  : hint_range(0.0, 1.0) = 0.42;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.04;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	vec3 wm = texture(water_mask, uv).rgb;
	float is_water   = wm.r;
	float is_shallow = wm.g;
	float is_foam    = wm.b;

	vec3 wnd = texture(wind_mask, uv).rgb;
	float tree_w  = wnd.r;
	float grass_w = wnd.g;
	float mist_w  = wnd.b;

	vec4 col = texture(TEXTURE, uv);
	vec3 additive_water = vec3(0.0);

	// -----------------------------------------------------------------------
	// 1. Swift Carpathian mountain river: dual-phase advection + foreshortened ripples
	// -----------------------------------------------------------------------
	if (is_water > 0.005 && water_strength > 0.001) {
		// Perspective depth p: 0 at distant bend (v=0.49), 1 at foreground (v=1.0)
		float p = clamp((uv.y - 0.49) / 0.51, 0.0, 1.0);
		float spd = flow_speed;

		// Curved perspective river coordinates:
		// cross_u is kept moderate while along_v has higher frequency so ripples are
		// naturally foreshortened (wide horizontal wavelets rushing toward the viewer!).
		float river_center = 0.24 + 0.50 * pow(p, 1.12);
		float cross_u = (uv.x - river_center) * (1.20 + 1.45 * (1.0 - p));
		float along_v = -log(p + 0.095) * 2.65;

		// Gentle organic domain warp breaks up regularity
		float warp_u = (fbm(vec2(cross_u * 2.2, along_v * 2.6 + t * spd * 1.15)) - 0.5) * 0.48;
		float warp_v = (fbm(vec2(cross_u * 2.8 + 4.7, along_v * 3.4 + t * spd * 1.45)) - 0.5) * 0.42;
		float w_u = cross_u + warp_u;
		float w_v = along_v + warp_v;

		// Local downstream velocity vector in UV space (curves from bend down-right to foreground)
		float bend_dx = 0.42 * pow(p + 0.05, 0.14) * mix(0.60, 1.00, smoothstep(0.15, 0.85, uv.x));
		vec2 flow_dir = normalize(vec2(bend_dx, 0.58));
		vec2 flow_uv = vec2(flow_dir.x * 1.08, flow_dir.y * 0.78);

		// Two-layer foreshortened choppy river ripples scrolling briskly downstream!
		vec2 fuv1 = vec2(w_u * 3.6, w_v * 5.2 + t * spd * 2.85);
		vec2 fuv2 = vec2(w_u * 7.2 + 3.7, w_v * 10.4 + t * spd * 4.25);
		float n1 = fbm(fuv1);
		float n2 = fbm(fuv2);
		float n1_dx = fbm(fuv1 + vec2(0.18, 0.0)) - n1;
		float n1_dy = fbm(fuv1 + vec2(0.0, 0.18)) - n1;

		// Dual-phase flow-map advection: physically streams the painted river water downstream!
		// Lightly damped over the clear shallow foreground so the sunken branch & cobbles stay
		// crisp underneath while swift water ripples glide transparently over them!
		float adv_mask = mix(1.0, 0.24, is_shallow) * is_water * water_strength;
		float adv_dist = (0.016 + 0.028 * p) * adv_mask;
		float cycle = t * spd * 0.68 + n1 * 0.20;
		float ph0 = fract(cycle);
		float ph1 = fract(cycle + 0.5);
		float blend = abs(2.0 * ph0 - 1.0);

		// Foreshortened refraction wave wobble (stronger horizontal/vertical shimmer over stones/stick)
		float rip_scale = mix(1.0, 0.55, is_shallow) * (0.45 + 0.78 * p) * is_water * water_strength;
		vec2 rip_off = vec2(
			(n1_dx * 0.018 + (n2 - 0.5) * 0.0046) * rip_scale,
			(n1_dy * 0.014 + (n1 - 0.5) * 0.0040) * rip_scale
		);

		vec2 uv0 = clamp(uv - flow_uv * (ph0 - 0.5) * adv_dist + rip_off, vec2(0.001), vec2(0.999));
		vec2 uv1 = clamp(uv - flow_uv * (ph1 - 0.5) * adv_dist + rip_off, vec2(0.001), vec2(0.999));

		// Protect emergent stones & shore bank from bleeding into advected water
		float m0 = smoothstep(0.15, 0.65, texture(water_mask, uv0).r);
		float m1 = smoothstep(0.15, 0.65, texture(water_mask, uv1).r);
		uv0 = mix(uv, uv0, m0);
		uv1 = mix(uv, uv1, m1);

		vec4 c0 = texture(TEXTURE, uv0);
		vec4 c1 = texture(TEXTURE, uv1);
		vec4 flowed = mix(c0, c1, blend);
		col = mix(col, flowed, is_water);

		// Soft painterly horizontal-curved wave crests scrolling downstream (NO sharp diagonal stripes!)
		float wave1 = smoothstep(0.56, 0.84, n1 * 0.62 + n2 * 0.38);
		float wave2 = smoothstep(0.66, 0.92, vnoise(vec2(w_u * 5.8 + 1.4, w_v * 13.5 + t * spd * 5.1)));
		float crest = (wave1 * 0.58 + wave2 * 0.52) * is_water * water_strength;

		// Subtle dark troughs between wavelets for natural rapids volume
		float trough = smoothstep(0.36, 0.16, n1 * 0.65 + n2 * 0.35) * is_water * water_strength;
		col.rgb *= (1.0 - trough * 0.085);

		// Warm peach-sky reflection highlight on left/center channel, soft cool-mint on right
		float sky_side = smoothstep(0.70, 0.18, uv.x);
		vec3 glint_col = mix(vec3(0.78, 0.90, 0.91), vec3(1.00, 0.87, 0.72), sky_side);
		additive_water += glint_col * crest * (0.11 + 0.08 * p);

		// Frothy whitewater wakes & bubbling ripples trailing downstream behind emergent stones & eddy
		if (is_foam > 0.01) {
			vec2 foam_uv1 = vec2(w_u * 5.2, w_v * 11.0 + t * spd * 4.8);
			vec2 foam_uv2 = vec2(w_u * 9.5 - 1.7, w_v * 18.0 + t * spd * 6.2);
			float fn = fbm(foam_uv1) * 0.62 + vnoise(foam_uv2) * 0.38;
			float foam_rib = smoothstep(0.52, 0.82, fn) * is_foam * water_strength;
			additive_water += vec3(0.94, 0.97, 0.99) * foam_rib * 0.28;
		}

		// Soft dappled foreshortened surface ripples gliding clearly OVER the sunken branch & cobbles!
		if (is_shallow > 0.01) {
			vec2 sh_uv1 = vec2(w_u * 4.4, w_v * 9.2 + t * spd * 3.9);
			vec2 sh_uv2 = vec2(w_u * 8.2 + 2.1, w_v * 15.5 + t * spd * 5.2);
			float sh1 = smoothstep(0.58, 0.86, fbm(sh_uv1));
			float sh2 = smoothstep(0.64, 0.90, vnoise(sh_uv2));
			float shallow_shimmer = (sh1 * 0.60 + sh2 * 0.45) * is_shallow * water_strength;
			additive_water += vec3(0.92, 0.95, 0.88) * shallow_shimmer * 0.16;
		}
	}

	// -----------------------------------------------------------------------
	// 2. Organic mountain breeze swaying overhanging tree foliage & riverbank grass
	// -----------------------------------------------------------------------
	float total_wind = max(tree_w, grass_w);
	if (total_wind > 0.005 && wind_strength > 0.001 && is_water < 0.05) {
		float gust = 0.58 + 0.42 * sin(t * 0.95 - uv.x * 3.2 + uv.y * 1.6);
		float sway_slow = sin(t * 1.85 + uv.y * 5.0 + uv.x * 3.6) * gust;
		float flutter   = sin(t * 4.80 + uv.x * 26.0 + uv.y * 21.0) * 0.30;

		vec2 w_off = vec2(0.0);
		if (tree_w > 0.005) {
			w_off += vec2(
				(sway_slow * 0.0062 + flutter * 0.0022) * tree_w,
				(cos(t * 1.55 + uv.x * 4.5) * 0.0020) * tree_w
			);
		}
		if (grass_w > 0.005) {
			float g_wave = sin(t * 2.65 + uv.x * 12.0 - uv.y * 4.5) * gust;
			w_off += vec2(
				(g_wave * 0.0088 + flutter * 0.0024) * grass_w,
				(abs(g_wave) * 0.0016) * grass_w
			);
		}
		w_off *= wind_strength;

		// Strict destination mask gate so leaves & grass NEVER smear sky or solid rocks!
		vec3 dest_w = texture(wind_mask, clamp(uv + w_off, vec2(0.001), vec2(0.999))).rgb;
		float safe_gate = smoothstep(0.14, 0.52, max(dest_w.r, dest_w.g));
		vec2 wind_uv = clamp(uv + w_off * safe_gate, vec2(0.001), vec2(0.999));
		col = texture(TEXTURE, wind_uv);
	}

	col.rgb += additive_water;

	// -----------------------------------------------------------------------
	// 3. Soft drifting morning valley mist over the distant Tisza bend
	// -----------------------------------------------------------------------
	if (mist_w > 0.01 && mist_strength > 0.001) {
		float m1 = fbm(vec2(uv.x * 5.2 - t * 0.065, uv.y * 9.5 + 1.2));
		float m2 = fbm(vec2(uv.x * 8.8 - t * 0.105 + 4.3, uv.y * 13.0));
		float mist_a = smoothstep(0.32, 0.78, m1 * 0.65 + m2 * 0.35) * mist_w * mist_strength * 0.50;
		vec3 mist_col = vec3(0.91, 0.90, 0.88);
		col.rgb = mix(col.rgb, mist_col, clamp(mist_a, 0.0, 0.56));
	}

	COLOR = col;
}
