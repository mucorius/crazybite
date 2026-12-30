extends Node2D

const Catalog := preload("res://scripts/fish_catalog.gd")
const Gear := preload("res://scripts/tackle.gd")
const Fight := preload("res://scripts/line_fight.gd")
const Marks := preload("res://scripts/water_marks.gd")
const Runs := preload("res://scripts/fish_runs.gd")
const HOOK_DURATION := 2.85
const NET_DURATION := 2.22
const FRAME := Vector2i(1080,960)
const ELEVATION := .61547971 # asin(1/sqrt(3))
# Lip position in units of body length. Local Y is measured
# from the mesh origin, including the transparent margin of each painting.
const LIP_Y := {
	"crucian":-.003,
	"bleak":-.003, "roach":-.006, "perch":-.009, "carp":-.005,
	"bullhead":.0, "catfish":-.009, "bream":.002, "barbel":-.009, "nase":.004,
	"trout":-.009, "grayling":-.008, "chub":-.004, "tench":-.009,
	"eel":0., "zander":-.005, "pike":-.010,
}
var _lip: Vector3
var _hook_height: float
var _hook := MeshInstance3D.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _canvas := Sprite2D.new()
var _fish := MeshInstance3D.new()
var _net := MeshInstance3D.new()
var _flank := ShaderMaterial.new()
var _weave := ShaderMaterial.new()
var _time := 0.
var _water: Vector2
var _surface: Vector2
var _big: bool
var _small_net: bool
var _length: float
var _bottom: float
var duration: float
var _wake: Vector2
var _revealing := false
var _leap := false
var _carp := false
var _run_span := 0.
var _lip_pixel: Vector2
var _entry: Vector2
var _exit: Vector2


func _ready() -> void:
	hide()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.size = Vector2i(2,2)
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = FRAME.y
	_camera.far = 4000.
	_camera.rotation.x = -ELEVATION
	_camera.position = _camera.basis.z*1800.
	_view.add_child(_camera)
	_flank.shader = preload("res://shaders/landing_fish.gdshader")
	_weave.shader = preload("res://shaders/landing_net.gdshader")
	_fish.material_override = _flank
	_net.material_override = _weave
	_hook.mesh = preload("res://assets/landing/hook.res")
	_hook.material_override = _weave.duplicate()
	for node in [_fish,_net,_hook]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 100.
		_view.add_child(node)
	_canvas.texture = _view.get_texture()
	add_child(_canvas)
	visibility_changed.connect(_toggle_render)


func _toggle_render() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	if not visible: _view.size = Vector2i(2,2)


func _skin(f: Fight) -> void:
	var item: Dictionary = Catalog.SPECIES[f.species]
	# The first opaque pixels on a catfish are whiskers, ahead of the jaw.
	_lip = Vector3(.044 if f.species=="catfish" else .025,LIP_Y[f.species],0.)
	_hook_height = Loc.tackle.hook_height()
	_fish.mesh = load("res://assets/landing/%s.res" % f.species)
	_flank.set_shader_parameter("tint",Loc.Economy.tint(f.species,f.secret))
	_flank.set_shader_parameter("skin",load("res://assets/journal/%s.png" % item.get("atlas","dnipro")))


# The weight of the shot carries the float through the splash for a
# fraction of a second. Only the light float rig comes out of the water.
func line_lift() -> float:
	if not visible or not _revealing or not _leap: return 0.
	return smoothstep(0.,.135,_time)*(1.-smoothstep(Runs.AIR_TIME-.09,Runs.AIR_TIME+.23,_time))


func jaw() -> Vector2:
	return _lip_pixel


# Clip the leader at the same moving waterline that hides the trout's
# head. The shot and float may still be in the air as the fish dives.
func exposed_end(from: Vector2) -> Vector2:
	var plane := lerpf(_entry.y,_exit.y,minf(_time/_run_span,1.))
	if _lip_pixel.y <= plane: return _lip_pixel
	if from.y >= plane: return from
	return from.lerp(_lip_pixel,(plane-from.y)/(_lip_pixel.y-from.y))


