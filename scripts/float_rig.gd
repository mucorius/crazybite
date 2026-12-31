extends Node2D

signal phase_changed
signal finished

const Fight := preload("res://scripts/line_fight.gd")
const Bed := preload("res://scripts/fishing_depth.gd")
var water := ""
var bites := preload("res://scripts/float_bites.gd").new()
var fight: Fight
var unlikely := false
var _last_drag := 7

const Art := preload("res://scripts/tackle_art.gd")
const Gear := preload("res://scripts/tackle.gd")
const LENS := preload("res://shaders/float_lens.gdshader")
const SCENERY_LENS := preload("res://shaders/float_scenery_lens.gdshader")
var scenery: Texture2D
const VIEW := preload("res://shaders/float_view.gdshader")
const THREAD := Color("fbf4dfcf")
const SAG := Vector2(-.42, 1.)
const Landing := preload("res://scripts/landing.gd")
var _catch := Landing.new()
const Feeder := preload("res://scripts/feeder_rig.gd")
var feeder: Feeder
var _model := preload("res://scripts/rod_mesh.gd").new()
var _hook_texture: Texture2D
var distance_m := 8
const WINDUP := .51
const FORWARD := .30
const RELEASE := WINDUP + .20
var _power := 0.
var _hook_angle := 0.
var _hook_zoom := 1.
var _landing := 1.04
var _length := 4.
var _load := 1.
var _keel: Vector2
var _flex := 0.
var _flex_speed := 0.
const HELD_SCALE := .281
const LENS_SCALE := .219
# Perspective distance at which a float appears half its held size.
const HALF_SIZE_M := 7.5
var _shown_scale := HELD_SCALE
const RETURN := 0.94

enum Phase { HELD, CASTING, AFLOAT, RETRIEVING, FIGHTING }
var phase := Phase.HELD
var extent := Vector2(1080, 1920)
var target := Vector2(522, 1260)
# Aim error is sampled once per float cast, in shoreline coordinates.
# The selected metre, depth profile and groundbait odds stay unchanged.
var _spread := Vector2.ZERO
var _cast_rng := RandomNumberGenerator.new()
var _t := 0.0
var _age := 0.0
var _bolo := false
var _pickup := 0.
var _return_range := 0.
# Lift the last metre with the rod instead of winding the float into the tip.
const LIFT_RANGE := 1.
var _pear := false
var _line_color := THREAD
var _shown_bait := ""
var _hook_scale := 1.
var _view := ColorRect.new()
var _lens := ColorRect.new()
var _copy := BackBufferCopy.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Sample the water before _draw adds the screen-resolution line and splash.
	_copy.show_behind_parent = true
	_copy.visible = false
	_lens.visible = false
	add_child(_copy)
	_copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	for node in [_view, _lens]:
		var mat := ShaderMaterial.new()
		mat.shader = VIEW
		if node == _lens:
			mat.shader = SCENERY_LENS if scenery else LENS
			if scenery: mat.set_shader_parameter("scene", scenery)
		mat.set_shader_parameter("scale_factor", LENS_SCALE)
		mat.set_shader_parameter("center", Vector2(0,-64))
		mat.set_shader_parameter("span", Vector2(256,640))
		node.material = mat
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The blank crosses in front of the float and its wake. Only the inset
	# and a landed fish belong in the foreground.
	add_child(_view)
	add_child(_model)
	add_child(_lens)
	add_child(_catch)
	_view.size = Vector2.ONE * 392
	_lens.size = Vector2.ONE * 408


