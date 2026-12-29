shader_type canvas_item;

// Submerged driftwood shader synced with the exact shore-parallel UP-LEFT flow vector!
// Gently refracts the submerged wood and glides real optical caustics & sky sheen UP-LEFT over it.

uniform sampler2D water_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2D water_caust  : filter_linear_mipmap, repeat_enable;

uniform float flow_speed     : hint_range(0.0, 3.0) = 0.95;
uniform float water_strength : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float spd = flow_speed;

	// Flow slowly UP-LEFT along the bottom-right river arc (matches flow_map!)
	// To move texture features in direction (-0.84, -0.54) [left-up], we ADD (+0.84, +0.54) * t!
	vec2 dir1 = vec2(0.84, 0.54);
	vec2 dir2 = vec2(0.78, 0.62);

	vec2 nuv1 = uv * vec2(1.15, 0.72) + dir1 * (t * spd * 0.14);
	vec2 nuv2 = uv * vec2(1.75, 1.10) + dir2 * (t * spd * 0.11) + vec2(0.37, 0.61);

	vec3 n1 = texture(water_normal, nuv1).rgb * 2.0 - 1.0;
	vec3 n2 = texture(water_normal, nuv2).rgb * 2.0 - 1.0;
	vec3 N = normalize(vec3((n1.xy * 0.55 + n2.xy * 0.45) * water_strength, 1.0));

	vec2 refr = vec2(N.x * 0.0085, N.y * 0.0110) * water_strength;
	vec4 col = texture(TEXTURE, clamp(uv + refr, vec2(0.001), vec2(0.999))) * COLOR;

	// Flowing optical caustics & subtle sky sheen gliding UP-LEFT over the sunken branch
	float c1 = texture(water_caust, nuv1 + N.xy * 0.03).r;
	float c2 = texture(water_caust, nuv2 - N.xy * 0.02).r;
	float caust = (c1 * 0.58 + c2 * 0.42) * water_strength;

	vec3 V = normalize(vec3(0.0, 0.62, 0.78));
	vec3 L = normalize(vec3(-0.48, -0.58, 0.50));
	float spec = pow(max(dot(N, normalize(L + V)), 0.0), 32.0) * water_strength;

	col.rgb = mix(col.rgb, col.rgb * vec3(0.84, 0.91, 0.86), 0.22);
	col.rgb += (vec3(0.96, 0.93, 0.78) * caust * 0.26 + vec3(0.86, 0.94, 0.92) * spec * 0.18) * col.a;

	COLOR = col;
}