# Reuse the catch mesh in a small viewport behind the rod.
func show_run(f: Fight, point: Vector2, width: float) -> void:
	var t := f.runs.surface_time
	if t < 0.: return
	var leap := f.species == "trout"
	var carp := f.species == "carp"
	var span := Runs.AIR_TIME if leap else (Runs.CARP_TIME if carp else Runs.ROLL_TIME)
	if not Loc.visual_effects_enabled or t > span+.72:
		if visible: hide()
		return
	if not visible:
		_skin(f)
		_revealing = true
		_leap = leap
		_carp = carp
		_run_span = span
		show_behind_parent = true
		_net.hide()
		_hook.hide()
		_view.size = Vector2i(228,212)
		_camera.size = _view.size.y
		_length = clampf((115.+51.*sqrt(f.grams*.001))*10./(8.+f.distance),43.,164.)
		# The leader reaches out past the float. Keep the two splash points
		# fixed in the water while the angler takes up line.
		var dir := f.runs.surface_side
		var travel := _length*(.92 if leap else (.65 if carp else .39))
		var center := width*(.65 if dir > 0. else .328)
		var start := center-dir*travel*.5
		if carp:
			# Cut across open water clear of the centre of the blank.
			start += dir*width*.016
		else: start = move_toward(point.x,start,1.30*_length)
		_entry = Vector2(start,point.y-.32*_length)
		_exit = _entry+Vector2(dir*travel,.11*_length)
		_time = 0.
		show()
	var u := clampf(t/span,0.,1.)
	var side := f.runs.surface_side
	var height := _length*(.96*4.*u*(1.-u)-.17) if leap else -_length*(.21-.265*sin(PI*u))
	var pitch := side*lerpf(.95,-1.03,u) if leap else .05*sin(TAU*u)
	var bank := .35*sin(TAU*u) if leap else 1.25*sin(PI*u)
	if carp:
		# The body stays upright. Only the arch of the back and the dorsal
		# fin cross the water plane as the head dips and the tail follows.
		height = -_length*(.285-.207*sin(PI*u))
		pitch = side*lerpf(.22,-.27,u)
		bank = .36+.11*sin(TAU*u)
	var turn := _camera.basis*Basis(Vector3.BACK,pitch)*Basis(Vector3.UP,PI if side>0. else 0.)*Basis(Vector3.RIGHT,bank)
	_fish.basis = turn.scaled(Vector3.ONE*_length)
	_fish.position = -_fish.basis.x*.46
	_surface = point
	_canvas.position = _entry.lerp(_exit,u) - Vector2(0.,height)
	_canvas.modulate.a = smoothstep(0.,.10,u)*(1.-smoothstep(.88,1.,u))
	_lip_pixel = _project(_fish.position+_fish.basis*_lip)
	_flank.set_shader_parameter("phase",t*21.)
	_flank.set_shader_parameter("beat",1.24 if leap else (.92 if carp else .45))
	_flank.set_shader_parameter("waterline",-height)
	_flank.set_shader_parameter("resting",0. if leap else .73)
	_flank.set_shader_parameter("submerged",.03 if leap else (.18 if carp else .48))
	if leap and _time < span and t >= span: Soundscape.fish_splash(f.distance)
	_time = t
	modulate = Color.WHITE.lerp(Color("8498b7"),Loc.night_factor)
	queue_redraw()


func prepare(f: Fight, water_point: Vector2) -> void:
	_revealing = false
	show_behind_parent = false
	_hook.show()
	_flank.set_shader_parameter("waterline",-4000.)
	_water = water_point
	_big = f.needs_net()
	_surface = _water
	duration = NET_DURATION if _big else HOOK_DURATION
	_view.size = FRAME if _big else Vector2i(456,704)
	_camera.size = _view.size.y
	_skin(f)
	_net.visible = _big
	if _big:
		_net.mesh = load("res://assets/landing/%s.res" % f.net_id)
		_small_net = f.net_id == "landing_small"
		_length = minf(307.+53.*sqrt(f.grams*.001),390. if _small_net else 464.)
		_bottom = 177. if _small_net else 211.
	else:
		_length = 140.+174.*sqrt(f.grams*.001)
	show()


func animate(age: float, extent: Vector2, eye: Vector2, keel: Vector2) -> Vector2:
	_time = age
	var lit := Color.WHITE.lerp(Color("8198bb"),Loc.night_factor)
	modulate = Color(lit,1.-smoothstep(duration-.20,duration,age))
	_flank.set_shader_parameter("phase",age*16.+.8*sin(age*6.))
	if _big:
		_scoop(age,extent)
	else:
		_lift(age,eye)
	_attach_hook(eye,keel)
	queue_redraw()
	return _project(_hook.position)


