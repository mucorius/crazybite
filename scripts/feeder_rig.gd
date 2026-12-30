extends Node2D

const Gear := preload("res://scripts/tackle.gd")
const Bed := preload("res://scripts/fishing_depth.gd")
const Bottom := preload("res://scripts/feeder_water.gd")
const Art := preload("res://scripts/tackle_art.gd")
const Fight := preload("res://scripts/line_fight.gd")

var _bank := Sprite2D.new()
var _bank_frame := Vector2.ZERO
var _bank_type := ""
var model := preload("res://scripts/feeder_model.gd").new()
var settled := false
var bottom_distance := 0
var sink_time := 0.
var planted := false
var resting := false
var bell := false
var speedup := false
var _post := 0.
var _lower := 0.
var _ground_contact := 0.
var _butt_ground := Vector2.ZERO
var _rear := Vector2.ZERO
const PLACE_DELAY := .17
const PLACE_TIME := 1.04
var _clip := 0.
var _flex := 0.
var _velocity := 0.
var _body := 0.
var _body_speed := 0.
var _feed := ""
var _dose := 0
var _filled := 0.
var _entry := Vector2.ZERO
var _splash_age := 10.
var _splash_size := 1.
var _time := 0.
var _basket := Vector2.ZERO
var _angle := 0.
var _zoom := 1.
var _slack := 0.
var _slide := 0.
var _ring := 0.
var _wake := 0.
var _tip_flow := 0.
var _current := 0.
var _sensitivity := 1.
var _inclination := 0.
var _bank_night := -1.
var _bank_rain := -1.
var _line_meter := 0.
var _end := Vector2.ZERO
var _hook := Vector2.ZERO
var _hook_angle := 0.
var _hook_scale := 1.
var _hook_tex: Texture2D
var _bait := ""
var _bite_height := 0.
var _has_link := false
var _landing := false
var _lost := false


func _ready() -> void:
	_bank.centered = false
	_bank.show_behind_parent = true
	_bank.region_enabled = true
	_bank.material = ShaderMaterial.new()
	_bank.material.shader = preload("res://shaders/feeder_bank.gdshader")
	add_child(_bank)
	add_child(model)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _place_bank(water: String, ext: Vector2) -> void:
	if _bank_type!=water or _bank_frame!=ext:
		_bank_type = water
		_bank_night = -1.
		_bank_rain = -1.
		_bank_frame = ext
		# Svitiaz already has a dry beach in its background.
		_bank.visible = water in ["tisza","dnipro"]
		if not _bank.visible: return
		_bank.texture = load("res://assets/tackle/feeder_banks.png")
		var gravel := water=="tisza"
		_bank.material.set_shader_parameter("gravel",gravel)
		_bank.region_rect = Rect2(0.,693. if gravel else 235.,1536.,318. if gravel else 263.)
		var height := ext.y*(.245 if gravel else .220)
		_bank.scale = Vector2(ext.x*1.04,height)/_bank.region_rect.size
		_bank.position = Vector2(-ext.x*.02,ext.y-height+1.)
	if not _bank.visible: return
	if not is_equal_approx(_bank_night,Loc.night_factor):
		_bank_night = Loc.night_factor
		_bank.material.set_shader_parameter("night",_bank_night)
	if not is_equal_approx(_bank_rain,Loc.rain_intensity):
		_bank_rain = Loc.rain_intensity
		_bank.material.set_shader_parameter("rain",_bank_rain)


func configure() -> void:
	model.configure(Loc.tackle)
	planted = Loc.tackle.has_item("fork")
	resting = false
	_lower = 0.
	attach_hook()
	settled = false
	_splash_age = 10.
	_flex = 0.
	_velocity = 0.
	_body = 0.
	_body_speed = 0.
	_filled = 1. if Loc.tackle.packed else 0.


func attach_hook(casting := false) -> void:
	var g := Loc.tackle
	_has_link = g.equipped.has("leader")
	if not _has_link: return
	var n = Gear.ITEMS[g.equipped.leader].size
	var key := "hook_half" if n is String else "hook"+str(n)
	if key=="hook4": key = "hook2"
	if key=="hook6": key = "hook8"
	_bite_height = g.hook_height()
	_hook_scale = _bite_height/Gear.ITEMS[key].height_px
	_bait = g.bait_id if g.bait_mounted or casting else ""
	_hook_tex = Art.rig(key,_bait)


