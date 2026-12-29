extends Node2D

# Procedural, non-stretching centreline with local orthographic sections.
# The same frames locate the guides, line roller and bite indicator.
const Gear := preload("res://scripts/tackle.gd")
const FEEDER_SHADER := preload("res://shaders/feeder.gdshader")
const PATH := "res://assets/tackle/iso/feeder/"
const Bend := preload("res://scripts/rod_bend.gd")
const N := Bend.N
const TIP_COLORS := [Color("c4ff24"),Color("ff7814"),Color("ff3825")]
var _view := SubViewport.new()
var _canvas := Sprite2D.new()
var _blank := MeshInstance3D.new()
var _reel := MeshInstance3D.new()
var _rest := MeshInstance3D.new()
var _clip := MeshInstance3D.new()
var _live := MeshInstance3D.new()
var _basket := MeshInstance3D.new()
var _shaft := ShaderMaterial.new()
var _curve := Bend.new()
var _spine: PackedVector4Array:
	get: return _curve.spine
var _guides := []
var _span := 3660.
var _heavy := false
var _gauge := 1.
var _crank := -1.4
var _rotor := .36
var _roll := -.31
var _ratio := 4.7
var _reel_radius := 1.39
var _extent: Vector2
var _frame := Rect2()
var _full_frame := false
var _tip_index := 1
var _fork_at := Vector2.ZERO
var _ball_swing := 0.
var _spring_speed := 0.
var _last_signal := 0.
var _foot := Vector2.ZERO


func _ready() -> void:
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.size = Vector2i(2,2)
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4200.
	camera.far = 9000.
	camera.position = Vector3(1800.,0.,3000.)
	_view.add_child(camera)
	_shaft.shader = FEEDER_SHADER
	for node in [_blank,_reel,_rest,_clip,_basket]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 4100.
		_view.add_child(node)
		node.material_override = _shaft if node in [_blank,_reel] else _shaft.duplicate()
	_live.visible = false
	_live.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_live.extra_cull_margin = 4100.
	_view.add_child(_live)
	_rest.mesh = load(PATH+"fork.res")
	_clip.mesh = load(PATH+"bell.res")
	_rest.material_override.set_shader_parameter("kind",1)
	_clip.material_override.set_shader_parameter("kind",2)
	_basket.material_override.set_shader_parameter("kind",3)
	_canvas.centered = false
	_canvas.texture_filter = TEXTURE_FILTER_LINEAR
	_canvas.texture = _view.get_texture()
	add_child(_canvas)
	visibility_changed.connect(_toggle_render)
	_toggle_render()


func _toggle_render() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	if not visible:
		_view.size = Vector2i(2,2)
		_extent = Vector2.ZERO


func configure(gear: Gear) -> void:
	var eq := gear.equipped
	_blank.mesh = load(PATH + eq.rod + ".res")
	_reel.mesh = load(PATH + eq.reel + ".res")
	_basket.mesh = load(PATH + eq.terminal + ".res")
	_guides = _blank.mesh.get_meta("guides")
	_ratio = Gear.ITEMS[eq.reel].ratio
	_reel_radius = Gear.ITEMS[eq.reel].scale
	_span = Gear.ITEMS[eq.rod].length_m*1000.
	_heavy = gear.is_heavy()
	_curve.configure(_span*.001,REST_U,true,_heavy)
	_gauge = 1.078 if _heavy else 1.
	_tip_index = 0 if _heavy else gear.tip
	_shaft.set_shader_parameter("span",_span)
	_shaft.set_shader_parameter("gauge",_gauge)
	_shaft.set_shader_parameter("signal_paint",Vector3(TIP_COLORS[_tip_index].r,TIP_COLORS[_tip_index].g,TIP_COLORS[_tip_index].b))
	_last_signal = 0.
	_spring_speed = 0.
	_ball_swing = 0.


func wind(turns: float) -> void:
	_crank = fposmod(_crank+turns*TAU,TAU)
	_rotor = fposmod(_rotor+turns*TAU*_ratio,TAU)


