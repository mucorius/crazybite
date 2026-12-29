shader_type canvas_item;

uniform sampler2D crumbs : source_color, filter_linear_mipmap;
uniform float fill = 0.0;
uniform float twist = 0.0;
uniform float water = 0.0;
uniform float wet_origin = 0.0;
uniform float blended = 0.0;
uniform vec4 tint : source_color = vec4(1.);
uniform vec2 finger = vec2(3.0);

void fragment(){
	vec2 p = (UV - .5) * 2.;
	float r = length(p);
	vec2 sun = vec2(-.55,-.84);
	float light = dot(p,sun);
	float d = max(.001,r);
	float arc = dot(p/d,sun);
	vec3 plastic = vec3(.065,.21,.21);
	vec3 col = plastic * (.30 + .35*smoothstep(.71,.75,r) - .18*light);
	if (r > .78) {
		// Inside wall, raised lip and specular edge.
		col = plastic*(.42+.45*smoothstep(.80,.92,r)-.28*light);
		float rim = smoothstep(.912,.92,r)*(1.-smoothstep(.979,.99,r));
		float bevel = .58+.68*arc*(r-.945)*28.;
		col = mix(col, plastic*bevel, rim);
		col += (.28+.13*arc)*exp(-pow(abs(r-.957)*180.,2.));
		col += .14*exp(-pow(abs(r-.921)*195.,2.));
	}
	// Crumbs follow the finger, slipping more along the wall of the bucket.
	float a = -twist + .59*sin(twist*.87)*r*r;
	vec2 q = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))) * p;
	vec2 uv = .5 + q*.47;
	vec3 food = texture(crumbs,uv).rgb;
	float angle = atan(q.y,q.x+.0001);
	float edge = .836*sqrt(fill) + .008*sin(angle*17.)+.006*sin(angle*29.);
	float mound = (.68+.28*light+.35*(1.-r))*(1.-.52*smoothstep(.67,.85,r));
	float ring = sin(24.*r+2.*sin(angle+4.*r)+.7*sin(angle*3.));
	mound *= 1.+.14*ring*smoothstep(.0,.8,abs(twist));
	float trough = length(p-finger);
	mound *= 1.-.52*(1.-smoothstep(.02,.17,trough));
	// Water lands under the pouring stream regardless of the dry mix angle.
	float swirl = (wet_origin-twist)*(1.-.7*r*r);
	vec2 damp = mat2(vec2(cos(swirl),sin(swirl)),vec2(-sin(swirl),cos(swirl))) * p;
	float wet = water * mix(1.-smoothstep(.09,.49,length(damp-vec2(.24,-.19))),1.,blended);
	food = food*tint.rgb*mound*mix(1.05,.56,wet);
	food += vec3(.19,.22,.21)*wet*(1.-blended)*smoothstep(.2,.7,food.r);
	col = mix(col,food,(1.-smoothstep(edge-.01,edge,r))*step(.001,fill));
	COLOR = vec4(col, 1.-smoothstep(.986,.995,r));
}