func before_cast(water: String, distance: int) -> void:
	var g := Loc.tackle
	_feed = g.mixture if g.dose()>0 else ""
	_dose = g.dose()
	sink_time = Bottom.sink_seconds(water,g,distance)
	bottom_distance = Bottom.resting_point(water,g,distance)
	_current = Bottom.flow(water,bottom_distance)
	_sensitivity = .87 if g.is_heavy() else Bottom.tip_scale(water,bottom_distance,g.tip)
	# Height of the tip above the surface plus the actual chart depth.
	_inclination = atan2(.72+.1*Bed.bottom(water,bottom_distance),float(bottom_distance))
	settled = false
	speedup = false
	_lost = false


func splash(distance: int, point: Vector2) -> void:
	resting = planted
	_entry = point
	_splash_age = 0.
	_splash_size = (.42+.68/(1.+distance*.048))*sqrt(Loc.tackle.cast_weight()/70.)
	Soundscape.feeder_hit(distance,Loc.tackle.cast_weight())


func settle(age: float, bites) -> void:
	if settled or age < sink_time: return
	settled = true
	if _dose>0:
		bites.feed(_feed,bottom_distance,_dose)
	bites.reset()


func toggle_rest() -> void:
	if planted: resting = not resting


func toggle_bell() -> void:
	if not Loc.tackle.has_item("bell"): return
	bell = not bell
	if not bell: Soundscape.silence_bell()


func pick_up() -> void:
	resting = false
	bell = false
	Soundscape.silence_bell()


func _spring(bend: float, wanted: float, delta: float) -> void:
	var left := minf(delta,.18)
	var hz: float = 21. if Loc.tackle.is_heavy() else 19.+5.*Gear.TIPS[Loc.tackle.tip]
	while left>0.:
		var step := minf(1./120.,left)
		# The heavier sections recover more slowly than the coloured tip.
		var body_rate := hz*.65
		_body_speed += ((bend-_body)*body_rate*body_rate-1.42*body_rate*_body_speed)*step
		_body += step*_body_speed
		_velocity += ((wanted-_flex)*hz*hz-1.10*hz*_velocity)*step
		_flex += step*_velocity
		left -= step


