shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// The same sampled frame field drives the line eyes in feeder_model.gd.
// The rod spine bends in the cast plane, while cross sections and rotor
// remain three-dimensional. Depth is reversed in Godot 4.3+.
uniform vec4 spine[49]; // screen position, tangent
uniform vec2 frame;
uniform vec2 frame_origin = vec2(0.);
uniform float span = 3660.0;
uniform float crank;
uniform float rotor;
uniform float roll;
uniform float night;
uniform vec3 signal_paint;
uniform float gauge = 1.0;
// Non-rod hardware has its own rigid transformation in screen space.
uniform int kind = 0;
uniform vec2 anchor;
uniform float zoom = 1.0;
uniform float turn;
uniform float twist;
uniform float tilt;
uniform float ground;
uniform float fill_amount;
uniform vec3 mix_color;
varying vec3 local;
varying vec3 n_view;
varying float finish;
varying vec3 surface;

mat2 spin(float a) {
	float c = cos(a), s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	local = VERTEX;
	surface = NORMAL;
	finish = UV.x;
	float part = UV.y;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	vec2 pixel;
	float layer;
	if(kind==0) {
		if (part>.5 && part<1.5) {
			p.yz = spin(rotor)*(p.yz-vec2(103.,0.))+vec2(103.,0.);
			n.yz = spin(rotor)*n.yz;
		} else if (part>1.5 && part<2.5) {
			p.xy = spin(crank)*(p.xy-vec2(363.,103.))+vec2(363.,103.);
			n.xy = spin(crank)*n.xy;
		} else if (part>2.5 && part<3.5) {
			p.x += 6.*sin(crank*1.6);
		} else if (part>3.5 && part<4.5) {
			COLOR.rgb = signal_paint;
		}
		if ((part>.5 && part<3.5) || part>6.5) {
			p.x = 376.+(p.x-376.)*1.4;
			p.yz *= 1.12;
		}
		float u = clamp(p.x/span,0.,1.);
		float index = u*48.;
		int k = min(47,int(index));
		vec4 field = mix(spine[k],spine[k+1],index-float(k));
		// The Wels tip-top spans the last two samples. Keep the sleeve
		// straight and project the far lip past the eye, not onto its centre.
		if (part>4.5 && part<5.5) {
			float t = 1.+(p.x-span)*24./span;
			field = vec4(mix(spine[46].xy,spine[48].xy,t),spine[48].zw);
			u = 1.;
		}
		vec2 fwd = normalize(field.zw);
		vec2 side = vec2(fwd.y,-fwd.x);
		mat2 view = spin(roll+.78539816);
		vec2 yz = view*p.yz;
		float thickness = mix(.92,.66,u)*gauge;
		pixel = field.xy + (side*yz.x + fwd*yz.y*.55)*thickness;
		vec2 nn = view*n.yz;
		n_view = vec3(.835*n.x+.55*nn.y,nn.x,-.55*n.x+.835*nn.y);
		layer = .64 + (yz.y*.835-p.x*.28)/4800.;
	} else {
		if (part>4.5 && part<5.5) {
			p.xy = spin(tilt)*(p.xy+vec2(0.,19.))-vec2(0.,19.);
			n.xy = spin(tilt)*n.xy;
		}
		if (part>5.5) {
			p.y = mix(92.,p.y,fill_amount);
			if (fill_amount<.001) {p = vec3(0.);}
			COLOR.rgb = mix_color;
		}
		p.xz = spin(twist)*p.xz;
		n.xz = spin(twist)*n.xz;
		float pitch = kind==1 ? .20 : -.27;
		p.yz = spin(pitch)*p.yz;
		n.yz = spin(pitch)*n.yz;
		n_view = n;
		// Cap the buried portion along the stake axis so it cannot form
		// a horizontal streak across the bank as the spike goes in.
		if (kind==1) p.y = min(p.y, (ground-anchor.y)/max(.001,zoom*cos(turn)));
		pixel = anchor + spin(turn)*p.xy*zoom;
		layer = (kind==1 ? .384 : .73)+p.z/2300.;
	}
	POSITION = vec4((pixel-frame_origin)/frame*2.-vec2(1.),layer,1.);
}

