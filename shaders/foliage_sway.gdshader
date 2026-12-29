shader_type canvas_item;

// Rooted wind-sway shader for foreground reeds / cattails (очерет)
// Bottom (UV.y = 1.0) stays 100% anchored; tops bend gracefully in mountain breeze gusts.
uniform float sway_amp   : hint_range(0.0, 0.15) = 0.042;
uniform float sway_speed : hint_range(0.1, 5.0)  = 1.75;
uniform float phase_seed : hint_range(0.0, 20.0) = 0.0;
uniform float wind_bias  : hint_range(-0.05, 0.05) = 0.012;

void fragment() {
	vec2 uv = UV;
	// Quadratic bend profile: 0 at root (uv.y = 1), 1 at tip (uv.y = 0)
	float flex = pow(clamp(1.0 - uv.y, 0.0, 1.0), 1.65);
	float t = TIME * sway_speed + phase_seed;

	float gust = 0.72 + 0.28 * sin(t * 0.42 + phase_seed * 0.7);
	float primary = sin(t + uv.x * 2.2) * gust;
	float secondary = sin(t * 2.35 + uv.x * 5.5 + 1.3) * 0.22;

	float dx = (wind_bias + (primary + secondary) * sway_amp) * flex;
	float dy = abs(dx) * 0.18 * flex;

	vec2 warped = vec2(uv.x - dx, uv.y + dy);
	if (warped.x < 0.0 || warped.x > 1.0 || warped.y < 0.0 || warped.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		COLOR = texture(TEXTURE, warped) * COLOR;
	}
}
