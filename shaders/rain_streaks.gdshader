shader_type canvas_item;
render_mode unshaded;

uniform vec2 viewport_size;
uniform float rain;
uniform float night;
varying float opacity;

vec3 streak_seed(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 seed = streak_seed(vec3(id, 17.1, 3.5));
	float depth = seed.x * seed.x;
	float speed = mix(0.52, 1.72, depth) * (0.86 + seed.y * 0.32);
	float clock = TIME * speed + seed.z;
	vec3 path = streak_seed(vec3(id, floor(clock), 26.4));
	float fall = fract(clock);
	float wind = -0.115 + sin(TIME * 0.67) * 0.027 + (path.z - 0.5) * 0.036;
	float y = mix(-0.06, 1.07, fall);
	float x = mix(-0.04, 1.38, path.x);
	vec2 at = vec2(x * viewport_size.x + wind * y * viewport_size.y, y * viewport_size.y);
	vec2 delta = VERTEX * viewport_size.y * vec2(0.00155 + 0.00135 * depth, 0.017 * speed + 0.005);
	VERTEX = at + vec2(delta.x + wind * delta.y, delta.y);
	opacity = (0.22 + 0.17 * depth) * (0.52 + path.y * 0.48)
		* smoothstep(0.84 * path.z, 0.84 * path.z + 0.16, rain) * (0.55 + 0.45 * rain);
}

void fragment() {
	float width = 1.0 - smoothstep(0.0, 0.49, abs(UV.x - 0.5));
	float tail = smoothstep(0.0, 0.74, UV.y) * (1.0 - smoothstep(0.74, 1.0, UV.y));
	COLOR = vec4(mix(vec3(0.89, 0.96, 1.0), vec3(0.65, 0.80, 0.98), night), opacity * width * tail);
}
