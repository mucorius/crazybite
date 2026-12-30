extends Control

# Draw the studio mark at its native aspect. All the movement is in the
# foreground, independent of the logo and of the menu's music and tweens.
signal finished

const MARK := preload("res://assets/ui/firefly_team.png")
const LIFT := 0.48
const LAND := 1.48
const END := 2.45
const INK := Color("16282f")
const SUN := Color("ffc500")
var elapsed := 0.0
var reduced := false
var _width := 0.0
var _water := 0.0
var _done := false
var _composite := CanvasGroup.new()
var _art := Node2D.new()


func _ready() -> void:
	name = "StudioIntro"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	reduced = not Loc.visual_effects_enabled
	# Fade the finished frame once. Fading the draw calls separately makes
	# the logo's white backing and each overlapping wave linger on screen.
	add_child(_composite)
	_composite.add_child(_art)
	_art.draw.connect(_draw_splash)
	resized.connect(_art.queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		accept_event()
		finish()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish()


func finish() -> void:
	if _done: return
	_done = true
	set_process(false)
	hide()
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	var before := elapsed
	elapsed += minf(delta, .08)
	var end := .85 if reduced else END
	if not reduced:
		if before < LIFT and elapsed >= LIFT: Soundscape.studio_bubbles(false)
		if before < LAND and elapsed >= LAND: Soundscape.studio_bubbles(true)
	if elapsed >= end:
		finish()
		return
	_composite.self_modulate.a = 1. - smoothstep(end - (.12 if reduced else .34), end, elapsed)
	_art.queue_redraw()


func _draw_splash() -> void:
	_width = minf(size.x, size.y * .72)
	_water = size.y * .64
	var t := 1.0 if reduced else elapsed
	_art.draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	var w := _width * .765
	var center := Vector2(size.x * .50, _water - .441 * _width)
	var reveal := smoothstep(.015, .40, t)
	_art.draw_texture_rect(MARK, Rect2(center-Vector2(w*.5, w/6. + (reveal-1.)*22.), Vector2(w,w/3.)), false, Color(1,1,1,reveal))
	# A crest behind the fish and two nearer surfaces hide the entry and exit.
	_wave(t, -.012, Color("bdeee9"), .017, .8)
	var u := (t - LIFT) / (LAND - LIFT)
	var pos := Vector2(size.x*.5 + (u-.5)*_width*.56, _water - _width*.81*u*(1.-u))
	if u > -.18 and u < 1.18:
		var tangent := Vector2(.56, .81*(2.*u-1.))
		_fish(pos, tangent.angle(), t)
	_wave(t, .006, Color("45c5c6"), .013, 2.0)
	_spray(t - LIFT, -.28, -1.)
	_spray(t - LAND, .28, 1.)
	_wave(t, .055, Color("0997a5"), .023, 3.3)
	_wave(t, .135, Color("087280"), .028, 4.8)
	_wave(t, .26, Color("075062"), .026, 6.3)
	# Tiny bubbles rise from the wake, with each ring fading before it reaches air.
	for i in 23:
		var y := fposmod(float(i)*.143 + t*(.13 + .016*(i%4)), 1.)
		var x := fposmod(float(i)*.618, 1.) + .009*sin(5.*t+i)
		var p := Vector2(x*size.x, lerpf(size.y+25., _water, y))
		var r := _width*(.003 + .002*(i%5))
		var alpha := .44*smoothstep(.04,.27,y)*(1.-smoothstep(.72,1.,y))
		_art.draw_arc(p,r,0.,TAU,24,Color(.77,1.,1.,alpha), _width*.0017,true)
		_art.draw_circle(p-Vector2.ONE*r*.34,r*.19, Color(1,1,1,alpha+.04), true,-1,true)


func _wave(t: float, level: float, tint: Color, amplitude: float, phase: float) -> void:
	var points := PackedVector2Array()
	for i in 65:
		var x := size.x * i / 64.
		var v := (x-size.x*.5)/_width
		var h := sin(6.6*v + t*1.9 + phase) + .42*cos(11.*v - t*2.7 + phase)
		points.append(Vector2(x, _water + _width*(level + amplitude*h)))
	var rim := points.duplicate()
	points.append(Vector2(size.x, size.y))
	points.append(Vector2(0.,size.y))
	_art.draw_colored_polygon(points,tint)
	_art.draw_polyline(rim,tint.lightened(.27),_width*.003,true)


func _spray(age: float, x: float, side: float) -> void:
	if age < 0. or age > .69: return
	var origin := Vector2(size.x*.5+_width*x, _water)
	for i in 10:
		var travel := age/(.42+.026*(i%9))
		if travel >= 1.: continue
		var dir := (1. if i%2 else -1.) * side
		var delta := Vector2(dir*(.05+.016*i)*travel, -(.14+.049*(i%7))*travel*(1.-travel))
		var tint := Color("13aaba") if i%4 else SUN
		_art.draw_circle(origin+delta*_width, (.006+.003*(i%3))*_width*(1.-travel*.78),tint,true,-1,true)


# Tail beat and fin angles are independent of the ballistic flight.
func _fish(pos: Vector2, angle: float, t: float) -> void:
	var scale_factor := Vector2.ONE*_width/1080.
	var tail := sin(t*17.)*.35
	_art.draw_set_transform(pos+Vector2(-56.,0.).rotated(angle)*scale_factor, angle+tail, scale_factor)
	var fin := PackedVector2Array([Vector2(7,0),Vector2(-40,-31),Vector2(-31,0),Vector2(-40,31)])
	_art.draw_colored_polygon(fin,Color("f98924"))
	_art.draw_set_transform(pos,angle,scale_factor)
	_art.draw_colored_polygon(PackedVector2Array([Vector2(-35,-19),Vector2(-31,-49),Vector2(-11,-46),Vector2(17,-23)]),Color("fa8d20"))
	# Tapered amber flanks with an ivory belly and three perch markings.
	var back := PackedVector2Array()
	var belly := PackedVector2Array()
	var stripe := PackedVector2Array()
	for i in 41:
		var u := i / 40.
		var depth := sqrt(maxf(0.,1. - pow(2.*u-1.,2.))) * (15.+34.*u)
		var x := lerpf(-70.,67.,u)
		back.append(Vector2(x,-depth))
		belly.append(Vector2(x,depth*.92))
		stripe.append(Vector2(x,depth*.58))
	belly.reverse()
	_art.draw_colored_polygon(back+belly,SUN)
	_art.draw_colored_polygon(stripe+belly, Color("ffedac"))
	for i in 3:
		_art.draw_line(Vector2(-35+15*i,-15-4*i),Vector2(-30+15*i,-6-4*i),Color("e79417"),6.,true)
	_art.draw_colored_polygon(PackedVector2Array([Vector2(4,4),Vector2(-17,11),Vector2(-25,22+10.*tail),Vector2(0,16)]),Color("f48d24"))
	_art.draw_circle(Vector2(38,-6),11.,Color.WHITE,true,-1,true)
	_art.draw_circle(Vector2(41,-6),6.5,INK,true,-1,true)
	_art.draw_circle(Vector2(43,-8),1.8,Color.WHITE,true,-1,true)
	_art.draw_arc(Vector2(56,5),9.,.1,2.95,14,INK,2.8,true)
	_art.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
