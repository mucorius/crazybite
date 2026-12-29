extends Node2D

const Bed := preload("res://scripts/fishing_depth.gd")
const Bites := preload("res://scripts/float_bites.gd")
var _cloud := GradientTexture2D.new()
var _spots: Array[Bites.FeedSpot]
var _water: String
var _extent: Vector2
var _next_draw := 0.
var _latest: Bites.FeedSpot
var _feeder := false


func _ready() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE,Color(Color.WHITE,0.)])
	_cloud.gradient = gradient
	_cloud.fill = GradientTexture2D.FILL_RADIAL
	_cloud.fill_from = Vector2(.5,.5)
	_cloud.fill_to = Vector2(1.,.5)
	_cloud.width = 128
	_cloud.height = 128


func refresh(spots: Array[Bites.FeedSpot], water: String, extent: Vector2, delta: float) -> void:
	visible = not spots.is_empty() and Loc.visual_effects_enabled
	if not visible:
		_latest = null
		return
	# Only fresh particles move quickly. Let suspended dust drift at
	# a lower redraw rate without slowing the rod, the timer or the bite.
	var newest: Bites.FeedSpot = spots.back()
	var feeder := Loc.tackle.is_feeder()
	_next_draw -= delta
	if _latest == newest and _water == water and _extent == extent and _feeder == feeder and _next_draw > 0.:
		return
	_latest = newest
	_feeder = feeder
	_next_draw = (1./30.) if newest.remaining > Bites.FEED_SECONDS - 7. else .10
	_spots = spots
	_water = water
	_extent = extent
	queue_redraw()


func _point(metres: float) -> Vector2:
	return Bed.feeder_project(_water,metres) if _feeder else Bed.project(_water,metres)


func _draw() -> void:
	for spot in _spots:
		var t := Bites.FEED_SECONDS - spot.remaining
		var spread := .08+.92*smoothstep(0.,3.8,t)
		var opacity := spot.concentration * smoothstep(0.,.28,t)*smoothstep(0.,18.,spot.remaining)
		var tint: Color = Loc.tackle.ITEMS[spot.mix].color
		var center := _extent*_point(spot.metres)
		var radius := Bites.FEED_RADIUS * spread
		# Project the near and far halves separately to follow the cast axis.
		var near := _extent*_point(maxf(Bed.MIN_RANGE,spot.metres-radius))
		var far := _extent*_point(minf(Bed.max_cast(_water),spot.metres+radius))
		var width := _extent.x*1.35*spread/(spot.metres+6.)
		for i in 16:
			var a := i*2.4 + spot.metres
			var u := cos(a)*.69
			var p := center.lerp(near if u>0. else far,absf(u))
			p.x += width*(sin(a)*.68+.12*sin(2.*a+t*.45))
			var size := Vector2(width*.88, maxf(9.,(near.y-far.y)*.31))
			var fade := opacity*(.053+.091*exp(-t*.32))
			draw_texture_rect(_cloud,Rect2(p-size,size*2.),false,Color(tint,fade))
		if t > 7.: continue
		for i in 48:
			var a := i*2.4
			var r := sqrt(i/48.) * width
			var pos := center+Vector2(cos(a)*r,sin(a)*r*.35+t*3.)
			draw_circle(pos,1.+.7*sin(a),Color(tint,.55*opacity*(1.-t/7.)),true,-1.,true)
