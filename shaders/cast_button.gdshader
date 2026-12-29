shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = (UV-.5)*vec2(462.,144.);
	float d = length(vec2(max(0.,abs(p.x)-159.),p.y));
	vec3 amber = mix(vec3(1.,.72,.29),vec3(.69,.29,.098),smoothstep(.06,.97,UV.y));
	amber += vec3(.15,.16,.13)*(1.-smoothstep(.0,.012,abs(UV.y-.10)));
	amber += vec3(.11,.08,.04)*(1.-smoothstep(0.,2.,abs(d-59.)));
	vec3 edge = mix(vec3(1.,.86,.50),vec3(.51,.28,.13),UV.y);
	vec3 rgb = mix(amber,edge,smoothstep(59.,61.,d));
	rgb = mix(rgb,vec3(.32,.16,.064),smoothstep(62.,64.,d));
	rgb = mix(rgb,edge,smoothstep(66.,68.,d));
	rgb = mix(rgb,vec3(.21,.12,.075),smoothstep(69.,71.,d));
	COLOR *= vec4(rgb,1.-smoothstep(70.,72.,d));
}
