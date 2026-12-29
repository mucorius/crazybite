shader_type canvas_item;
#include "res://shaders/river_light.gdshaderinc"
#include "res://shaders/dnipro_waves.gdshaderinc"

uniform float motion = 1.0;
instance uniform vec2 stem;
instance uniform vec4 region;
instance uniform float units;
instance uniform float layer;
varying float tilt;

void vertex() {
	float t = TIME * motion;
	vec2 q = on_water(stem);
	vec3 waves = swell_at(q, t) * motion;
	// Coordinates in the source atlas. Apply heave and pitch to all layers
	// at the same waterline, including the inverted reflected flower.

	float side = 1.85 * sin(t * 0.89 + stem.x * 0.012) + waves.y * 2.4;
	float up = waves.x * 3.25 * perspective(stem);
	tilt = waves.y * 0.066;
	if (layer == 3.0) {
		VERTEX.y = (VERTEX.y + region.w * 0.5 / TEXTURE_PIXEL_SIZE.y) * 1.42 - region.z * 0.15 / TEXTURE_PIXEL_SIZE.x;
		VERTEX.x *= 1.66;
	}
	float mirror = layer == 1.0 ? -0.66 : 1.0;
	VERTEX.y = VERTEX.y * mirror + VERTEX.x * tilt + up * units;
	VERTEX.x += side * units * motion;
}

void fragment() {
	vec2 local = (UV - region.xy) / region.zw;
	vec2 uv = UV;
	if (layer == 1.0) {
		float offset = sin(local.y * 34.0 - TIME * motion * 2.1 + stem.x);
		uv.x += offset * 0.012 * motion;
	}
	vec4 c = texture(TEXTURE, uv);
	if (layer == 3.0) {
		// Broken meniscus highlights just beyond the leaf, not a solid halo.
		vec2 d = (local - vec2(0.5)) * vec2(3.32, 7.5 * region.w / region.z);
		float t = TIME * motion;
		float wobble = 0.035 * sin(7.0 * d.x + 2.1 * t + stem.x);
		float arc = length(d) + wobble;
		float sheen = smoothstep(0.0, 0.85, sin(4.0 * d.x - d.y + 1.8 * t + stem.y));
		float fringe = 1.0 - smoothstep(0.0, 0.125, abs(arc - 1.09));
		c = vec4(1.0, 0.89, 0.71, fringe * sheen * 0.24);
	} else if (layer == 1.0) {
		c.rgb = mix(c.rgb, vec3(0.13, 0.20, 0.24), 0.44);
		c.a *= 0.49 * smoothstep(0.02, 0.92, local.y);
	} else if (layer == 2.0) {
		c = vec4(0.035, 0.07, 0.09, c.a * 0.45);
	} else {
		c.rgb *= vec3(0.84, 0.86, 0.87) * (1.0 + tilt);
	}
	COLOR = c;
	COLOR.rgb = moonlit(COLOR.rgb);
}