func configure() -> void:
	var gear := Loc.tackle
	_view.visible = not gear.is_feeder()
	_model.visible = not gear.is_feeder()
	_lens.hide()
	_copy.hide()
	if feeder: feeder.visible = gear.is_feeder()
	_bolo = gear.equipped.rod == "bolo" or gear.is_feeder()
	_length = Gear.ITEMS[gear.equipped.rod].length_m
	if gear.is_feeder():
		if not feeder:
			feeder = Feeder.new()
			add_child(feeder)
			move_child(feeder,_catch.get_index())
		_pickup = Gear.pickup_m(gear.equipped.reel)
		feeder.configure()
		_update_pose()
		queue_redraw()
		return
	_load = sqrt(Gear.ITEMS[gear.equipped.float].weight)
	var reel_id: String = gear.equipped.get("reel", "")
	_pickup = Gear.pickup_m(reel_id) if _bolo else 0.
	_model.configure(_bolo, _length, reel_id)
	_pear = gear.equipped.float == "pear"
	_line_color = THREAD if Gear.ITEMS[gear.equipped.line].type == "mono" else Color("bacc77ed")
	_lens.material.set_shader_parameter("line_color", _line_color)
	_show_hook()
	for node in [_view, _lens]:
		node.material.set_shader_parameter("bobber_view", Art.PEAR if _pear else Art.STICK)
	_update_pose()


func _show_hook() -> void:
	var gear := Loc.tackle
	if not gear.is_feeder() and not gear.equipped.has("hook"): return
	if phase == Phase.HELD and gear.quantity(gear.bait_id) == 0:
		gear.bait_id = ""
	if gear.is_feeder():
		feeder.attach_hook(phase==Phase.CASTING)
		return
	_shown_bait = gear.bait_id if gear.bait_mounted or phase == Phase.CASTING else ""
	_hook_texture = Art.rig(gear.equipped.hook, _shown_bait)
	_hook_scale = Gear.ITEMS.hook6.height_px / Gear.ITEMS.hook8.height_px if gear.equipped.hook == "hook6" else 1.


func _change(next: Phase) -> void:
	phase = next
	if next in [Phase.CASTING, Phase.HELD]:
		_show_hook()
	_age = 0.
	phase_changed.emit()


func update_target() -> void:
	if Loc.tackle.is_feeder():
		target = extent * Bed.feeder_project(water, distance_m)
	else:
		target = extent * (Bed.project(water, distance_m) + _spread)


func _aim_cast() -> void:
	_spread = Vector2.ZERO
	if not Loc.tackle.is_feeder():
		# A circular grouping seen at a shallow angle looks like an ellipse.
		var error := Vector2.from_angle(_cast_rng.randf()*TAU) * sqrt(_cast_rng.randf())
		var scale_at_range := HALF_SIZE_M / (HALF_SIZE_M + distance_m)
		_spread = error * Vector2(.048, .015) * lerpf(.55, 1., scale_at_range)
	update_target()


func act() -> void:
	if phase == Phase.HELD:
		if distance_m < Bed.MIN_RANGE or distance_m > mini(Loc.tackle.reach_m(),Bed.max_cast(water)): return
		if Loc.tackle.is_feeder(): feeder.before_cast(water,distance_m)
		if not Loc.tackle.begin_cast(): return
		_aim_cast()
		Loc.save_settings()
		fight = null
		_power = clampf((distance_m-2.)/(Loc.tackle.reach_m()-2.),0.,1.)
		_landing = RELEASE + .31 + sqrt(float(distance_m))*.131
		if Loc.tackle.is_feeder():
			_landing = RELEASE + .49 + sqrt(float(distance_m))*.279
		_change(Phase.CASTING)
	elif phase == Phase.AFLOAT:
		var metres := distance_m
		if Loc.tackle.is_feeder():
			if feeder.settled: metres = feeder.bottom_distance
			feeder.pick_up()
		if bites.hooked() and (not Loc.tackle.is_feeder() or feeder.settled):
			if Loc.tackle.bait_mounted:
				Loc.tackle.discard_mounted_bait()
				Loc.save_settings()
			fight = Fight.new(bites.species,bites.weight(Loc.tackle.is_heavy()),metres,Loc.tackle)
			fight.secret = (Loc.Economy.SECRETS[water].id == fight.species
				and bites.rng.randf() < Loc.Economy.SECRET_CHANCE)
			fight.drag = _last_drag
			_change(Phase.FIGHTING)
		else:
			_return_range = metres
			_change(Phase.RETRIEVING)


