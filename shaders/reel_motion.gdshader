shader_type canvas_item;
uniform sampler2D frames : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	if (pixel.y > 4. && pixel.y < 219. && pixel.x > 248. && pixel.x < 552.) {
		vec2 local = (pixel - vec2(240.,0.)) / vec2(320.,224.);
		COLOR = tint * textureLod(frames,(cell+local)/vec2(8.,5.),0.55);
	} else if (pixel.y > 192.) {
		COLOR = vec4(0.);
	}
}