func _attach_hook(eye: Vector2, keel: Vector2) -> void:
	# The line supports a hanging fish. In the net the fish drives the
	# hook instead. Solve the same lip-to-bend constraint in both poses.
	var scale_factor := _fish.basis.x.length()/_length
	var angle := -.20 if _big else (eye-keel).angle_to(Vector2.DOWN)
	var turn := _camera.basis*Basis(Vector3.BACK,angle)
	if not _big: turn *= Basis(Vector3.RIGHT,-.72)
	turn *= Basis(Vector3.UP,.42 if _big else 1.08)
	_hook.basis = turn.scaled(Vector3.ONE*_hook_height*scale_factor)
	# Contact points on the curved wire, at 157.5 and 30 degrees.
	var seat := Vector3(.481,-.746,0.) if _big else Vector3(.0335,-.775,0.)
	var offset := _hook.basis*seat - _fish.basis*_lip
	if _big:
		_hook.position = _fish.position - offset
	else:
		_hook.position = Vector3.ZERO
		_fish.position = offset


func _lift(t: float, hook: Vector2) -> void:
	var lift := smoothstep(.08,.51,t)
	var sway := .26*sin(t*7.)*exp(-t*.52)+.08*sin(t*14.)
	_canvas.position = hook
	_canvas.modulate.a = lift
	# Rotate around the fixed mouth, with the belly and pectoral fins free.
	var turn := Basis(Vector3.RIGHT,-ELEVATION)*Basis(Vector3.BACK,-PI*.5+sway)
	turn *= Basis(Vector3.RIGHT,.42+.45*sin(t*4.3))
	_fish.transform = Transform3D(turn.scaled(Vector3.ONE*_length*(.75+.25*lift)),Vector3.ZERO)
	_flank.set_shader_parameter("beat",1.14+.27*sin(t*9.))
	_flank.set_shader_parameter("submerged",1.-lift)
	_flank.set_shader_parameter("resting",0.)


func _scoop(t: float, extent: Vector2) -> void:
	var sweep := smoothstep(0.,.61,t)
	var catch := smoothstep(.49,1.04,t)
	# Pull along the water and slide over the bank towards the player.
	# Anchor the whole motion to the bite point, including on the Tisza.
	var pull := smoothstep(.76,2.13,t)
	var exit := smoothstep(1.72,2.40,t)
	var size := .70+.31*pull
	_surface = _water - Vector2(0.,extent.y*.030)
	var center := _water.lerp(_surface,smoothstep(.03,.61,t))
	center += extent*Vector2(-.152*pull-.115*exit,.099*pull+.182*exit)
	_wake = center
	# Keep the entire left side inside the viewport so the pole can
	# continue all the way offscreen, even on the first frame of the sweep.
	_canvas.position = Vector2(FRAME.x*.5,center.y+100.)
	_canvas.modulate.a = smoothstep(.01,.21,t)
	var origin := Vector3(center.x-_canvas.position.x,0.,0.)+_camera.basis.y*100.
	var yaw := .58+.12*(1.-sweep)+.045*sin(t*4.)
	var tilt := -.18*(1.-catch)+.038*pull
	var frame := Basis(Vector3.RIGHT,.277*smoothstep(.41,1.36,t))*Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,tilt)
	var movement := Vector3(-extent.x*.94*(1.-sweep),-70.*(1.-catch),48.*(1.-sweep))
	_net.transform = Transform3D(frame.scaled(Vector3.ONE*size),origin+movement)
	var dip := 1.-smoothstep(.64,1.48,t)
	_weave.set_shader_parameter("submerged",dip)
	_weave.set_shader_parameter("weight",catch)
	_weave.set_shader_parameter("sway",sin(t*8.)*catch*(16.-11.*pull))
	# Lower the body only after the hoop has swept underneath. Rest on
	# one flank, with the tail still pulsing against the loaded mesh.
	var roll := -.16-.80*catch+.13*sin(t*12.)*(1.-.58*pull)
	var heading := -.40+.09*catch+.09*sin(t*7.)*(1.-.75*pull)
	var turn := Basis(Vector3.UP,heading)*Basis(Vector3.BACK,-.08+.05*sin(t*10.))*Basis(Vector3.RIGHT,roll)
	var resting := Vector3(0.,-_bottom*.72,0.)
	var jaw := resting-turn*Vector3(.485*_length,0.,0.)
	jaw = Vector3.ZERO.lerp(jaw,smoothstep(.03,.63,t))
	jaw.y = lerpf(0.,resting.y+.038*_length,catch)+sin(t*14.)*(10.-7.*pull)
	var world := frame.scaled(Vector3.ONE*size)
	_fish.transform = Transform3D(world*turn.scaled(Vector3.ONE*_length),origin+world*jaw)
	_flank.set_shader_parameter("resting",catch)
	_flank.set_shader_parameter("submerged",1.-smoothstep(.19,.89,t))
	_flank.set_shader_parameter("beat",1.33-.87*catch+.18*sin(12.*t))