func _wind(turns: float, delta: float) -> void:
	if Loc.tackle.is_feeder(): feeder.model.wind(turns)
	else: _model.wind(turns)
	if delta > 0. and turns > 0.:
		Soundscape.retrieve(turns / delta)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	bites.age_spots(delta)
	_t += delta
	var previous_age := _age
	_age += delta
	if phase == Phase.CASTING and _age < _landing:
		if previous_age < WINDUP and _age >= WINDUP:
			Soundscape.cast_rod(_power, _bolo)
		if _bolo and previous_age < RELEASE and _age >= RELEASE:
			if Loc.tackle.is_feeder(): Soundscape.feeder_release(_power,_landing-RELEASE)
			else: Soundscape.release_line(_power, _landing - RELEASE)
	if phase == Phase.CASTING and _age >= _landing:
		bites.reset()
		var metres := feeder.bottom_distance if Loc.tackle.is_feeder() else distance_m
		unlikely = bites.chances(water,Loc.tackle,metres,Loc.is_night()).is_empty()
		if Loc.tackle.is_feeder(): feeder.splash(distance_m,target)
		else: Soundscape.splash(distance_m, Gear.ITEMS[Loc.tackle.equipped.float].weight)
		_change(Phase.AFLOAT)
	elif phase == Phase.AFLOAT:
		var was_hooked := bites.hooked()
		var had_bait := not bites.bait_taken
		if Loc.tackle.is_feeder():
			feeder.settle(_age,bites)
			if feeder.settled: bites.update(delta,water,feeder.bottom_distance)
			if not was_hooked and bites.hooked() and feeder.bell:
				Soundscape.ring_bell()
		else:
			bites.update(delta,water,distance_m)
			if not was_hooked and bites.hooked(): Soundscape.float_dip(distance_m, _pear)
		if had_bait and bites.bait_taken:
			# Soft bait was already deducted on cast. Only charge a mounted piece.
			if Loc.tackle.bait_mounted:
				Loc.tackle.discard_mounted_bait()
				Loc.save_settings()
			_show_hook()
			phase_changed.emit()
	elif phase == Phase.FIGHTING:
		fight.advance(delta)
		if fight.paying_out:
			Soundscape.reel_drag(fight.payout_speed * fight.clicks_per_metre)
		if _bolo: _wind(fight.handle_turns, delta)
		if fight.state != Fight.State.ACTIVE:
			_catch.hide()
			if fight.needs_net() and fight.state in [Fight.State.ESCAPED,Fight.State.BROKEN]:
				bites.scatter(fight.hooked_at)
			if fight.state == Fight.State.BROKEN:
				Loc.tackle.lose_hook()
				Loc.save_settings()
			if fight.state in [Fight.State.LANDED,Fight.State.SCOOPING]:
				_catch.prepare(fight,_bob)
			_last_drag = fight.drag
			_change(Phase.RETRIEVING)
	elif phase == Phase.RETRIEVING:
		if _bolo and not fight and _return_range > LIFT_RANGE:
			var rate := 4. if Loc.tackle.is_feeder() and feeder.speedup else 1.
			var metres := minf(_return_range - LIFT_RANGE, delta * Gear.HANDLE_RPS * _pickup * rate)
			_return_range -= metres
			_wind(metres / _pickup, delta*rate)
			# The short lifting animation starts only at the bank.
			_age = 0.
		if _age >= (_catch.duration if _catch.visible else RETURN):
			if _catch.visible:
				_catch.hide()
				fight.state = Fight.State.LANDED
			_spread = Vector2.ZERO
			update_target()
			_change(Phase.HELD)
			if fight: finished.emit()
	_update_pose(delta)


var _tip: Vector2
var _bob: Vector2
var _hook_pos: Vector2
var _swing: float
var _bend: float
var _wet: float
var _air_pull := 0.
var _slack: float
var _resting := 0.

# Damped tip deflection. Longer sections and heavier floats take more
# time to recover. Substeps keep the response stable across frame rates.
func _flex_tip(force: float, delta: float) -> void:
	var remaining := minf(delta,.12)
	var frequency := 22. * pow(4./_length,1.5) / sqrt(_load)
	while remaining > 0.:
		var step := minf(remaining,1./120.)
		_flex_speed += ((force-_flex)*frequency*frequency - 1.03*frequency*_flex_speed)*step
		_flex += step*_flex_speed
		remaining -= step


