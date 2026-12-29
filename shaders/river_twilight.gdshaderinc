#include "res://shaders/river_light.gdshaderinc"

uniform sampler2D night_landscape : source_color, filter_linear, repeat_disable;
uniform bool sunset = false;

// Sample both paintings at the same refracted UV so the reflection follows
// the current throughout twilight. Outside twilight only one texture is needed.
vec3 landscape(sampler2D daylight, vec2 uv, float horizon) {
	if (night <= 0.0) { return texture(daylight, uv).rgb; }
	vec3 moon = texture(night_landscape, uv).rgb;
	if (night >= 1.0) { return moon; }

	vec3 sun = texture(daylight, uv).rgb;
	float light = dot(sun, vec3(0.26, 0.63, 0.11));
	float warm = smoothstep(0.02, 0.26, sun.r - sun.b);
	float band = 1.0 - smoothstep(0.02, 0.36, abs(uv.y - horizon));
	float glow = band * smoothstep(0.34, 0.85, light) * (0.32 + 0.68 * warm);
	float twilight = 4.0 * night * (1.0 - night);

	// Lingering peach light on clouds and the river, cooler shadows on land.
	float blend = night + twilight * (0.15 - 0.34 * glow);
	vec3 amber = sunset ? vec3(1.09, 0.66, 0.51) : vec3(1.08, 0.85, 0.74);
	vec3 sky = sunset ? vec3(0.91, 0.69, 0.94) : vec3(0.87, 0.92, 1.08);
	sun *= mix(vec3(1.0), mix(sky, amber, glow), twilight);
	return mix(sun, moon, blend);
}