# Share the game clock, drag physics, landing animation and camera with
# the float. There is no bobber or bobber magnifier in this presentation.
func pose(rig, dt: float) -> void:
	var gear := Loc.tackle
	var age: float = rig._age
	var ext: Vector2 = rig.extent
	var phase: int = rig.phase
	var water: String = rig.water
	_place_bank(water,ext)
	var cast: bool = phase==rig.Phase.CASTING
	var wait: bool = phase==rig.Phase.AFLOAT
	var retrieve: bool = phase==rig.Phase.RETRIEVING
	var fighting: bool = phase==rig.Phase.FIGHTING
	var flying: bool = phase==rig.Phase.HELD or cast
	var fight: Fight = rig.fight
	var range_m: float = rig.distance_m
	_time += dt
	_splash_age += dt
	_post = move_toward(_post,1. if planted else 0.,dt*2.15)
	# Seat the blank on the fork first, then pivot the rear grip down to
	# the bank. Picking it up reverses this path, even if interrupted.
	var lowering := wait and resting and _post>=.92 and age>=PLACE_DELAY
	var rate := (1./PLACE_TIME) if lowering else (2.08 if wait else 3.32)
	_lower = move_toward(_lower,1. if lowering else 0.,dt*rate)
	_clip = move_toward(_clip,1. if bell else 0.,dt*4.6)
	var rest := smoothstep(0.,.70,_lower)
	var idle := Vector2(6.*sin(_time*1.6)+4.*sin(_time*.71),7.8*sin(_time*1.29))
	var course := Bed.feeder_project(water,range_m).x
	var tip := ext*Vector2(.446,.225)+idle
	var butt := ext*Vector2(.646,.832)+idle*.14
	var slack := 7.
	var power: float = rig._power
	var softness := 2./float(Gear.TIPS[gear.tip]) if not gear.is_heavy() else 1.
	var load_bend := .046
	var signal_angle := .22
	# Look down the blank, with the reel foot below the handle.
	var roll := -2.11 if gear.is_heavy() else -2.17
	var lead_angle := .066*sin(_time*2.4)+.034*sin(_time*1.2)
	var on_bed := smoothstep(.0,maxf(.01,sink_time),age)
	var reaching := ext*Vector2(course+.018,.304)+idle*.40
	var in_hand := ext*Vector2(.666,.768)+idle*.26
	var current := _current
	# The sand shelf slopes to the right on Svitiaz. Both points of
	# support must stay on the dry side of each location’s waterline.
	var sand := water=="svitiaz"
	var bank := .884 if sand else (.863 if water=="tisza" else .879)
	# A lower rest on still water, leaving a little more line out of the
	# current on the Tisza. Both support points are fixed in the bank.
	var stand_butt := ext*Vector2(.651 if sand else .647,bank)-Vector2.DOWN*8.
	var aim_height := .381 if water=="tisza" else (.408 if gear.is_heavy() else .422)
	var stand_tip := ext*Vector2(.558 if sand else (.498 if water=="tisza" else .579),aim_height)
	var stake_floor := ext.y*(.868 if sand else bank-.043)
	_butt_ground = stand_butt+Vector2.DOWN*8.
	var seat := stand_butt.lerp(stand_tip,model.SEAT)
	var pivot := smoothstep(.697,1.,_lower)
	var above := ext*Vector2(.010,-.008)*(1.-pivot)
	var seat_butt := stand_butt+above
	var seat_aim := seat_butt+(seat-seat_butt)/model.SEAT
	var held_end := in_hand.lerp(seat_butt,rest)
	var held_aim := reaching.lerp(seat_aim,rest)
	_ground_contact = smoothstep(.65,1.,_lower)
	var swing := 0.
	var flight := 0.
	var line_end: Vector2 = rig.target
	var lag_px := 0.
	var lift := 0.
	var settling := 0.
	var hooking := false
	var immersion := 0.
	if cast:
		var wind := smoothstep(.0,rig.WINDUP,age)
		var drive := smoothstep(rig.WINDUP,rig.WINDUP+rig.FORWARD,age)
		var spring := sin(PI*drive)
		swing = wind*(1.-drive)
		butt = butt.lerp(in_hand,drive) + ext*Vector2(.022,-.174)*swing
		var backswing := ext*Vector2(1.156,-.177)
		tip = tip.lerp(backswing,wind).lerp(reaching,drive) - ext*Vector2(.18,.103)*spring
		roll -= .10*spring
		load_bend = .046+.13*sin(PI*wind)-.61*spring+.23*sin(PI*smoothstep(.81,1.12,age))
		signal_angle = .22*(1.-wind)-.74*spring+.49*sin(PI*smoothstep(.74,1.08,age))
		flight = clampf((age-rig.RELEASE)/(rig._landing-rig.RELEASE),0.,1.)
		slack = 8.+sin(PI*flight)*57.
	elif wait:
		immersion = smoothstep(0.,.32,age)
		var action: float = rig.bites.tip_tug() if settled else 0.
		settling = smoothstep(maxf(.0,sink_time-.36),sink_time+.32,age)
		tip = held_aim
		butt = held_end
		roll += .075*rest
		var ripple := (.009+.029*current)*sin(_time*6.4)+.009*sin(_time*10.6)
		# Only tension loads the blank. A fish swimming back toward us
		# relaxes both the preloaded tip and the body and pays out slack.
		var direct := 1.17 if gear.dose()==0 else lerpf(1.,.92,current)
		var pulse := action*direct
		# Current progressively loads the tip as the rig sinks. A short
		# steep line transfers the first knock more directly than a long one.
		var coupling := .93+.35*_inclination
		load_bend = .015+(.045+current*.022)*settling+.095*pulse*coupling
		signal_angle = settling*(.82+.24*current+ripple+.23*_inclination)
		if gear.is_heavy():
			load_bend = .035+settling*(.28+.07*current+.06*_inclination+ripple)
			signal_angle = minf(.83-load_bend,pulse*.68*coupling)
		else:
			signal_angle = (.40+.16*softness)*signal_angle + (1.12*_sensitivity*coupling if pulse>=0. else .87)*pulse
		slack = lerpf(56.,7.,settling)+maxf(0.,-action)*102.-maxf(0.,action)*5.
		line_end = ext*Bed.feeder_project(water,lerpf(range_m,float(bottom_distance),on_bed))
	elif fighting or retrieve:
		if fight:
			range_m = maxf(.5,fight.distance)
			hooking = fighting
		else:
			range_m = rig._return_range
		line_end = ext*Bed.feeder_project(water,range_m)
		var strain := clampf(fight.tension,.0,1.13) if fight else .18
		var sway := fight.sway if fight else 0.
		var bearing := line_end.x/ext.x
		line_end.x += ext.x*.106*sway
		var engage := smoothstep(.0,.38,age) if fighting else (1. if fight else 1.-rest)
		lift = smoothstep(.0,.76,age) if retrieve else 0.
		var set_hook := sin(PI*engage) if fighting else 0.
		immersion = 1.-lift
		var raised := ext*Vector2(bearing+.018,.259-.038*set_hook)
		var side := 0.
		var carried := fight.bend_load() if fight else strain
		var give := fight.hand_load(dt) if fight else 0.
		if fight:
			side = fight.follow_line((line_end.x-raised.x)/ext.x,dt)*ext.x
			lag_px = fight.line_lag*ext.x*engage*(1.-lift)
			# The angler yields and pivots slightly to keep the eye over the
			# line as the raised blank shortens in projection.
			raised += Vector2(side*(.72-.43*give),.079*ext.y*give)
		var home := tip
		if not fight: raised = ext*Vector2(line_end.x/ext.x-.012,.317)
		tip = held_aim.lerp(raised,engage).lerp(home,lift)
		# The butt clears the bankstick as the reel comes back into the hand.
		var raised_hand := ext*Vector2(bearing+.054 if fight else .59,.824)+Vector2(side*.14,ext.y*.024*give)
		butt = held_end.lerp(raised_hand,engage).lerp(butt,lift)
		roll += .075*rest*(1.-engage)
		butt -= Vector2(12.,38.)*set_hook
		# The heavy blank takes the whole load. Only the feeder has a
		# separate, faster and softer bite section.
		if gear.is_heavy():
			load_bend = lerpf(.32,.08+1.16*carried,engage)
			signal_angle = 0.
		else:
			# Oz rating governs mechanical flex. Flow-dependent bite
			# visibility is only used while waiting on the rest.
			var quiver := .91*sqrt(softness)*(1.-exp(-3.3*carried*softness))
			load_bend = lerpf(.06,.018+.70*pow(carried,1.55),engage)
			signal_angle = lerpf(.51,.13+quiver,engage)
		if fight and fight.state==Fight.State.BROKEN:
			load_bend = 0.
			signal_angle = 0.
		else:
			load_bend = lerpf(load_bend,.046,lift)
			signal_angle = lerpf(signal_angle,.22,lift)
		var free_line := fight.slack if fight else 0.
		slack = lerpf(1.6+free_line*75.+12.*(1.-smoothstep(.0,.32,strain)),7.,lift)
		roll += .022*sin(_time*3.1)*(1.-lift)
	_spring(load_bend,signal_angle,dt)
	model.pose(ext,butt,tip,_body,_flex,roll,flying,cast or (retrieve and rig._catch.visible),
			line_end-Vector2(lag_px,0.),range_m,immersion)
	_rear = butt
	model.position_rest(smoothstep(0.,1.,_post),stand_butt,stand_tip,stake_floor)
	model.indicator(smoothstep(.0,1.,_clip),_flex,dt)
	_slack = slack
	_angle = lead_angle
	_zoom = 1.
	_landing = retrieve and rig._catch.visible
	var hanging := model.tip()+Vector2.DOWN.rotated(lead_angle)*ext.y*.183
	if cast:
		# The body of the feeder lags the forward stroke and follows a
		# ballistic arc. The hooklink trails behind the heavier cage.
		var lag := smoothstep(.035,rig.RELEASE,age)
		var origin := ext*Vector2(.446,.408)+idle
		var release := ext*Vector2(1.08,-.059)
		var raised := origin.lerp(release,lag)+ext*Vector2(-.192,.042)*sin(PI*lag)
		var s := flight*(1.71-.71*flight)
		_basket = raised.lerp(line_end,s)
		_basket.y -= ext.y*(.15+.105*power)*4.*flight*(1.-flight)
		_angle = lead_angle-.85*lag+2.6*sin(PI*flight)
		_zoom = 1./(1.+range_m*.12*flight)
	elif not flying:
		_basket = line_end.lerp(hanging,lift)
		_basket.y -= 125.*sin(PI*lift)
		_zoom = smoothstep(.21,.89,lift)
		if wait: _zoom = (1.-smoothstep(.0,.18,age))/(1.+range_m*.12)
	else:
		_basket = hanging
	_hook_angle = _angle+.14*sin(_time*2.92)
	if cast: _hook_angle -= 2.64*sin(PI*flight)
	var cm: float = Gear.ITEMS.get(gear.equipped.get("leader",""),{}).get("cm",50)
	var leader := (134.+cm*1.55)*_zoom
	var tail := Vector2.DOWN.rotated(_hook_angle)
	# A paternoster eye sits beside the cage. A running lead is threaded
	# inline, so the hooklength starts at its lower swivel.
	_slide = 0.
	if gear.dose()==0:
		# The lead runs along the braid between the tip and stopper.
		# The force of the cast pulls it back to the bead.
		if cast:
			_slide = (sin(PI*smoothstep(.03,rig.RELEASE,age))*37.+sin(PI*flight)*18.)*_zoom
		if retrieve and not fight:
			_slide = sin(PI*lift)*28.*_zoom
		_end = _basket + Vector2.DOWN.rotated(_angle)*(90.*_zoom+_slide)
	else:
		_end = _basket + Vector2(12.,8.).rotated(_angle)*_zoom
		if not cast: tail = tail.rotated(-.15)
	_hook = _end+tail*leader
	if _landing:
		_hook = rig._catch.animate(age,ext,_hook,_end)
		if fight.needs_net():
			_basket = _hook - Vector2(38.,171.)*lift
			_end = _basket+Vector2(0.,gear.dose() if gear.dose() else 90.)*lift
			_zoom = lift
	_lost = retrieve and fight and fight.state==Fight.State.BROKEN
	rig._bob = line_end if wait or hooking else _basket
	if phase==rig.Phase.HELD:
		_filled = move_toward(_filled,1. if gear.packed else 0.,dt*2.38)
	elif cast:
		_filled = 1. if _dose>0 else 0.
	else: _filled = 0.
	_line_meter = range_m
	_tip_flow = current
	_ring = 0.
	if wait and age>.49:
		_ring = smoothstep(.49,1.08,age)*(.35+absf(rig.bites.tip_tug())*.65)
		_wake = .07+.27*current
	elif fighting or (retrieve and not fight):
		_ring = (1.-lift)*.95
		_wake = (.3+.67*fight.tension) if fight else (.76 if speedup else .51)
	var live := _bait==Gear.LIVE and _has_link and not _landing and not _lost
	var mouth := _hook + Vector2(-.45,.72).rotated(_hook_angle)*_bite_height*_zoom
	model.live_bait(mouth,_hook_angle,_zoom if live else 0.,_time)
	model.payload(_basket,_angle,.52+.17*sin(_time*1.6)+flight*4.,1.15*_zoom,_filled,gear.mixture if phase==rig.Phase.HELD else _feed)
	queue_redraw()


