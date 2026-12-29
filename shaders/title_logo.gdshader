shader_type canvas_item;
render_mode unshaded;

// Both language variants use the same 2000 x 1125 illustration coordinates.
uniform float seconds;
varying vec4 tint;
varying float leap;
varying float wake;
varying float glance;

float pulse(float t, float start, float apex, float end) {
	return smoothstep(start, apex, t) * (1.0 - smoothstep(apex, end, t));
}

void vertex() {
	tint = COLOR;
	float beat = mod(seconds, 4.8);
	// A short wind-up, a snap at the lure, then a smaller recovery.
	leap = pulse(beat, .82, 1.24, 1.84) - .21 * pulse(beat, .48, .82, 1.03)
			- .17 * pulse(beat, 1.62, 1.86, 2.15);
	wake = pulse(beat, .91, 1.35, 1.95) + .75 * pulse(beat, 1.9, 2.17, 2.73);
	glance = pulse(beat, .22, .61, 2.65);
}

float spot(vec2 p, vec2 center, vec2 radius) {
	vec2 d = (p - center) / radius;
	return 1.0 - smoothstep(.18, 1.0, dot(d,d));
}

vec2 turn(vec2 p, vec2 hinge, float angle) {
	float c = cos(angle), s = sin(angle);
	return hinge + mat2(vec2(c,s),vec2(-s,c)) * (p - hinge);
}

// Keep the rings and lure joined to the flexible rod tip.
vec2 tackle(vec2 p, float t) {
	float flex = sin(3.1*t) * 5.0 + 13.0 * leap;
	p.y += flex * smoothstep(770., 1250., p.x);
	float swing = .113*sin(3.1*t - .8) + .25*leap;
	return turn(p, vec2(1263.,178.), swing * smoothstep(1140.,1164.,p.x) * smoothstep(136.,190.,p.y));
}

vec2 fish(vec2 p, float t) {
	// Pivot above the submerged tail. Keep the whole head rigid and let
	// the lower body flex into the water behind the stationary board.
	float body = (1.0 - smoothstep(291.,409.,p.y)) * smoothstep(773.,869.,p.x);
	float breath = sin(t*3.93);
	p = turn(p,vec2(944.,375.),body*(.089*leap+.026*breath));
	p += body * vec2(-18.*leap, 24.*leap+5.*breath);
	// Track the lure with both eyes, then open the jaw on the upswing.
	float eye = spot(p,vec2(1043.,213.),vec2(29.,27.));
	p -= vec2(13.,-2.) * glance * eye;
	p.x -= 2.2 * glance * spot(p,vec2(1127.,185.),vec2(12.,12.));
	float jaw = spot(p,vec2(1128.,302.),vec2(94.,52.));
	p = turn(p,vec2(1040.,271.),jaw*(.068*sin(t*4.6)-.10*leap));
	float fin = spot(p,vec2(931.,333.),vec2(77.,52.));
	p = turn(p,vec2(973.,326.),fin*(.13*sin(t*7.85)+.12*leap));
	return p;
}

vec2 spray(vec2 p, float t, float side, float strength) {
	float ripple = sin(t*5.2 + p.x*.036);
	return p + strength * vec2(-side*(13.*wake+4.*ripple), 21.*wake+6.*ripple);
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 q = p;
	float t = seconds;
	float light = 1.;
	if (p.y < 411. && p.x > 660. && p.x < 1344.) {
		// The clear sky between the dorsal fin and line separates the rigs.
		float line = 112. + .694*max(0.,952.-p.x);
		if (p.x < 830.) {
			// Fade the left crest out in the gap under the rod.
			float pool = smoothstep(274.,311.,p.y+.86*(p.x-724.));
			float weight = (1.-smoothstep(747.,830.,p.x))*smoothstep(666.,705.,p.x);
			q = mix(tackle(p,t),spray(p,t,-1.,weight),pool);
		} else if (p.y < line) {
			q = tackle(p,t);
		} else if (p.x > 1165.+8.*leap && p.y < 286. && p.x < 1291.) {
			q = tackle(p,t);
			q.x = max(1166.,q.x);
		} else if (p.x > 1165.+8.*leap || p.x+p.y > 1476.) {
			float foam = smoothstep(1476.,1526.,p.x+p.y) * smoothstep(1090.,1170.,p.x);
			foam *= 1.-smoothstep(1284.,1344.,p.x);
			q = spray(p,t,1.,foam);
		} else {
			q = fish(p,t);
			q.x = min(1165.,q.x);
		}
		q = mix(q,p,smoothstep(374.,410.,p.y));
	} else if (p.x < 384. && p.y > 426. && p.y < 680.) {
		float stem = 1.-smoothstep(345.,383.,p.x);
		q = turn(p,vec2(348.,670.),.071*sin(t*2.62)*stem);
	} else if (p.x > 1420. && p.x < 1590. && p.y < 441.) {
		q = turn(p,vec2(1470.,437.),.068*sin(t*2.62+1.4)*(1.-smoothstep(372.,440.,p.y)));
	} else if (p.y > 600. && p.y < 904.) {
		float edge = 1.-smoothstep(247.,345.,min(p.x,1970.-p.x));
		edge *= smoothstep(628.,703.,p.y)*(1.-smoothstep(822.,893.,p.y));
		q = spray(p,t,sign(p.x-1000.),edge*.63);
	}
	// Drift and wing beats of the three fireflies, with independent lanterns.
	vec2 bug = p.y > 909. ? vec2(1149.,1004.) :
			(p.x < 750. ? vec2(473.,368.) : vec2(1373.,330.));
	if (distance(p,bug) < 101.) {
		float phase = bug.x*.021;
		float glow = .5+.5*sin(4.0*t+phase);
		float mask = spot(p,bug,vec2(99.,p.y > 909. ? 65. : 82.));
		q -= mask * vec2(13.*sin(2.62*t+phase),9.*sin(3.93*t+phase));
		q = turn(q,bug,.105*sin(5.24*t+phase)*mask);
		float wings = spot(q,bug-vec2(0.,26.),vec2(42.,27.));
		q.y += (q.y-bug.y)*.19*sin(t*36.+phase)*wings;
		light += (.38*glow-.14)*mask;
	}
	COLOR = texture(TEXTURE, q * TEXTURE_PIXEL_SIZE) * tint;
	COLOR.rgb *= light;
}
