shader_type canvas_item;

void fragment() {
	float tone = dot(COLOR.rgb, vec3(.299, .587, .114));
	COLOR.rgb = mix(vec3(.055,.065,.09), vec3(.96,.96,.93), smoothstep(.10,.96,tone));
}
