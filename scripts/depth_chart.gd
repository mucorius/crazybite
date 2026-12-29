extends Control

# Both views use the game's cast axis, including the Tisza's diagonal projection.
# Distances are in metres, depth samples in decimetres.
const Bed := preload("res://scripts/fishing_depth.gd")
const SPAN := 30.
const SLOP := 12.
const FRICTION := 5.5
const GOLD := Color("ffd481")
const INK := Color("e0f1ee")
const GRID := Color("e2f8f638")

signal selected(metres: int, dm: int)
var water: String
var distance := 7
var extent := 0
var _samples := PackedInt32Array()
var _scale := 0
var _font := UITheme.create_bold_font()
var _left := 0.
var _anchor := 0.
var _pressed := false
var _dragging := false
var _overview := false
var _origin := Vector2.ZERO
var _last_x := 0.
var _last_time := 0
var _velocity := 0.


func _ready() -> void:
	set_process(false)
	visibility_changed.connect(_stop)


func configure(place: String) -> void:
	water = place
	extent = Bed.max_cast(water)
	_samples.clear()
	var deepest := 0
	for m in extent + 1:
		var dm := Bed.bottom(water,m)
		_samples.append(dm)
		deepest = maxi(deepest,dm)
	_scale = ceili(deepest / 5.) * 5
	_left = clampf(distance - SPAN * .5, 0., _limit())
	seek(distance)


func _limit() -> float:
	return maxf(0., extent - SPAN)


func seek(metres: int) -> void:
	_stop()
	distance = clampi(metres,0,extent)
	# The +/- buttons also scroll when stepping beyond the visible window.
	_left = clampf(_left, maxf(0.,distance-SPAN), minf(distance,_limit()))
	selected.emit(distance, _samples[distance])
	queue_redraw()


func _plot() -> Rect2:
	return Rect2(86,58,size.x-128,size.y-215)


func _strip() -> Rect2:
	return Rect2(86,size.y-83,size.x-128,63)


func _stop() -> void:
	set_process(false)
	_pressed = false
	_velocity = 0.


func _pan(start: float) -> void:
	_left = clampf(start, 0., _limit())
	if start != _left: _velocity = 0.
	# Keep the marker near its screen position as the profile passes under it.
	var m := clampi(roundi(_left + _anchor),ceili(_left),floori(_left+SPAN))
	if m != distance:
		distance = m
		selected.emit(distance,_samples[m])
	queue_redraw()


func _press(pos: Vector2) -> void:
	var braking := is_processing()
	_stop()
	_pressed = true
	_overview = pos.y >= _strip().position.y - 14.
	_dragging = braking
	_origin = pos
	_last_x = pos.x
	_last_time = Time.get_ticks_usec()
	_anchor = distance - _left


func _overview_seek(x: float) -> void:
	var m := clampi(roundi((x-_strip().position.x)*extent/_strip().size.x),0,extent)
	_left = clampf(m - SPAN*.5,0.,_limit())
	seek(m)


func _drag(pos: Vector2) -> void:
	if not _dragging:
		if absf(pos.x - _origin.x) < SLOP: return
		_dragging = true
		if _overview:
			var start := (_origin.x - _strip().position.x) * extent / _strip().size.x
			if start < _left or start > _left + SPAN:
				_left = clampf(start - SPAN*.5,0.,_limit())
	var dx := pos.x - _last_x
	_last_x = pos.x
	if _overview:
		_pan(_left + dx * extent / _strip().size.x)
		return
	var now := Time.get_ticks_usec()
	var dt := clampf((now-_last_time)*.000001,.008,.12)
	_last_time = now
	var shift := -dx * SPAN / _plot().size.x
	var speed := clampf(shift / dt,-SPAN*5.,SPAN*5.)
	_velocity = lerpf(_velocity,speed,1.-exp(-dt*32.))
	_pan(_left + shift)


func _gui_input(event: InputEvent) -> void:
	# The primary finger is emulated as a left click by Godot, as in menu_scroll.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled:
			_stop()
		elif event.pressed:
			_press(event.position)
		elif _pressed:
			_pressed = false
			if not _dragging and _overview:
				_overview_seek(event.position.x)
			elif not _dragging and event.position.distance_to(_origin) < SLOP:
				var fraction := clampf((event.position.x-_plot().position.x)/_plot().size.x,0.,1.)
				seek(roundi(_left + fraction * SPAN))
			elif not _overview and absf(_velocity) > 2. and Time.get_ticks_usec()-_last_time < 90000:
				set_process(true)
		accept_event()
	elif _pressed and event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag(event.position)
		else:
			_stop()
		accept_event()


