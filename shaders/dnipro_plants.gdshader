shader_type canvas_item;
#include "res://shaders/river_light.gdshaderinc"

uniform float motion = 1.0;
instance uniform vec4 region;
instance uniform float flex;
instance uniform float phase;
instance uniform bool cast_shadow;

void fragment() {
	vec2 local = (UV - region.xy) / region.zw;
	float tip = 1.0 - local.y;
	float t = TIME * 1.18 - phase;
	float wind = (0.63 + 0.37 * sin(TIME * 0.71)) * sin(t) + 0.23 * sin(2.45 * t + local.x * 7.4);
	local.x -= flex * tip * tip * wind * motion;
	vec2 uv = region.xy + local * region.zw;
	vec4 c = texture(TEXTURE, uv);
	if (cast_shadow) {
		vec2 d = TEXTURE_PIXEL_SIZE * (4.0 + 8.0 * tip);
		float alpha = c.a * 2.0 + texture(TEXTURE, uv + d).a + texture(TEXTURE, uv - d).a;
		c = vec4(0.043, 0.039, 0.063, alpha * 0.115 * (1.0 - tip * 0.65));
	} else {
		c.rgb *= vec3(0.82, 0.81, 0.79) * (1.0 - 0.35 * smoothstep(0.65, 1.0, local.y));
		c.a *= 1.0 - smoothstep(0.88, 1.0, local.y);
	}
	c.a *= step(0.0, local.x) * step(local.x, 1.0);
	COLOR = c;
	COLOR.rgb = moonlit(COLOR.rgb);
}