func _update_pose(delta := 0.) -> void:
	_air_pull = 0.
	if Loc.tackle.is_feeder():
		feeder.pose(self,delta)
		if phase == Phase.FIGHTING: _catch.show_run(fight,_bob,extent.x)
		return
	var h := extent.y
	var w := extent.x
	var breath := Vector2(sin(_t*1.65)*10.+sin(_t*.69)*7., sin(_t*1.26)*13.)
	var reach_scale := _length / 4.
	var held := Vector2(w*(.43-.04*reach_scale),h*(.395-.166*reach_scale)) + breath*reach_scale
	var low := Vector2(w*(.66-.113*reach_scale),h*(.598-.123*reach_scale)) + breath*.45
	var back := Vector2(w*.716,h*(.235-.081*reach_scale))
	var overhead := Vector2(w*(1.16+.30*_power),-h*(.21+.15*_power))
	var drive := 0.
	var lift := 0.
	var recovery := 0.
	var wind := 0.
	var reach := 0.
	var flight := 0.
	var arc := 0.
	var flex := 0.
	var zoom := 0.
	var strain := 0.
	var engage := 0.
	var bearing := .5
	var dip := 0.
	var range_m := float(distance_m)
	var aim := target
	if fight and phase in [Phase.FIGHTING,Phase.RETRIEVING]:
		var relax := .14 if fight.state == Fight.State.BROKEN else .48
		engage = smoothstep(0.,.42,_age) if phase == Phase.FIGHTING else 1.-smoothstep(0.,relax,_age)
		strain = fight.hand_load(delta)
		range_m = maxf(.5,fight.distance)
		aim = extent * Bed.project(water,range_m)
		bearing = aim.x/w
		if phase == Phase.FIGHTING: aim += extent * _spread * (1.-engage)
		aim.x += w*.126*fight.sway*engage
		low = low.lerp(Vector2(w*(bearing+.024),h*.292),engage)

	_wet = 0.
	match phase:
		Phase.CASTING:
			# Raise the hand and take the tip out of frame. Accelerate the
			# blank first, then let the tackle follow through on its own arc.
			wind = smoothstep(0.,WINDUP,_age)
			drive = smoothstep(WINDUP,WINDUP+FORWARD,_age)
			lift = wind*(1.-drive)
			reach = drive
			flight = clampf((_age-RELEASE)/(_landing-RELEASE),0.,1.)
			arc = 4.*flight*(1.-flight)
			recovery = smoothstep(WINDUP+FORWARD,WINDUP+FORWARD+.23,_age)
			var load_up := 73.*sin(wind*PI)-174.*sin(drive*PI)
			flex = (load_up+96.*sin(recovery*PI))*(.73+.37*_power)
			_wet = smoothstep(_landing-.035,_landing,_age)
		Phase.AFLOAT:
			reach = 1.
			flight = 1.
			_wet = 1.
			zoom = smoothstep(.08,.38,_age)
			dip = bites.dip()
		Phase.FIGHTING:
			reach = 1.
			flight = 1.
			_wet = 1.
			dip = .52+.25*sin(_age*5.)
			flex = -78.*sin(PI*smoothstep(0.,.35,_age))
		Phase.RETRIEVING:
			if _bolo and not fight:
				range_m = _return_range
				aim = extent * (Bed.project(water, range_m) + _spread * (range_m / distance_m))
			reach = 1.-smoothstep(0.,.32,_age)
			wind = .47*smoothstep(0.,.28,_age)*(1.-smoothstep(.28,RETURN,_age))
			flight = 1.-smoothstep(.045,.84,_age)
			arc = sin(PI*clampf((_age-.045)/.795,0.,1.))*.65
			flex = -90.*sin(PI*reach)
			if fight and fight.state == Fight.State.BROKEN:
				# The loaded tip springs back as the leader parts below the float.
				flex -= 225.*exp(-_age*13.)
			_wet = 1.-smoothstep(.015,.095,_age)
			zoom = 0. if fight else 1.-smoothstep(0.,.12,_age + (distance_m - range_m) * .45)
	_flex_tip(flex*reach_scale*sqrt(_load),delta)
	var drop := 63. + float(Loc.tackle.depth_dm)*6.8
	var swing := .093*sin(_t*2.35)+.035*sin(_t*1.31)
	_base = Vector2(w+42.,h*.890) if _bolo else Vector2(w+52.,h*.916)
	_tip = held.lerp(low,reach).lerp(back,wind)
	_swing = swing - wind*.24 + arc*.42
	# Sliding the float up a fixed line transfers length from above the float
	# to the leader. The hanging hook stays at the same overall distance.
	var free_line := h*(.20+.082*reach_scale)
	if not _bolo: free_line -= (Loc.tackle.depth_dm-10)*6.8
	var hanging := _tip + Vector2.DOWN.rotated(_swing) * free_line
	if phase == Phase.CASTING:
		_base += Vector2(w*.098,-h*.139)*lift
		var backswing := held.lerp(overhead,wind) + Vector2(-w*.105,-h*.134)*sin(PI*wind)
		var stop := Vector2(-w*.10,h*.064)*(1.-recovery)
		_tip = backswing.lerp(low+stop,drive)+Vector2(-w*.26,-h*.103)*sin(PI*drive)
		# The tackle trails the raised tip instead of mirroring its rotation.
		# Its release position is independent of the forward stroke.
		var lag := smoothstep(.045,RELEASE,_age)
		var start := held+Vector2.DOWN.rotated(swing)*free_line
		var release := Vector2(w*(1.06+.08*_power),-h*(.125+.043*_power))
		hanging = start.lerp(release,lag)+Vector2(-w*.21,h*.118)*sin(PI*lag)
		_swing = swing*(1.-lag)-.89*lag-.74*arc
	_tip += Vector2(.31,.44)*_flex
	_bend = lerpf(36.,48.,reach)*reach_scale*sqrt(_load) + .82*_flex
	var bobbing := Vector2(6.*sin(_t*1.55),3.2*sin(_t*2.9)+1.2*sin(_t*4.86))
	var tilt := .11 + .066*sin(_t*2.36) + dip*.36
	bobbing.x += dip*20.
	if phase == Phase.AFLOAT:
		bobbing.y += 14.*exp(-5.*_age)*sin(_age*15.)
		tilt += .5*exp(-4.*_age)*sin(_age*12.)
	# The shot settles after splashdown. Re-tensioning during retrieval
	# stands the float back up before lifting it clear of the surface.
	if phase == Phase.AFLOAT:
		var rest := Bed.slack_fraction(Loc.tackle.depth_dm,Bed.bottom(water,distance_m))
		_resting = rest * smoothstep(.16,.88,_age)
	elif phase == Phase.RETRIEVING:
		_resting = move_toward(_resting,0.,delta*5.)
	else:
		_resting = 0.
	tilt = lerpf(tilt,1.535+.036*sin(_t*2.9),_resting)
	if phase == Phase.CASTING:
		# Fast horizontal launch and gravity-driven descent. Longer casts
		# spend more time in the air with a higher release.
		_bob = hanging.lerp(aim+bobbing,flight)
		_bob.x -= (hanging.x-target.x)*flight*(1.-flight)*.97
		_bob.y -= h*(.047+.056*_power)*arc
	else:
		_bob = hanging.lerp(aim+bobbing,flight) + Vector2(-79.,-h*.164)*arc
	var angle := lerpf(_swing,tilt,flight)
	# Use the same perspective on the way out and back, including the leader.
	var perspective := HALF_SIZE_M / (HALF_SIZE_M + range_m * flight)
	_shown_scale = HELD_SCALE * perspective
	_keel = _bob + Art.KEEL.rotated(angle)*_shown_scale
	_hook_angle = _swing + .09*sin(_t*2.35-.8) - arc*.86
	if phase == Phase.CASTING:
		# The leader streams behind the float, then folds down into the water.
		_hook_angle = lerpf(_hook_angle,-2.62,smoothstep(.04,.44,flight))
		_hook_angle = lerpf(_hook_angle,.0,smoothstep(.78,1.,flight))
	_hook_zoom = perspective
	_hook_pos = _keel + Vector2.DOWN.rotated(_hook_angle)*drop*perspective*(1.-flight*.6)
	if phase == Phase.RETRIEVING and _catch.visible:
		_hook_pos = _catch.animate(_age,extent,_hook_pos,_keel)
		if fight.needs_net():
			# Follow the hook eye as the fish settles into the basket.
			_bob = _hook_pos - Vector2(0,drop*.65+60.)*smoothstep(.0,.54,_age)
			_keel = _bob + Art.KEEL.rotated(angle)*_shown_scale
			_wet = 1.-smoothstep(.1,.55,_age)
	_slack = 1.5+fight.slack*64. if phase == Phase.FIGHTING else 8. + arc*60. + reach*6.
	# Resolve the fish first. When a trout clears the surface, the force
	# on the blank now comes from its mouth, not the old water contact.
	var anchor := _bob
	if phase == Phase.FIGHTING:
		_catch.show_run(fight,_bob,w)
		_air_pull = _catch.line_lift()*(1.-smoothstep(.10,.82,fight.slack))
		if _air_pull > 0.:
			_hook_pos = _catch.jaw()
			anchor = _bob.lerp(_hook_pos,_air_pull)
	var bend_entry := anchor
	if fight and phase in [Phase.FIGHTING,Phase.RETRIEVING]:
		var side := fight.follow_line((anchor.x-_tip.x)/w,delta)*w*flight
		bend_entry.x -= fight.line_lag*w*engage
		var grip_offset := .052 if _bolo else .115
		var track := .14 if _bolo else .36
		_base = _base.lerp(Vector2(w*(bearing+grip_offset)+track*side,h*(.874+.018*strain)),engage)
		var clearance := maxf(0.,anchor.y-_tip.y)
		# With a flexible whip the upper blank follows more of the pull.
		var follow := .74 - (.48 if _bolo else .65)*strain
		_tip += Vector2(follow*side,minf(.12*h,.28*clearance)*strain)*engage
	_bow = (_tip-_base).normalized().rotated(-PI*.5)*_bend*2.35
	_model.pose(_base,_tip,_bow,_t,strain,extent,bend_entry,range_m,engage)
	_tip = _model._center(1.)
	if _air_pull > 0.:
		# Project the fixed distance from hook to keel along the taut line.
		# Use the actual guide after flex, so both strands and the float
		# share one axis even on the more flexible whip.
		var to_rod := _tip_eye()-_hook_pos
		var axis := to_rod.normalized()
		var leader := minf(drop*perspective,to_rod.length()*.54)
		var suspended := _hook_pos + axis*(leader+Art.KEEL.y*_shown_scale)
		_bob = _bob.lerp(suspended,_air_pull)
		angle = lerp_angle(angle,Vector2.UP.angle_to(axis),_air_pull)
		_keel = _bob + Art.KEEL.rotated(angle)*_shown_scale
		_wet = 1.-_air_pull
		dip *= _wet
		_slack *= _wet
	_view.position = _bob - _view.size*.5
	_lens.visible = Loc.float_lens_enabled and zoom > 0.
	_copy.visible = _lens.visible and not scenery
	if _copy.visible:
		# The inset samples 202 square units around a shifted centre. Limit
		# the GPU copy to this footprint plus a bilinear filtering margin.
		var ratio := _shown_scale / LENS_SCALE
		var centre := _bob - Vector2(0,26).lerp(Vector2(-15,0), _resting) * ratio
		var radius := Vector2.ONE * (101. * ratio + 5.)
		# The back buffer uses render pixels even when the 2D game canvas
		# is stretched. A logical rectangle misses the float on small screens.
		_copy.rect = (get_viewport().get_final_transform() * Rect2(centre-radius,2.*radius)).grow(2.)
	if _lens.visible:
		var direction := (_tip_eye() - _bob + SAG * (_slack * PI)).normalized()
		_lens.material.set_shader_parameter("line_dir", direction)
		_lens.material.set_shader_parameter("keel", (_keel - _bob) * (LENS_SCALE / _shown_scale))
		_lens.scale = Vector2.ONE*(.76+.24*zoom)
		_lens.position = Vector2(w-230, h*.216) - _lens.size*_lens.scale*.5
		_lens.modulate.a = zoom
		_lens.material.set_shader_parameter("focus", _bob / extent)
		_lens.material.set_shader_parameter("screen_span", Vector2.ONE / extent * (_shown_scale/LENS_SCALE))
	for node in [_view, _lens]:
		if not node.visible:
			continue
		node.material.set_shader_parameter("angle", angle)
		node.material.set_shader_parameter("clock", _t)
		node.material.set_shader_parameter("impact_age", _age if phase == Phase.AFLOAT else 2.)
		node.material.set_shader_parameter("perspective", _shown_scale/LENS_SCALE if node == _view else 1.)
		node.material.set_shader_parameter("wet", _wet)
		node.material.set_shader_parameter("dip", dip)
		node.material.set_shader_parameter("resting",_resting)
		node.material.set_shader_parameter("night", Loc.night_factor)
	queue_redraw()


