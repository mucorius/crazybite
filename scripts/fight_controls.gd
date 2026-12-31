extends Control

signal request_net

const Art := preload("res://scripts/tackle_art.gd")
const Fight := preload("res://scripts/line_fight.gd")
const FACE := preload("res://shaders/reel_button.gdshader")
const DRAG_FACE := preload("res://shaders/drag_knob.gdshader")
const CAP_RADIUS := 122.
const CAP_TOUCH := 142.
const DEAD_ZONE := 37.
const OPEN_ANGLE := -PI*1.25
const STEP_ANGLE := PI/6. # Ten detents over a 270 degree sweep.
const GOLD := Color("ffdb98")
const INK := Color("182632")
const BRASS := Color("c29b6b")
const MOUSE := -1
const NONE := -2
const TRAVEL := 358.
const RADIUS := 137.
var fight: Fight
var _pull_id := NONE
var _drag_id := NONE
var _home := Vector2.ZERO
var _offset := 0.
var _grab_y := 0.
var _brake_center: Vector2
var _drag_cap := ColorRect.new()
var _cap_label := Control.new()
var _previous := Vector2.ZERO
var _contact := Vector2.ZERO
var _mark := 0
var _setting := 7.
var _shown := 7.
var _caption_value := 0
var _pressed := 0.
var _inward := 1.
var _font := UITheme.create_bold_font()
var _pull := ColorRect.new()
var _dial := Control.new()
var _dial_band: ArrayMesh
var _feedback := Control.new()
var _net_center: Vector2
var _net_icon: Texture2D
var _pulse := 0.


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_dial.mouse_filter = MOUSE_FILTER_IGNORE
	_dial.show_behind_parent = true
	add_child(_dial)
	_dial.draw.connect(_draw_dial)
	_pull.mouse_filter = MOUSE_FILTER_IGNORE
	_pull.material = ShaderMaterial.new()
	_pull.material.shader = FACE
	add_child(_pull)
	_pull.size = Vector2.ONE*RADIUS*2.
	_feedback.mouse_filter = MOUSE_FILTER_IGNORE
	_pull.add_child(_feedback)
	_feedback.draw.connect(_captions)
	_drag_cap.mouse_filter = MOUSE_FILTER_IGNORE
	_drag_cap.material = ShaderMaterial.new()
	_drag_cap.material.shader = DRAG_FACE
	_drag_cap.size = Vector2.ONE*CAP_RADIUS*2.
	add_child(_drag_cap)
	_cap_label.mouse_filter = MOUSE_FILTER_IGNORE
	_drag_cap.add_child(_cap_label)
	_cap_label.draw.connect(_cap_text)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_dial.position = Vector2(size.x*.5,maxf(632.,size.y*.29))
	var y := size.y - maxf(194.,size.y*.098)
	# Mirror the three controls, keeping text upright and hit areas aligned.
	_inward = -1. if Loc.left_handed else 1.
	_net_center = Vector2(size.x - 141. if Loc.left_handed else 141., y)
	_brake_center = Vector2(size.x - 143. if Loc.left_handed else 143., size.y * .677)
	_drag_cap.position = _brake_center - _drag_cap.size*.5
	# Leave room for the rotating reel handle beside the vertical track.
	var inset := minf(202., size.x * .18)
	_home = Vector2(inset if Loc.left_handed else size.x - inset, y)
	_position_button()


func _position_button() -> void:
	_pull.position = _home + Vector2.UP * _offset - _pull.size*.5


func start(model: Fight) -> void:
	if fight != model:
		release()
		_setting = model.drag
		_shown = _setting
		_pressed = 0.
	fight = model
	_drag_cap.visible = fight.reel
	_cap_label.queue_redraw()
	if fight.needs_net():
		var net := Loc.tackle.landing_net(fight.grams)
		_net_icon = Art.accessory(net if net else fight.required_net())
	show()
	_feedback.queue_redraw()
	_layout()
	_process(0.)


func _process(_delta: float) -> void:
	if not visible or fight == null: return
	_pulse += _delta*5.
	if _pull_id == NONE and _offset > 0.:
		# Stop winding immediately on release. Only the button springs back.
		_offset = move_toward(_offset,0.,TRAVEL*_delta/.15)
		_position_button()
	if fight.reel:
		if _drag_id == NONE: _setting = fight.drag
		if _caption_value!=fight.drag: _cap_label.queue_redraw()
		_shown = lerpf(_shown,_setting,1.-exp(-30.*_delta))
		_pressed = move_toward(_pressed,1. if _drag_id!=NONE else 0.,_delta*12.)
		_drag_cap.material.set_shader_parameter("angle", OPEN_ANGLE + STEP_ANGLE*(_shown-1.))
		_drag_cap.material.set_shader_parameter("pressed", _pressed)
	_pull.material.set_shader_parameter("pressure",fight.pull)
	queue_redraw()


