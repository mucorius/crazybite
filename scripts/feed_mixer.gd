extends Control

signal progress_changed(fraction: float)
signal needs_water
signal finished
const Art := preload("res://scripts/tackle_art.gd")
const POUR := 1.4
const DRY := TAU * 3.
const WET := TAU * 5.
var _mat := ShaderMaterial.new()
var _bag: Texture2D
var _age := 0.
var _wet_age := -1.
var _previous := Vector2.ZERO
var _turns := 0.
var _spin := 0.
var _target_spin := 0.
var _wet_origin := 0.
var _tint: Color


func setup(id: String) -> void:
	custom_minimum_size = Vector2(680,680)
	_bag = Art.feed(id)
	_tint = Loc.tackle.ITEMS[id].color
	_mat.shader = preload("res://shaders/groundbait.gdshader")
	_mat.set_shader_parameter("crumbs",preload("res://assets/tackle/groundbait_fine.png"))
	_mat.set_shader_parameter("tint",_tint)
	var bucket := ColorRect.new()
	bucket.material = _mat
	bucket.show_behind_parent = true
	bucket.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bucket)
	bucket.set_anchors_preset(PRESET_CENTER)
	bucket.position = size*.5 - Vector2(318,318)
	bucket.size = Vector2(636,636)
	resized.connect(func(): bucket.position = size*.5 - bucket.size*.5)


func add_water() -> void:
	if _turns < DRY or _wet_age >= 0.: return
	_wet_age = 0.
	_wet_origin = _target_spin
	_mat.set_shader_parameter("wet_origin",_wet_origin)
	set_process(true)


func _process(dt: float) -> void:
	var pouring := _wet_age < 0. and _age < POUR
	var watering := _wet_age >= 0. and _wet_age < 1.
	if watering:
		_wet_age += dt
		_mat.set_shader_parameter("water",smoothstep(.16,.88,_wet_age))
	elif pouring:
		_age += dt
		_mat.set_shader_parameter("fill",smoothstep(.24,POUR,_age))
	if pouring or watering: queue_redraw()
	# Short follow-through smooths out sparse touch samples. Only real
	# movement of the finger earns progress.
	_spin = lerpf(_spin,_target_spin,1.-exp(-dt*13.))
	if absf(_target_spin-_spin) < .001:
		_spin = _target_spin
		if not pouring and not watering: set_process(false)
	_mat.set_shader_parameter("twist",_spin)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_previous = (event.position-size*.5) if event.pressed else Vector2.ZERO
		if not event.pressed: _mat.set_shader_parameter("finger",Vector2(3,3))
		accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		stir(event.position-size*.5)
		accept_event()


func stir(pos: Vector2) -> void:
	var old := _previous
	_previous = pos
	if _age < POUR or _turns >= DRY+WET: return
	if _turns >= DRY and _wet_age < .88: return
	var radius := minf(pos.length(),old.length())
	if radius < 42. or maxf(pos.length(),old.length()) > 282.:
		_mat.set_shader_parameter("finger",Vector2(3,3))
		return
	var step := old.angle_to(pos)
	if absf(step) > 1.1: return
	_target_spin += step * (.48 if _wet_age < 0. else .34)
	set_process(true)
	_mat.set_shader_parameter("finger",pos/318.)
	_turns += absf(step) * smoothstep(42.,122.,radius)
	if _wet_age < 0. and _turns >= DRY:
		_turns = DRY
		needs_water.emit()
	_mat.set_shader_parameter("blended",clampf((_turns-DRY)/WET,0.,1.))
	progress_changed.emit(minf(1.,_turns/(DRY+WET)))
	if _turns >= DRY+WET:
		_mat.set_shader_parameter("finger",Vector2(3,3))
		finished.emit()


func _draw() -> void:
	var c := size*.5
	var water := _wet_age >= 0.
	var t := _wet_age if water else _age
	var span := 1. if water else POUR
	if t >= span: return
	var impact := c + (Vector2(75,-60) if water else Vector2.ZERO)
	var source := c + (Vector2(232,-292) if water else Vector2(-117,-155))
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 1782
	for i in (155 if water else 310):
		var u := fposmod(t*3.1+rnd.randf(),1.)
		var dx := rnd.randf_range(-1.,1.)
		var k := rnd.randf_range(.62,1.3)
		if u > t*3.1 or t-u/3.1 > span-.33: continue
		var point := Vector2(lerpf(source.x,impact.x,u),lerpf(source.y,impact.y,u*u))
		point.x += dx*(12.+20.*u)
		var color := Color("acdfffd0") if water else _tint*Color("ae7540")
		draw_circle(point,k*(5. if water else 2.5),Color(color*k,color.a),true,-1.,true)
	if not water:
		var fade := smoothstep(0.,.16,t)*(1.-smoothstep(POUR-.32,POUR,t))
		draw_set_transform(source,2.38+.04*sin(t*21.))
		draw_texture_rect(_bag,Rect2(-66,-20,168,252),false,Color(Color.WHITE,fade))