func _process(delta: float) -> void:
	var decay := exp(-FRICTION * delta)
	_pan(_left + _velocity*(1.-decay)/FRICTION)
	_velocity *= decay
	if absf(_velocity) < .5: _stop()


func _point(m: float, area: Rect2) -> Vector2:
	# Interpolate only the clipped ends of the line while scrolling.
	var depth := lerpf(_samples[floori(m)],_samples[ceili(m)],m-floorf(m))
	return area.position + area.size * Vector2((m-_left)/SPAN,depth/_scale)


func _draw() -> void:
	if _samples.is_empty() or _plot().size.x <= 0. or _plot().size.y <= 0.: return
	var area := _plot()
	var corner := area.position
	var end := area.end
	draw_rect(Rect2(Vector2.ZERO,size),Color("142f3a"))
	var bed := PackedVector2Array([_point(_left,area)])
	for m in range(floori(_left)+1,ceili(_left+SPAN)):
		bed.append(_point(m,area))
	bed.append(_point(_left+SPAN,area))
	var shape := bed.duplicate()
	shape.append(Vector2(end.x,end.y+3))
	shape.append(Vector2(corner.x,end.y+3))
	for i in 64:
		var band := Rect2(corner+Vector2(0,area.size.y*i/64.),Vector2(area.size.x,area.size.y/64.+1))
		draw_rect(band,Color("328e94").lerp(Color("153e59"),i/63.))
	draw_colored_polygon(shape, Color("594b39"))
	for i in 6:
		var y := corner.y + area.size.y*i/5.
		draw_line(Vector2(corner.x,y),Vector2(end.x,y),GRID,2.)
		var label := ("%.1f" % (_scale*i/50.)).replace(".","," if Loc.language=="uk" else ".")
		draw_string(_font,Vector2(0,y+9),label,HORIZONTAL_ALIGNMENT_RIGHT,72,25,INK)
	for m in range(ceili(_left),floori(_left+SPAN)+1):
		var x := _point(m,area).x
		draw_line(Vector2(x,end.y),Vector2(x,end.y+9.),GRID,2.)
		if m%5 != 0 and m != extent: continue
		draw_line(Vector2(x,corner.y),Vector2(x,end.y),GRID,2.)
		draw_string(_font,Vector2(x-40,end.y+44),str(m),HORIZONTAL_ALIGNMENT_CENTER,80,27,INK)
	draw_line(corner, Vector2(end.x,corner.y),Color("95e4bf"),4.)
	draw_polyline(bed,Color("d9b579"),5.,true)
	var p := _point(distance,area)
	draw_line(Vector2(p.x,corner.y-10),p,GOLD,5.,true)
	draw_circle(p,14.,Color("183439"),true,-1.,true)
	draw_circle(p,10.,GOLD,true,-1.,true)
	var x := clampf(p.x,60.,size.x-60.)
	draw_string(_font, Vector2(x-60,36),str(distance)+(" м" if Loc.language=="uk" else " m"),HORIZONTAL_ALIGNMENT_CENTER,120,31,GOLD)
	_draw_overview()


func _draw_overview() -> void:
	var strip := _strip()
	var step := strip.size.x / extent
	var window := Rect2(strip.position+Vector2(_left*step,0.),Vector2(SPAN*step,strip.size.y))
	draw_rect(strip,Color("0c222c"))
	var trace := PackedVector2Array()
	for m in extent+1:
		trace.append(strip.position + Vector2(m*step,7.+(strip.size.y-14.)*_samples[m]/_scale))
	draw_polyline(trace,Color("88baba"),3.,true)
	draw_rect(window,Color("ffd48132"))
	draw_rect(window,GOLD,false,3.)
	draw_circle(trace[distance],6.,GOLD,true,-1.,true)
	for x in [window.position.x,window.end.x]:
		draw_line(Vector2(x,window.position.y+17.), Vector2(x,window.end.y-17.),GOLD,8.,true)