func _project(p: Vector3) -> Vector2:
	return _canvas.position+_camera.unproject_position(p)-Vector2(_view.size)*.5


func _draw() -> void:
	if _revealing:
		var after := _time-_run_span
		Marks.ripple(self,_entry,_time/1.1,_length*.83,.69)
		if _leap:
			if Loc.tackle.is_feeder() and _lip_pixel.y < _surface.y:
				draw_line(_surface,_lip_pixel,Color(.93,.94,.81,.65*_canvas.modulate.a),1.6,true)
			Marks.spray(self,_entry,_time/.44,_length*.61,.78)
			Marks.spray(self,_exit,after/.49,_length*.85,1.)
		elif _carp:
			var u := clampf(_time/_run_span,0.,1.)
			var ahead := _entry.lerp(_exit,u)
			var direction := signf(_exit.x-_entry.x)
			var crest := smoothstep(.08,.38,u)*(1.-smoothstep(.59,.89,u))
			# Curl the bow wave out from the shoulders and let two short
			# creases trail the back. A little dark water breaks the glare.
			for side in [-1.,1.]:
				var wake := PackedVector2Array()
				for i in 12:
					var v := i/11.
					var x := direction*(.28-.78*v)
					var y: float = side*(.12*sqrt(v)+.012*v*sin(8.*v+13.*_time))
					wake.append(ahead+Vector2(x,y)*_length)
				draw_polyline(wake,Color(.055,.105,.127,.37*crest),4.,true)
				for i in 3:
					var offset := Vector2(0.,-1.-i*.5)
					draw_line(wake[i*4]+offset,wake[i*4+3]+offset,Color(.92,.96,.93,(.67-.18*i)*crest),2.,true)
			Marks.ripple(self,_entry,(_time-.29)/1.19,_length*.74,.78)
		Marks.ripple(self,_exit,after/.72,_length,.82)
		return
	if _big and _time>.55 and _time<1.53:
		var foam := smoothstep(.55,.82,_time)*(1.-smoothstep(1.02,1.53,_time))
		draw_set_transform(_wake,0.,Vector2(1.,.32))
		for i in 3:
			var r := (192. if _small_net else 230.)+i*16.+42.*(_time-.55)
			draw_arc(Vector2.ZERO,r,-.89+.15*i,.60-.11*i,30,Color(.98,.89,.76,(.39-.10*i)*foam),3.5-i*.45,true)
			draw_arc(Vector2.ZERO,r,2.48+.21*i,3.95-.13*i,30,Color(.87,.95,1.,(.33-.08*i)*foam),3.5-i*.45,true)
		draw_set_transform(Vector2.ZERO)
	var t := _time-(.48 if _big else .08)
	if t < 0. or t > .77: return
	var life := t/.77
	var color := Color(1.,.96,.81,.76*(1.-life))
	for i in 2:
		var radius := (54.+i*62.+life*167.)*(1. if _big else .6)
		draw_set_transform(_surface,0.,Vector2(1.,.22))
		draw_arc(Vector2.ZERO,radius,0.,TAU,64,color,4.,true)
	draw_set_transform(Vector2.ZERO)
	for i in 26:
		var d := Vector2(sin(i*3.58)*270.*t,(-260.-140.*cos(i*13.4))*t+556.*t*t)
		if d.y < 0.: draw_circle(_surface+d,2.+i%5,color,true,-1.,true)
