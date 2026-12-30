extends Node2D

const Marks := preload("res://scripts/water_marks.gd")
const Bed := preload("res://scripts/fishing_depth.gd")
enum Sign { RISE, FRY, CHASE }
const DURATION := 2.45
var obstacles: Array[Control] = []
var _rng := RandomNumberGenerator.new()
var _wait := _rng.randf_range(7.,15.)
var _time := 0.
var _at: Vector2
var _drift: Vector2
var _size: float
var _direction: float
var _kind := Sign.RISE
var _light := 1.


func _init() -> void:
	hide()


func refresh(delta: float, water: String, extent: Vector2, bob: Vector2, quiet: bool) -> void:
	# No game RNG or per-frame drawing while the water is quiet.
	if not Loc.visual_effects_enabled or quiet or Loc.rain_intensity > .50:
		if visible: hide()
		_wait = maxf(_wait,3.)
		return
	if visible:
		_time += delta
		if _time >= DURATION: hide()
		else: queue_redraw()
		return
	_wait -= delta
	if _wait > 0.: return
	_wait = _rng.randf_range(21.,38.) * (1.+.62*Loc.night_factor)
	if not _place(water,extent,bob): return
	_time = 0.
	var roll := _rng.randf()
	_kind = Sign.RISE if roll < .63 or Loc.is_night() else (Sign.FRY if roll < .9 else Sign.CHASE)
	_light = (1.-.52*Loc.night_factor)*(1.-.6*Loc.rain_intensity)
	_drift = Vector2(-14.,-5.) if water=="tisza" else Vector2(4.,0.) if water=="dnipro" else Vector2.ZERO
	_direction = 1. if _at.x < extent.x*.5 else -1.
	show()
	queue_redraw()


func _place(water: String, extent: Vector2, bob: Vector2) -> bool:
	# Select one patch of open water, off the casting lane and clear of
	# mirrored controls. The Tisza uses its own diagonal cast projection.
	var right := _rng.randf() < .5
	for i in 10:
		var distance := _rng.randf_range(21.,47.) if water=="tisza" else _rng.randf_range(6.,22.)
		var p := Bed.project(water,distance)
		_size = lerpf(47.,84.,smoothstep(.555,.74,p.y))
		p.x = _rng.randf_range(.15,.295)
		if right: p.x = 1.-p.x
		right = not right
		_at = p*extent
		if absf(_at.x-bob.x)<.17*extent.x: continue
		var blocked := false
		for node in obstacles:
			if node.visible and node.get_rect().grow(_size*1.35).has_point(_at):
				blocked = true
				break
		if not blocked: return true
	return false


func _draw() -> void:
	var p := _at+_drift*_time
	if _kind == Sign.RISE:
		Marks.ripple(self,p,_time/2.1,_size,.76*_light)
		Marks.ripple(self,p,(_time-.29)/1.69,_size*.73,.57*_light)
		return
	if _kind == Sign.CHASE:
		# A brief bow wave under the shoal followed by a single boil.
		var u := clampf(_time/.62,0.,1.)
		var nose := p+Vector2(_direction*(u-1.)*_size,0.)
		var fade := sin(u*PI)*_light
		for side in [-1.,1.]:
			var end := nose+Vector2(-_direction*.52,.13*side)*_size
			draw_line(nose,end,Color(.085,.16,.19,.53*fade),4.,true)
			draw_line(nose,end-Vector2(0.,2.),Color(.87,.91,.89,.76*fade),2.,true)
		Marks.spray(self,p,(_time-.53)/.42,_size*.81,.82*_light)
		Marks.ripple(self,p,(_time-.53)/1.86,_size*1.21,.94*_light)
	for i in (3 if _kind==Sign.CHASE else 1):
		var t := _time-.14*i-(.22 if _kind==Sign.CHASE else .0)
		var start := _at+Vector2(_direction*(.28*i-.13),.125*sin(4.4*i))*_size
		_skip(start,t,i)


func _skip(start: Vector2, t: float, index: int) -> void:
	if t < 0.: return
	var span := .34+.04*index
	var travel := Vector2(_direction*(.97-.14*index),-.08)*_size
	var age := t-span
	Marks.ripple(self,start+_drift*t,t/1.26,_size*.61,.62*_light)
	Marks.ripple(self,start+travel+_drift*age,age/1.49,_size*.83,.76*_light)
	Marks.spray(self,start+travel,age/.32,_size*.44,.65*_light)
	if t >= span: return
	var u := t/span
	var height := _size*(.40-.044*index)
	var body := start+travel*u-Vector2(0.,height*4.*u*(1.-u))
	var angle := (travel+Vector2(0.,height*4.*(2.*u-1.))).angle()
	var scale_factor := _size*.23
	draw_set_transform(body,angle,Vector2.ONE*scale_factor)
	var tail := Vector2(-.37,.11*sin(t*49.))
	var shade := Color(.085,.15,.20,.89*_light)
	draw_colored_polygon(PackedVector2Array([tail,Vector2(0.,-.13),Vector2(.48,0.),Vector2(.14,.11)]),shade)
	draw_colored_polygon(PackedVector2Array([tail+Vector2(.09,0.),tail+Vector2(-.24,.15),tail+Vector2(-.24,-.15)]),shade)
	draw_line(tail,Vector2(.37,.02),Color(.93,.95,.89,_light),.10,true)
	draw_set_transform(Vector2.ZERO)