void fragment() {
	vec3 n = normalize(n_view);
	float sun = dot(n,normalize(vec3(-.72,-.49,.62)));
	sun = .10+.55*smoothstep(-.35,.17,sun)+.31*smoothstep(.27,.79,sun);
	float gloss = max(0.,dot(n,normalize(vec3(.19,-.68,1.))));
	float rim = pow(1.-abs(n.z),3.);
	vec3 base = pow(COLOR.rgb,vec3(2.2));
	float strength = .46;
	float a = atan(local.z,local.y);
	if (finish>6.5) {
		float grit = fract(sin(dot(floor(local*1.4),vec3(.923,4.65,7.83)))*1244.15);
		base *= .50+.79*grit;
		strength = .015;
	} else if (finish>5.5) {
		float knot = fract(sin(dot(floor(vec2(local.x*.26,a*9.)),vec2(1.7,3.8)))*917.31);
		base *= .75+.30*knot-.46*step(.91,knot);
		strength = .04;
	} else if (finish > 4.5) {
		base *= .82+.18*cos(local.x*3.2);
		strength = .13;
	} else if (finish > 2.5 && finish < 3.5) {
		base *= 1.+.13*sin(a*22.+local.x*.63)*sin(a*23.-local.x*.65);
		strength = .16;
	} else if (finish > 1.5 && finish < 2.5) {
		base *= 1.+.15*sin(a*22.-local.x*.42)+.09*sin(a*42.+local.x);
		strength = .04;
	}
	vec3 paint = base*(.14+sun*.86+n.z*.18);
	vec3 normal = normalize(surface);
	float cross_section = n.y;
	float crown = n.z/.8165;
	float highlight = exp(-95.*pow(abs(cross_section+.26),2.));
	float strip = exp(-960.*pow(abs(cross_section+.31),2.));
	float fill = exp(-17.*pow(abs(cross_section-.74),2.));
	float rib = sin(local.x*.95+5.*a);
	if (kind==0 && length(local.yz)<(span<3100. ? 30. : 25.) && local.x<span+10.) {
		float fabric = finish > 5.5 || (finish>1.5 && finish<2.5) ? .17 : 1.;
		float steel = finish < 1.5 ? 1. : 0.;
		float band = .13+.50*smoothstep(.01,.65,crown)+.29*smoothstep(.59,.94,crown);
		paint = base*(band+.15*cross_section);
		paint += vec3(.14,.155,.19)*fill*strength;
		paint += vec3(.53,.58,.64)*fabric*(.31*highlight+.41*strip)*(.41+strength);
		paint += vec3(.4,.26,.1)*steel*exp(-56.*pow(abs(cross_section-.51),2.));
		paint *= .61+.39*smoothstep(-.3,.4,crown);
		if (finish > 1.5 && finish < 2.5) paint *= .87+.13*rib;
	} else {
		paint *= .68+.32*abs(n.z);
		paint += vec3(.27,.29,.34)*pow(max(0.,dot(n,normalize(vec3(.48,-.4,.74)))),8.)*strength;
	}
	paint += strength*pow(gloss,38.)*vec3(1.,.89,.68);
	paint += strength*pow(max(0.,dot(n,normalize(vec3(.82,.31,.48)))),18.)*vec3(.54,.72,.92);
	if (span<3100. && kind==0 && finish>1.5 && finish<2.5 && local.x<580. && length(local.yz)<30.) {
		float grip = abs(cos(local.x*.13 + a*5.) * cos(local.x*.13 - a*5.));
		paint *= .59+.43*smoothstep(.04,.21,grip);
	}
	paint += vec3(.009,.013,.020)*rim;
	paint = mix(paint,vec3(.014,.011,.021),1.-smoothstep(.06,.22,abs(n.z)));
	// Warm sky on the lacquer and cooler bounced light from the water.
	float grain = fract(sin(dot(floor(local*.65),vec3(.917,2.073,3.98)))*422.95)-.5;
	float brush = sin(a*23.+local.x*.031)*cos(a*9.-local.x*.017);
	paint *= 1.+grain*.11+brush*.064;
	// Keep the enamel's body colour through reflections and the thin mip levels.
	float lacquer = smoothstep(.08,.38,max(base.r,base.g)-min(base.r,base.g));
	paint = mix(paint, vec3(.092,.12,.143),(.065+.07*max(n.y,0.))*(1.-lacquer));
	paint += base*lacquer*(.068+.21*sun)*smoothstep(.05,.46,abs(n.z));
	paint += vec3(.125,.075,.033)*pow(max(0.,-n.y),5.);
	float luma = dot(paint,vec3(.2126,.7152,.0722));
	paint = max(vec3(0.),mix(vec3(luma),paint,1.+.14*lacquer));
	vec3 tint = mix(vec3(1.),vec3(.32,.43,.65),night);
	if (kind==0 && local.x>span-640. && finish>3.5 && finish<4.5) {
		paint = mix(paint,base,.62);
		tint = mix(tint,vec3(1.),.66);
	}
	ALBEDO = paint*tint;
}