func release() -> void:
	_pull_id = NONE
	_drag_id = NONE
	_mark = 0
	_previous = Vector2.ZERO
	_offset = 0.
	_position_button()
	if fight != null: fight.pull = 0.


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		release()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not fight: return
	# Track individual fingers, so drag can be changed without releasing the handle.
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	var id := MOUSE
	var down := false
	var up := false
	if event is InputEventScreenTouch:
		id = event.index
		down = event.pressed and not event.canceled
		up = not down
	elif event is InputEventScreenDrag:
		id = event.index
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		down = event.pressed
		up = not down
	elif not event is InputEventMouseMotion:
		return
	var pt: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	if down:
		if fight.in_reach() and pt.distance_to(_net_center) <= 112.:
			get_viewport().set_input_as_handled()
			release()
			if not fight.scoop(Loc.tackle): request_net.emit()
			return
		if _pull_id == NONE and pt.distance_to(_pull.get_rect().get_center()) <= RADIUS:
			_pull_id = id
			_grab_y = pt.y - _pull.get_rect().get_center().y
		elif _drag_id == NONE and fight.reel and pt.distance_to(_brake_center) <= CAP_TOUCH:
			_drag_id = id
			_setting = fight.drag
			_contact = pt-_brake_center
			_previous = _contact
			_mark = 0
			for side in [-1,1]:
				if _contact.distance_to(_fine_mark(side)) < 36.: _mark = side
	if id == _pull_id:
		if up:
			_pull_id = NONE
			fight.pull = 0.
		else:
			_offset = clampf(_home.y - (pt.y - _grab_y),0.,TRAVEL)
			_position_button()
			fight.pull = lerpf(.04,1.,_offset/TRAVEL)
	elif id == _drag_id:
		if up:
			var canceled: bool = event is InputEventScreenTouch and event.canceled
			if not canceled and _mark!=0 and _contact.distance_to(pt-_brake_center)<14.:
				fight.drag = clampi(fight.drag+_mark,1,10)
			_drag_id = NONE
			_setting = fight.drag
			_mark = 0
			_cap_label.queue_redraw()
		elif not down:
			_rotate_cap(pt-_brake_center)
	else: return
	get_viewport().set_input_as_handled()


