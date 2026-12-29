shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/river_light.gdshaderinc"

// The near gravel shelf belongs to the camera. Keep the thin far edge
// foreshortened, giving more space to the ground in front of the handle.
uniform bool gravel;
uniform float rain = 0.0;

void fragment() {
	vec2 uv = UV;
	float base = gravel ? .987 : .486;
	float top = gravel ? .677 : .229;
	float depth = clamp((UV.y-top)/(base-top),0.,1.);
	uv.y = mix(top,base,depth*(1.60-.60*depth));
	vec4 soil = texture(TEXTURE,uv);
	vec3 tint = gravel ? vec3(.79,.83,.80) : vec3(.72,.77,.84);
	float side = 1.-.24*smoothstep(.22,.51,abs(UV.x-.50));
	float ao = 1.-.33*smoothstep(.36,1.,depth);
	vec3 shade = soil.rgb*tint*side*ao*(1.-rain*.18);
	COLOR = vec4(moonlit(shade),soil.a);
}