func _thread(a: Vector2, b: Vector2, sag: float, color: Color, width := 1.9) -> void:
	var line := PackedVector2Array()
	for i in 17:
		var u := i/16.
		line.append(a.lerp(b,u)+Vector2(-.23,1.)*sag*sin(PI*u))
	draw_polyline(line,Color(.04,.08,.105,.34),width+1.6,true)
	draw_polyline(line,color,width,true)


func _draw() -> void:
	if not visible or model._guides.is_empty(): return
	if _post>.82:
		var contact := smoothstep(.82,1.,_post)
		draw_set_transform(model._foot,.024,Vector2(1.,.23))
		for i in 5: draw_circle(Vector2.ZERO,25.-4.*i,Color(.078,.06,.044,.23*contact),true,-1.,true)
		draw_set_transform(Vector2.ZERO)
	if _lower>.35:
		# Soft penumbra during descent and denser contact at the butt cap.
		var alpha := smoothstep(.35,.91,_lower)
		var spot := Vector2(_rear.x,_butt_ground.y)
		var lift := maxf(.0,spot.y-_rear.y-8.)
		draw_set_transform(spot,-.12,Vector2(1.,.28))
		for i in 8:
			var radius := 49.-4.7*i+lift*.28
			var shade := (.043+.086*_ground_contact)*alpha
			draw_circle(Vector2(-4.,0.),radius,Color(.055,.032,.02,shade),true,-1.,true)
		draw_set_transform(Vector2.ZERO)
		var a := spot+Vector2(-1.,-2.)
		for i in 6:
			draw_line(a,a+Vector2(-61.,-16.),Color(.06,.035,.02,.062*_ground_contact),32.-i*4.2,true)
	if Loc.visual_effects_enabled:
		if _splash_age<1.53: _splash()
		if _ring>.01: _contact()
	var line := model.line_path()
	var tint := Color("e4edbbdb").lerp(Color("aec3c7ba"),Loc.night_factor)
	if Loc.tackle.is_heavy(): tint = Color("c4d48ce3").lerp(Color("b2c8a9cc"),Loc.night_factor)
	draw_polyline(line,Color(.04,.08,.1,.4),3.1,true)
	draw_polyline(line,tint,1.83,true)
	_thread(model.tip(),_basket,_slack,tint)
	if _zoom<.02: return
	if not _has_link or _lost: return
	if Loc.tackle.dose()==0:
		var tail := Vector2.DOWN.rotated(_angle)
		draw_line(_basket+tail*80.*_zoom,_end,tint,1.8,true)
		draw_circle(_end-tail*5.*_zoom,3.8*_zoom,Color("824123"),true,-1.,true)
		draw_circle(_end-tail*6.*_zoom,2.1*_zoom,Color("ffd074"),true,-1.,true)
		draw_arc(_end,3.1*_zoom,0.,TAU,10,Color("a7a5a2"),1.8,true)
	_thread(_end,_hook,4.*_zoom,Color("f7f1dfce"),1.54)
	if _landing: return
	var k := _zoom*_hook_scale
	draw_set_transform(_hook,_hook_angle,Vector2.ONE*k)
	var lit := Color.WHITE.lerp(Color("8393af"),Loc.night_factor)
	draw_texture_rect(_hook_tex,Art.HOOK_RECT,false,lit)
	var h := _bite_height/_hook_scale
	if _bait=="corn":
		var grain := Vector2.ONE*clampf(h*.86,16.,29.)
		draw_texture_rect(Art.CORN,Rect2(Vector2(-.34,.73)*h-grain*.5,grain),false,lit)
	draw_set_transform(Vector2.ZERO)