# Only the casting arc sweeps the entire display. Keep one smaller MSAA
# target throughout a cast. The camera widens for the backswing, without
# reallocating any GPU buffers or moving the full-resolution line.
const VIEW_FRACTION := Vector2(.80,.84)
func _screen(extent: Vector2, wide: bool) -> void:
	if _extent == extent and wide == _full_frame: return
	var window := (extent*VIEW_FRACTION).ceil()
	if _extent!=extent:
		_extent = extent
		var factor := minf(1.,2160./extent.y)
		_view.size = Vector2i((window*factor).round())
	_full_frame = wide
	_frame = Rect2(Vector2.ZERO,extent) if wide else Rect2(((extent-window)*.5).floor(),window)
	_canvas.position = _frame.position
	_canvas.scale = _frame.size / Vector2(_view.size)
	for node in [_blank,_rest,_clip,_basket]:
		node.material_override.set_shader_parameter("frame",_frame.size)
		node.material_override.set_shader_parameter("frame_origin",_frame.position)


# The rigid seat and the rest share the straight butt section. The remaining
# tapered blank and thin quiver have different rates of change of curvature.
const REST_U := 10. / N  # Ahead of the reel seat, short of the first guide.
const SEAT := REST_U*(1.46-.46*REST_U)
var _night := -1.


func pose(extent: Vector2, butt: Vector2, aim: Vector2, bend: float, signal_angle: float,
		roll: float, flying := false, wide := false, entry := Vector2.ZERO,
		distance_m := 1., immersion := 0.) -> void:
	_screen(extent,wide)
	_roll = roll
	if _heavy:
		bend += signal_angle
		signal_angle = 0.
	elif bend*signal_angle<0.:
		# During recovery the two springs unwind through zero together.
		var scale_factor := (bend+signal_angle)/(absf(bend)+absf(signal_angle))
		bend = absf(bend)*scale_factor
		signal_angle = absf(signal_angle)*scale_factor
	if not flying:
		bend = maxf(0.,bend)
		signal_angle = maxf(0.,signal_angle)
	_curve.solve(extent,butt,aim,entry,distance_m,bend,signal_angle,immersion)
	if _heavy: _seat_socket()
	_shaft.set_shader_parameter("spine",_spine)
	_shaft.set_shader_parameter("roll",_roll)
	_shaft.set_shader_parameter("crank",_crank)
	_shaft.set_shader_parameter("rotor",_rotor)
	if not is_equal_approx(_night,Loc.night_factor):
		_night = Loc.night_factor
		for node in [_blank,_rest,_clip,_basket]:
			node.material_override.set_shader_parameter("night",_night)


func _seat_socket() -> void:
	# A metal socket cannot flex like the blank. Use its chord for
	# all three frames, including the braid anchor and the socket seam.
	var a := Vector2(_spine[N-2].x,_spine[N-2].y)
	var b := Vector2(_spine[N].x,_spine[N].y)
	var tangent := a.direction_to(b)
	# At steep angles foreshortening can put the eye inside the
	# socket. Keep enough projected length for the rigid fitting.
	var length_px := maxf(a.distance_to(b),26.*_gauge)
	for i in 3:
		var p := a+tangent*(length_px*i*.5)
		_spine[N-2+i] = Vector4(p.x,p.y,tangent.x,tangent.y)


func project(x: float, y := 0., z := 0.) -> Vector2:
	var u := x/_span
	var field := _curve.field(u)
	var dir := Vector2(field.z,field.w).normalized()
	var yz := Vector2(y,z).rotated(_roll+PI*.25)
	var offset := Vector2(dir.y,-dir.x)*yz.x + dir*yz.y*.55
	return Vector2(field.x,field.y)+offset*lerpf(.92,.66,u)*_gauge


func tip() -> Vector2:
	return project(_span,_guides[-1][1])


func line_path() -> PackedVector2Array:
	var radial := Vector2(-32.*_reel_radius,0.).rotated(_rotor)
	var path := PackedVector2Array([project(488.,(103.+radial.x)*1.12,radial.y*1.12)])
	for eye in _guides: path.append(project(eye[0],eye[1]))
	return path


