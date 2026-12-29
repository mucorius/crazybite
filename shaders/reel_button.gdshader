shader_type canvas_item;
render_mode unshaded;
uniform float pressure = 0.;

void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	float edge = .006;
	vec3 rim = mix(vec3(1.,.86,.55),vec3(.49,.29,.15),UV.y);
	vec3 gold = mix(vec3(1.,.79,.36),vec3(.78,.32,.07),smoothstep(.15,.91,UV.y));
	gold += vec3(.145,.115,.045)*(1.-smoothstep(.05,.81,r));
	gold += vec3(.22,.23,.19)*exp(-1800.*pow(abs(r-.77),2.))*max(0.,-p.y);
	vec3 face = gold;
	face *= 1.-.19*smoothstep(.72,.845,r);
	face = mix(face, vec3(1.,.69,.2), pressure*.38);
	vec3 col = mix(face,rim,smoothstep(.812,.822,r));
	col = mix(col,vec3(.20,.105,.06),smoothstep(.84,.85,r));
	col = mix(col,rim,smoothstep(.885,.896,r));
	col = mix(col,vec3(.16,.103,.08),smoothstep(.916,.93,r));
	float alpha = 1.-smoothstep(.934-edge,.934+edge,r);
	float shadow = .45*(1.-smoothstep(.889,1.,length(p-vec2(0.,.042))));
	COLOR *= vec4(mix(vec3(.05,.025,.02),col,alpha),max(shadow,alpha));
}