func _text(node: Control, at: Vector2, value: String, px: int, color: Color, outline := true) -> void:
	var start := at + Vector2(-_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,px*.33)
	if outline:
		node.draw_string_outline(_font,start,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,8,Color("141718af"))
	node.draw_string(_font,start,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


const START := -PI*.5-.91
const END := START+1.82


# Keep the static arc in its own canvas item. Only the needle moves.
func _draw_dial() -> void:
	for layer in [[105.,Color("160e0a55")],[94.,BRASS],[86.,INK]]:
		_dial.draw_arc(Vector2.ZERO,425.,START,END,94,layer[1],layer[0],true)
	var stops := Gradient.new()
	stops.colors = PackedColorArray([Color("357564"),Color("7cb97a"),Color("e9b64e"),Color("f6983b"),Color("cb4936"),Color("8b3034")])
	stops.offsets = PackedFloat32Array([0.,.35,.49,.65,.76,1.])
	# One triangle strip replaces 134 separate polygons per frame. Shared
	# vertices interpolate the colour bands without cracks at high DPI.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	const STEPS := 96
	for i in STEPS+1:
		var u := float(i)/STEPS
		var dir := Vector2.from_angle(lerpf(START,END,u))
		var col := stops.sample(u)
		points.append(dir*394.)
		points.append(dir*456.)
		colors.append(col.darkened(.24))
		colors.append(col.lightened(.11))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	_dial_band = ArrayMesh.new()
	_dial_band.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	_dial.draw_mesh(_dial_band, null)
	for i in 13:
		var dir := Vector2.from_angle(lerpf(START,END,i/12.))
		_dial.draw_line(dir*(380. if i%2==0 else 393.),dir*(469. if i%2==0 else 405.),Color("ffe5b69a"),4. if i%2==0 else 2.,true)


func _draw() -> void:
	if not fight: return
	var c := _dial.position
	var arrow := Vector2.from_angle(lerpf(START,END,clampf(fight.tension/1.2,0.,1.)))
	var pivot := c+arrow*370.
	var tip := c+arrow*480.
	var side := arrow.orthogonal()
	draw_line(pivot,tip,Color("301f1f88"),19.,true)
	draw_colored_polygon(PackedVector2Array([pivot-side*12.,pivot+side*12.,tip]),Color("ffb446"))
	draw_line(pivot-side*6.,tip,Color("fff3b7"),5.,true)
	draw_circle(pivot,13.,BRASS,true,-1.,true)
	draw_circle(pivot,8.,GOLD,true,-1.,true)
	var danger := fight.tension >= Fight.DANGER
	var title := Loc.localized("НАТЯГ", "TENSION")
	if fight.paying_out: title = Loc.localized("РИВОК", "RUN")
	var warning := fight.slack >= Fight.SLACK_WARNING
	if warning and not danger:
		title = Loc.localized("СЛАБКИЙ НАТЯГ", "SLACK LINE")
		if fight.loose_drag:
			title = Loc.localized("ЗАТЯГНІТЬ ФРИКЦІОН", "TIGHTEN DRAG")
	if danger: title = Loc.localized("ПОСЛАБТЕ!", "EASE OFF!")
	_text(self,c-Vector2(0,245),title,35 if warning else 38,Color("ffad79") if danger or warning else GOLD)
	if Loc.debug_enabled:
		_text(self,c-Vector2(0,183),("%.1f" % fight.distance).replace(".", Loc.localized(",", ".")) + Loc.localized(" м", " m"),36,Color.WHITE)
	if fight.needs_net(): _draw_net()
	_draw_rail()


func _draw_rail() -> void:
	# Both ends stay in HUD coordinates. The button itself is the thumb.
	var top := _home + Vector2.UP * TRAVEL
	var button := _pull.get_rect().get_center()
	_capsule(top,_home,95.,Color("201710"))
	_capsule(top,_home,90.,BRASS)
	_capsule(top,_home,84.,INK)
	_capsule(button,_home,73.,Color("bb5e22"))
	_capsule(button-Vector2(7,0),_home-Vector2(7,0),66.,Color("ffb849"))
	for i in 3:
		var p := top + Vector2(0,18+32*i)
		var alpha := (.96-i*.22)*smoothstep(134.,197.,button.y-p.y)
		draw_polyline(PackedVector2Array([p+Vector2(-23,17),p,p+Vector2(23,17)]),Color(GOLD,alpha),8.,true)


# Relative motion lets a thumb grab any part of the grip. Crossing the
# origin must not jump the setting by half a revolution. angle_to chooses
# the short arc across the -PI/PI seam, also on the mirrored HUD.
func _rotate_cap(v: Vector2) -> void:
	if v.distance_to(_contact)>=14.: _mark = 0
	var last := _previous
	_previous = v
	if v.length()<DEAD_ZONE or last.length()<DEAD_ZONE: return
	var step := last.angle_to(v)
	if absf(step)>PI*.60: return
	_setting = clampf(_setting+step/STEP_ANGLE,1.,10.)
	var value := roundi(_setting)
	if value!=fight.drag:
		fight.drag = value
		_cap_label.queue_redraw()


func _fine_mark(side: int) -> Vector2:
	return Vector2(side*44.,90.)


func _cap_text() -> void:
	if not fight: return
	var center := _drag_cap.size*.5
	_caption_value = fight.drag
	_text(_cap_label,center,str(fight.drag),42,Color("fff1d2"),false)
	_text(_cap_label,center+_fine_mark(-1),"−",32,Color("97edb8"),false)
	_text(_cap_label,center+_fine_mark(1),"+",32,Color("ffa374"),false)
	_text(_cap_label,center+Vector2(0.,143.),Loc.localized("Фрикціон", "Drag"),32,GOLD)


func _captions() -> void:
	if not fight: return
	var p := _pull.size*.5
	_text(_feedback,p,(Loc.localized("МОТАТИ", "REEL")) if fight.reel else (Loc.localized("ТЯГТИ", "PULL")),43,Color("512707"),false)


func _capsule(a: Vector2, b: Vector2, radius: float, color: Color) -> void:
	if a != b:
		draw_line(a,b,color,radius*2.,true)
		draw_circle(a,radius,color,true,-1.,true)
	draw_circle(b,radius,color,true,-1.,true)

func _draw_net() -> void:
	var ready_now := fight.in_reach()
	var c := _net_center
	if ready_now:
		for i in 6:
			draw_circle(c,111.+i*4.+5.*sin(_pulse),Color("ffbd4823"),true,-1.,true)
	draw_circle(c,111.,GOLD if ready_now else BRASS,true,-1.,true)
	draw_circle(c,104.,Color("794018") if ready_now else INK,true,-1.,true)
	draw_texture_rect(_net_icon,Rect2(c-Vector2(70,87),Vector2(140,140)),false,Color.WHITE if ready_now else Color("ffffff88"))
	_text(self,c+Vector2(0,68),Loc.localized("ПІДСАК", "NET"),32,GOLD if ready_now else BRASS)
	if ready_now:
		_text(self,c+Vector2(94.*_inward,-161),Loc.localized("Беріть підсак!", "Use the net!"),35,GOLD)
