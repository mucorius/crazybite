shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float submerged;
uniform float weight;
uniform float sway;
varying vec3 normal_view;
varying vec3 local;

void vertex() {
	local = VERTEX;
	float slack = smoothstep(13.,175.,-local.y);
	VERTEX.y -= 13.*weight*slack;
	VERTEX.z += sway*slack;
	normal_view = MODELVIEW_NORMAL_MATRIX*NORMAL;
}

void fragment() {
	vec3 n = normalize(normal_view);
	vec3 base = pow(COLOR.rgb,vec3(2.2));
	float sun = dot(n,normalize(vec3(-.52,.68,.59)));
	float gleam = max(0.,dot(n,normalize(vec3(-.24,.55,1.))));
	float cold = max(0.,dot(n,normalize(vec3(.6,-.52,.6))));
	float grain = fract(sin(dot(floor(local),vec3(.917,2.073,3.98)))*422.95)-.5;
	float gloss = .59;
	if (UV.x<.5) {
		// Dark braided mesh, slightly lighter where it catches the sky.
		gloss = .06;
		base *= .88+.35*sin(local.y*1.6)+.44*grain;
		base *= 1.-.36*weight*smoothstep(30.,167.,-local.y);
	} else if (UV.x>2.5) {
		base *= 1.+.23*cos(UV.y*26.+local.x*.63)*sin(UV.y*27.-local.x*.66);
		gloss = .23;
	} else if (UV.x>1.5) {
		base *= .95+.48*grain+.075*sin(local.x*1.1+UV.y*5.);
		gloss = .045;
	}
	float light = .23+.49*smoothstep(-.38,.26,sun)+.39*smoothstep(.26,.86,sun);
	vec3 col = base*(light+.13*n.z);
	col += gloss*(vec3(1.,.82,.54)*pow(gleam,30.)+vec3(.4,.55,.72)*pow(cold,16.));
	col += vec3(.06,.046,.023)*pow(max(0.,n.y),6.);
	col *= .42+.58*smoothstep(.05,.35,n.z);
	float dip = submerged*smoothstep(-475.,-240.,local.x);
	ALBEDO = mix(col,vec3(.049,.099,.12)+col*.43,dip);
}
