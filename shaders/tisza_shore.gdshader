shader_type canvas_item;
#include "res://shaders/river_light.gdshaderinc"

uniform float wind = 1.0;
instance uniform float flex = 0.0;
instance uniform float phase = 0.0;
instance uniform bool shadow = false;

void fragment() {
	vec2 uv = UV;
	float tip = 1.0 - uv.y;
	float t = TIME * 1.36 - phase;
	float gust = 0.72 + 0.28 * sin(TIME * 0.63);
	float bend = sin(t) * gust + 0.24 * sin(2.6 * t + 9.0 * uv.x);
	uv.x -= wind * flex * tip * tip * bend;
	vec4 sample_col = texture(TEXTURE, uv);
	if (shadow) {
		// Soften the cast edge and lose contrast toward the blade tips.
		vec2 blur = TEXTURE_PIXEL_SIZE * (2.0 + 6.0 * tip);
		float alpha = sample_col.a * 2.0;
		alpha += texture(TEXTURE, uv + blur).a + texture(TEXTURE, uv - blur).a;
		alpha += texture(TEXTURE, uv + vec2(blur.x, -blur.y)).a;
		alpha += texture(TEXTURE, uv - vec2(blur.x, -blur.y)).a;
		COLOR = vec4(0.06, 0.055, 0.045, alpha / 6.0 * mix(0.52, 0.10, tip));
	} else {
		float foot = smoothstep(0.68, 1.0, uv.y);
		float shade = 0.26 * foot + 0.15 * smoothstep(0.35, 1.0, uv.x);
		COLOR = sample_col * vec4(0.85, 0.83, 0.73, 1.0);
		COLOR.rgb *= 1.0 - shade;
		COLOR.a *= 1.0 - smoothstep(0.90, 1.0, uv.y);
	}
	COLOR.rgb = moonlit(COLOR.rgb);
}
