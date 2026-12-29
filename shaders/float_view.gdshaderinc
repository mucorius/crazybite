// Both views sample the same isometric float at the current tilt.
uniform sampler2D bobber_view : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 center;
uniform vec2 span;
uniform float angle;
uniform float scale_factor;
uniform float perspective = 1.;
uniform float wet;
uniform float dip = 0.;
uniform float resting = 0.;
uniform float night;
uniform float clock;
uniform float impact_age;
#ifdef MAGNIFY
#ifdef SCENERY
uniform sampler2D scene : source_color, filter_linear, repeat_disable;
#else
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
#endif
uniform vec2 focus;
uniform vec2 screen_span;
uniform vec2 line_dir;
uniform vec2 keel;
uniform vec4 line_color : source_color;

// Coverage of a fine strand in lens coordinates, antialiased at native resolution.
float strand(vec2 p, vec2 end, float pixel) {
	float t = clamp(dot(p, end) / max(dot(end, end), .001), 0., 1.);
	float dist = length(p - end * t);
	float width = max(.44, .75 * pixel);
	return clamp((width * .5 - dist) / pixel + .5, 0., 1.);
}
#endif

vec4 bobber(vec2 pos) {
	float a = angle;
	vec2 p = mat2(vec2(cos(a), -sin(a)),vec2(sin(a), cos(a))) * pos / scale_factor;
	vec2 coord = (p-center)/span+.5;
	vec4 col = texture(bobber_view,coord);
	if (min(coord.x,coord.y)<0. || max(coord.x,coord.y)>1.) col.a = 0.;
	col.rgb *= mix(vec3(1.), vec3(.57,.68,.86), night);
	return col;
}

// Render the same travelling wavefronts at each view's native resolution.
vec4 waves(vec2 pos) {
	vec2 plane = pos * vec2(1.,3.8);
	float dist = length(plane);
	float daylight = 1. - night * .38;
	float strength = 0.;
	float trough = 0.;
	float azimuth = plane.x / max(1.,dist);
	float wobble = .88*sin(plane.x*.19+clock*1.3)+.52*cos(plane.y*.22-clock);
	for (int i=0; i<4; i++) {
		float age = fract(clock*.42+float(i)/3.);
		if (i==3) age = min(1.,impact_age*.86);
		float radius = i==3 ? 14.+age*165. : 17.+age*108.;
		float wave = dist - radius + wobble * (.65 + age);
		float opacity = (1.-age)*smoothstep(0.,.11,age);
		float highlight = .62+.31*sin(azimuth*6.+clock+float(i))+.06*wobble;
		strength += opacity * highlight * (1.-smoothstep(.2,5.6,abs(wave)));
		trough += opacity * (1.-smoothstep(0.,7.,abs(wave-5.)));
	}
	float a = strength*daylight;
	return vec4(mix(vec3(.032,.077,.11),vec3(1.,.92,.74), a/max(.001,a+.35*trough)),clamp(a+.35*trough,0.,1.));
}

void fragment() {
	vec2 v = UV - 0.5;
	#ifdef MAGNIFY
	vec2 p = v * 202. - mix(vec2(0.,26.),vec2(-15.,0.),resting);
#else
	// Shrink the float, its reflection and wavefronts together.
	vec2 p = v * 392. / perspective;
#endif
	float y = p.y + wet * (0.85 * sin(p.x*.21+clock*3.) + .5*sin(p.x*.57-clock*4.));
	vec4 body = bobber(p - vec2(0.,dip*72.));
	body.a *= 1. - wet * smoothstep(-1., 1., y) * (.74 + .26*smoothstep(0.,34.,y));
	vec4 reflected = bobber(vec2(p.x+sin(p.y*.47+clock*3.)*p.y*.12,-p.y*1.24 - dip*72.));
	float sheen = wet * smoothstep(0., 2., y) * (1.-smoothstep(4.,65.,y)) * reflected.a * .44;
	vec4 result = vec4(mix(reflected.rgb,body.rgb,body.a / max(.001,body.a+sheen*(1.-body.a))),body.a+sheen*(1.-body.a));
	if (wet > 0.) {
		vec4 wave = waves(p);
		float contribution = wet * wave.a * (1.-result.a);
		result.rgb = mix(result.rgb, wave.rgb, contribution / max(.001, result.a + contribution));
		result.a += contribution;
	}
#ifdef MAGNIFY
		float r = length(v)*2.;
		vec3 water = textureLod(scene,focus + p * screen_span,0.).rgb;
		float pixel = length(dFdx(p));
		float line = strand(p, line_dir * 140., pixel);
		float submerged = strand(p, keel, pixel) * .24;
		vec3 thread = line_color.rgb * mix(1., .57, night);
		water = mix(water, thread, max(line, submerged) * line_color.a * .8);
		vec3 color = mix(water,result.rgb,result.a);
		color *= 1.-.33*smoothstep(.72,.88,r);
		color += vec3(.12,.115,.10)*smoothstep(.20,.42,-v.y-v.x*.38);
		float light = clamp(.60 - v.y*.8 - v.x*.6,0.,1.);
		vec3 brass = mix(vec3(.29,.16,.095),vec3(.99,.82,.52),light);
		vec3 rim = mix(brass*.36,brass,smoothstep(.876,.896,r));
		rim += vec3(.33,.31,.25)*(1.-smoothstep(.0,.009,abs(r-.887)));
		rim *= 1.-.6*smoothstep(.909,.926,r);
		rim += vec3(.47,.36,.23)*(1.-smoothstep(0.,.007,abs(r-.923)));
		color = mix(color,rim,smoothstep(.867,.876,r));
		float shadow = 1.-smoothstep(.925,1.,length(v-vec2(.0,.012))*2.);
		float edge = smoothstep(.93,.944,r);
		result = vec4(mix(color,vec3(.035,.019,.012),edge), mix(1.,.52*shadow,edge));
#endif
	COLOR = result * COLOR;
}