func position_rest(planted: float, butt: Vector2, aim: Vector2, ground_y: float) -> void:
	_rest.visible = planted>0.
	if not _rest.visible: return
	# Integral of the same perspective scale used for the straight handle.
	# Its seat stays planted even when the rod leaves it on the strike.
	_fork_at = butt.lerp(aim,SEAT)
	# Drive the spike into the soil rather than scaling the whole fork.
	# Its cushioned head keeps the same width on both short and tall banks.
	var exposed := ground_y-_fork_at.y
	_foot = Vector2(_fork_at.x+.105*exposed,ground_y)
	var fork_turn := Vector2.DOWN.angle_to(_foot-_fork_at)
	var zoom := clampf(.43*_extent.y/1920.,.42,.65)
	var stem := _fork_at.direction_to(_foot)
	var insertion := 562.*zoom-_foot.distance_to(_fork_at)
	var p := _fork_at-stem*(1.-planted)*maxf(0.,insertion)
	p += Vector2(32.,-82.)*(1.-smoothstep(.0,.32,planted))
	_rest.material_override.set_shader_parameter("anchor",p)
	_rest.material_override.set_shader_parameter("ground",ground_y)
	_rest.material_override.set_shader_parameter("turn",fork_turn)
	_rest.material_override.set_shader_parameter("zoom",zoom*minf(1.,planted*4.))
	_rest.material_override.set_shader_parameter("twist",.24)


func indicator(mount: float, deflection: float, dt: float) -> void:
	_clip.visible = mount>.01
	if not _clip.visible:
		_last_signal = deflection
		return
	# On Wels, clip between the two double-foot guides below the tip.
	var u: float = (_guides[-3][0]+_guides[-2][0])*.5/_span if _heavy else .89
	var frame := _curve.field(u)
	var p := project(_span*u)
	var turn := Vector2(frame.z,frame.w).angle()+PI
	var material_3d := _clip.material_override as ShaderMaterial
	material_3d.set_shader_parameter("anchor",p+Vector2(45.,-134.)*(1.-mount))
	material_3d.set_shader_parameter("turn",turn+.32*(1.-mount))
	material_3d.set_shader_parameter("zoom",.87*mount)
	material_3d.set_shader_parameter("twist",.38)
	_spring_speed += clampf((deflection-_last_signal)*15.,-10.,10.)
	_last_signal = deflection
	var seconds := minf(dt,.13)
	while seconds>0.:
		var step := minf(seconds,.008)
		_spring_speed -= (605.*_ball_swing+8.8*_spring_speed)*step
		_ball_swing += step*_spring_speed
		seconds -= step
	material_3d.set_shader_parameter("tilt",clampf(_ball_swing,-.52,.52))


func payload(anchor: Vector2, turn: float, spin: float, zoom: float, amount: float, mix: String) -> void:
	_basket.visible = zoom>.004
	if not _basket.visible: return
	var mat := _basket.material_override as ShaderMaterial
	mat.set_shader_parameter("anchor",anchor)
	mat.set_shader_parameter("turn",turn)
	mat.set_shader_parameter("twist",spin)
	mat.set_shader_parameter("zoom",zoom)
	mat.set_shader_parameter("fill_amount",amount)
	var color: Color = Gear.ITEMS.get(mix,{}).get("color",Color("ba8655"))
	mat.set_shader_parameter("mix_color",Vector3(color.r*.84,color.g*.72,color.b*.59))


func live_bait(mouth: Vector2, angle: float, zoom: float, t: float) -> void:
	_live.visible = zoom>.08
	if not _live.visible: return
	if not _live.mesh:
		_live.mesh = load("res://assets/landing/bleak.res")
		var flank := ShaderMaterial.new()
		flank.shader = preload("res://shaders/landing_fish.gdshader")
		flank.set_shader_parameter("on_hook",true)
		flank.set_shader_parameter("skin",load("res://assets/journal/roach_bleak.png"))
		_live.material_override = flank
	var mat := _live.material_override as ShaderMaterial
	mat.set_shader_parameter("frame_px",_frame.size)
	mat.set_shader_parameter("hook_px",mouth-_frame.position)
	mat.set_shader_parameter("bait_length",132.*zoom)
	mat.set_shader_parameter("hang_angle",angle+.95+.11*sin(t*4.3)+.052*sin(t*8.2))
	mat.set_shader_parameter("phase",t*13.+.93*sin(t*4.1))
	mat.set_shader_parameter("beat",.43+.64*pow(absf(sin(t*1.6)),4.))
	mat.set_shader_parameter("tint",Color.WHITE.lerp(Color("8da5ce"),Loc.night_factor))
