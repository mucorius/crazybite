shader_type canvas_item;

// Atmospheric dim layer that keeps the active/hovered country bright and sunlit
// by smoothly cutting out its exact silhouette mask.
uniform sampler2D country_mask : filter_linear, repeat_disable;
uniform vec4 mask_uv_rect = vec4(0.0, 0.0, 1.0, 1.0); // (x, y, w, h) in map UV
uniform float has_mask = 0.0;
uniform float dim_alpha = 0.24;
uniform vec3 dim_color : source_color = vec3(0.04, 0.075, 0.105);

void fragment() {
	float cutout = 0.0;
	if (has_mask > 0.5) {
		vec2 local_uv = (UV - mask_uv_rect.xy) / max(mask_uv_rect.zw, vec2(0.0001));
		if (local_uv.x >= 0.0 && local_uv.x <= 1.0 && local_uv.y >= 0.0 && local_uv.y <= 1.0) {
			cutout = texture(country_mask, local_uv).r;
		}
	}
	float a = dim_alpha * (1.0 - cutout);
	COLOR = vec4(dim_color, a);
}
