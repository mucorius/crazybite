shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec4 tint = vec4(1.0);
uniform float phase;
uniform float beat;
uniform float submerged;
uniform float resting;
// View-space water plane for the short leap and roll during a fight.
uniform float waterline = -4000.;
varying float above_water;
uniform bool on_hook = false;
uniform vec2 hook_px;
uniform vec2 frame_px;
uniform float bait_length = 110.;
uniform float hang_angle;
varying vec3 normal_view;
varying float flank;

// Integrate the tangent along the spine. Every section rotates as a ring,
// preserving its girth, and the line attachment at the lip stays fixed.
float tangent_at(float u) {
	return smoothstep(.05,.18,u) * beat * u * (.42 + .58*u) * sin(phase-5.8*u);
}

void vertex() {
	float u = VERTEX.x;
	float step_size = u/6.;
	vec2 spine = vec2(0.);
	for(int i=0;i<6;i++) {
		float angle=tangent_at((float(i)+.5)*step_size);
		spine += vec2(cos(angle),sin(angle))*step_size;
	}
	float a=tangent_at(u);
	mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	VERTEX.xz = spine+turn*vec2(0.,VERTEX.z);
	NORMAL.xz = turn*NORMAL.xz;
	flank = NORMAL.y;
	normal_view = MODELVIEW_NORMAL_MATRIX*NORMAL;
	above_water = (MODELVIEW_MATRIX * vec4(VERTEX,1.)).y - waterline;
	if (on_hook) {
		// The leader holds the lip. The tail still articulates in depth.
		float r = .61 + sin(phase*.5)*.24;
		mat2 tilt = mat2(vec2(cos(r),sin(r)),vec2(-sin(r),cos(r)));
		vec2 up = tilt*VERTEX.yz;
		float h = hang_angle;
		mat2 swing = mat2(vec2(cos(h),sin(h)),vec2(-sin(h),cos(h)));
		vec2 pos = hook_px + swing*vec2(VERTEX.x-.035,-up.x)*bait_length;
		POSITION = vec4(pos/frame_px*2.-vec2(1.),.78+up.y*.03,1.);
		normal_view = vec3(NORMAL.x,tilt*NORMAL.yz);
	} else {
		POSITION = PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
	}
}

void fragment() {
	if (above_water < 0.) discard;
	vec4 tex = texture(skin,UV);
	if (UV.x<0.) {
		float ray = -1.-UV.x;
		float web = .72+.18*cos(ray*75.4+3.*UV.y);
		vec3 pigment = pow(COLOR.rgb,vec3(2.2))*web;
		pigment *= .6+.4*smoothstep(0.,.36,UV.y);
		tex = vec4(pigment,1.);
	}
	if (tex.a < .46) discard;
	vec3 n=normalize(normal_view);
	if (n.z<0.) n=-n;
	float day = dot(n,normalize(vec3(-.5,.7,.56)));
	float wet = max(0.,dot(n,normalize(vec3(-.26,.48,1.))));
	vec3 col = tex.rgb*tint.rgb*(.54+.53*smoothstep(-.4,.78,day)+.14*n.z);
	col += (UV.x<0. ? .17 : 1.)*vec3(1.,.86,.55)*(.17*pow(wet,46.)+.055*pow(wet,10.));
	col += vec3(.115,.16,.18)*pow(max(0.,dot(n,vec3(.3,-.74,.59))),16.);
	col *= .55+.45*smoothstep(.02,.35,n.z);
	col *= 1.-.41*resting*smoothstep(.24,.92,-flank);
	ALBEDO = mix(col,vec3(.063,.136,.164)+col*.42,submerged);
}