func _contact() -> void:
	# A subtle break in the reflections where the line enters the water.
	# Scale with distance and the actual pull, then drift downstream.
	var scale_at_range := .23+.95/(1.+.093*_line_meter)
	var strength := _ring*(.65+.35*_wake)
	var moon := Color("fff3db").lerp(Color("acc9e9"),Loc.night_factor)
	for i in 3:
		var u := fposmod(_time*(.54+.47*_wake)+i/3.,1.)
		var d := Vector2(-32.*_tip_flow,-4.)*scale_at_range*u
		draw_set_transform(_basket+d,.046*sin(_time+i),Vector2(1.,.22))
		var radius := (.14+.86*u)*scale_at_range*(42.+71.*_wake)
		var a := i*2.7+_time*.24
		var opacity := sin(u*PI)*strength
		draw_arc(Vector2.ZERO,radius,a,a+5.68,25,Color(.045,.148,.176,opacity*.85),3.7,true)
		draw_arc(Vector2.ZERO,radius+2.,a+.36,a+4.99,25,Color(moon,opacity*.78),2.26,true)
	draw_set_transform(Vector2.ZERO)
	draw_line(_basket,_basket+Vector2(-1.,4.)*scale_at_range,Color(moon,strength*.76),1.87,true)


func _splash() -> void:
	var age := _splash_age
	for i in 3:
		var phase := clampf((age-.094*i)/1.21,.0,1.)
		if phase<=.0 or phase>=1.: continue
		var radius := (24.+138.*sqrt(phase))*_splash_size
		draw_set_transform(_entry,0.,Vector2(1.,.276))
		draw_arc(Vector2.ZERO,radius,-.17+i*1.5,5.75+i*1.5,54,Color(.11,.20,.22,.52*(1.-phase)),6.,true)
		draw_arc(Vector2.ZERO,radius+4.,.20+i*1.5,5.90+i*1.5,54,Color(1.,.95,.85,.85*(1.-phase)),4.6,true)
	draw_set_transform(Vector2.ZERO)
	if age>.71: return
	for i in 31:
		var a := i*2.4
		var u := minf(1.,age/(.28+.41*absf(sin(a))))
		var d := Vector2(96.*cos(a)*u,22.*sin(a)*u-u*(1.-u)*(115.+255.*absf(cos(1.47*a))))
		var p := _entry + d*_splash_size
		draw_line(p,p+Vector2(-4.*cos(a),9.*(1.-u))*_splash_size,Color(1.,.96,.89,.87*(1.-u)),maxf(.1,5.3*_splash_size*(1.-u)),true)