func _tip_eye() -> Vector2:
	return _model.guide(_model.EYES.size()-1) if _bolo else _tip


func _thread(a: Vector2, b: Vector2, slack: float, opacity := 1.) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var ratio := i / 12.
		pts.append(a.lerp(b,ratio) + SAG*slack*sin(PI*ratio))
	draw_polyline(pts,Color(.06,.09,.13,.23*opacity),3.1,true)
	draw_polyline(pts,Color(_line_color,_line_color.a*opacity),1.95,true)


func _draw() -> void:
	if Loc.tackle.is_feeder() or not is_visible_in_tree():
		return
	var light := Color.WHITE.lerp(Color("8393af"),Loc.night_factor)
	if _wet > 0.:
		_splash()
	# The last length of line under the surface is visible through water.
	var entry := _keel.lerp(_bob, _wet)
	_thread(_tip_eye(),entry,_slack)
	if _wet > 0.:
		_thread(entry,_keel,0.,.26)
	if fight and fight.state == Fight.State.BROKEN and (phase != Phase.HELD or not Loc.tackle.equipped.has("hook")):
		var age := _age if phase == Phase.RETRIEVING else RETURN
		var loose := sin(31.*age)*exp(-age*4.)
		var tail := Vector2.DOWN.rotated(_hook_angle+loose*1.6)*54.*_hook_zoom
		_thread(_keel,_keel+tail,5.+loose*13.,1.-_wet)
	elif _air_pull > 0.:
		var end := _catch.exposed_end(entry)
		if entry.distance_squared_to(end)>1.: _thread(entry,end,_slack*.14,_air_pull)
	elif _wet < 1.:
		_thread(_keel,_hook_pos,4.,1.-_wet)
		if not _catch.visible:
			draw_set_transform(_hook_pos,_hook_angle,Vector2.ONE*_hook_zoom)
			var tint := Color(light,1.-_wet)
			draw_texture_rect(_hook_texture,Rect2(Art.HOOK_RECT.position*_hook_scale,Art.HOOK_RECT.size*_hook_scale),false,tint)
			if _shown_bait == "corn":
				var h: float = Gear.ITEMS[Loc.tackle.equipped.hook].height_px
				var grain := Vector2.ONE * clampf(h*.90,15.,25.)
				var bend := Vector2(-.34,.73)*h
				draw_texture_rect(Art.CORN, Rect2(bend-grain*.5,grain),false,tint)
			draw_set_transform(Vector2.ZERO)
	_draw_rod()


func _splash() -> void:
	var t := _age if phase == Phase.AFLOAT else 0.
	if phase == Phase.AFLOAT and t < .52:
		var scale_at_water := _shown_scale / LENS_SCALE
		for i in 18:
			var u := minf(1.,t/(.29+.22*absf(sin(i*3.1))))
			var d := Vector2(cos(i*2.4)*u*111.,sin(i*2.4)*u*22.-u*(1.-u)*(120.+140.*absf(cos(i*4.))))
			draw_circle(_bob+d*scale_at_water,3.8*scale_at_water*(1.-u),Color(.96,.97,1.,1.-u),true,-1.,true)


# A curved, tapered blank. The grip, bindings and guides share this centreline
# so the line stays threaded through the guides during the forward flick.
var _base: Vector2
var _bow: Vector2

func _draw_rod() -> void:
	if not _bolo:
		return
	var previous := _model.roller()
	for i in _model.EYES.size():
		var ring := _model.guide(i)
		_thread(previous,ring,0.,.79)
		previous = ring
