shader_type canvas_item;
render_mode unshaded;

// Fixed calibrated ring surrounding the moving cap. Local +X is the
// indicator. UV and screen Y both increase downwards (clockwise).
uniform float angle = -1.570796;
uniform float pressed = 0.0;
const float SWEEP = PI*1.5;

float disc(float r, float edge, float aa) {
	return 1.0-smoothstep(edge-aa,edge+aa,r);
}

vec3 scale_color(float t) {
	vec3 green = mix(vec3(.15,.73,.46),vec3(.62,.86,.37),smoothstep(.0,.38,t));
	vec3 amber = mix(green,vec3(1.,.79,.25),smoothstep(.36,.53,t));
	return mix(amber,vec3(1.,.26,.19),smoothstep(.55,.93,t));
}

void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	float aa = max(fwidth(r)*.64,.002);
	float a = atan(p.y,p.x+.00001);
	float level = mod(a+PI*1.25,TAU)/SWEEP;
	float light = clamp(.48-.31*p.x-.46*p.y,0.,1.);
	vec3 brass = mix(vec3(.51,.32,.16), vec3(1.,.90,.64),light);
	vec3 steel = mix(vec3(.25,.28,.31), vec3(.92,.9,.82),light);
	vec3 ink = vec3(.067,.093,.116);
	float shadow = .50*disc(length(p-vec2(.01,.048)),.931,.052);
	float mask = disc(r,.933,aa);
	vec3 color = mix(brass*.48,brass,disc(r,.919,aa));
	color = mix(color,ink,disc(r,.895,aa));
	// Amber in the middle, red at the tightest stop.
	float rail = disc(abs(r-.813),.048,aa);
	rail *= 1.-smoothstep(1.-aa*.25,1.+aa*.25,level);
	color = mix(color,scale_color(level)*(.91+.14*light),rail);
	float ticks = (1.-smoothstep(.011,.011+aa,abs(fract(level*9.+.5)-.5)*.49))*step(level,1.008);
	color = mix(color,vec3(1.,.94,.76),ticks*disc(abs(r-.74),.042,aa));
	// Scalloped grip, a dark bevel and a raised brushed bar turn together.
	vec2 axis = vec2(cos(angle),sin(angle));
	vec2 q = vec2(dot(p,axis),dot(p,vec2(-axis.y,axis.x)))*(1.+pressed*.036);
	float radius = length(q);
	float ribs = .5+.5*cos((a-angle)*26.);
	float ridge = radius-.023*ribs;
	color = mix(color,vec3(.025,.037,.045),disc(ridge,.673,aa));
	color = mix(color,steel*(.32+.54*ribs),disc(ridge,.635,aa));
	color = mix(color,ink*.68,disc(radius,.549,aa));
	color = mix(color,vec3(.115,.16,.193)*(.62+.92*light),disc(radius,.515,aa));
	float bar = length(vec2(max(0.,abs(q.x)-.411),q.y));
	color = mix(color,ink*.4,disc(bar,.196,aa));
	color = mix(color,brass,disc(bar,.17,aa));
	color = mix(color,brass*.39,disc(bar,.127,aa));
	color = mix(color,steel*(.33+.13*pressed),disc(bar,.105,aa));
	color = mix(color,brass*.94,disc(radius,.343,aa));
	color = mix(color,ink*(1.+light*.27),disc(radius,.309,aa));
	float pointer = max(max(.433-q.x,q.x-.851),abs(q.y)-.36*(.86-q.x));
	color = mix(color,vec3(.16,.095,.052),disc(pointer,.031,aa));
	color = mix(color,mix(vec3(1.,.74,.34),vec3(1.,.995,.87),smoothstep(.45,.75,q.x)),disc(pointer,.004,aa));
	color += vec3(.139,.102,.051)*pressed*disc(abs(r-.897),.022,aa);
	COLOR *= vec4(mix(vec3(.025,.019,.012),color,mask),max(mask,shadow));
}
