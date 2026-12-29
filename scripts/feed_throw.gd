extends Node2D

signal landed(mix: String, distance: int, grams: int)
const Art := preload("res://scripts/tackle_art.gd")
var ball := Art.feed("ball")
var mix := ""
var metres := 0
var _grams := 167
var _from: Vector2
var _to: Vector2
var _age := 0.
var _flight := 0.
var _tint: Color


func _ready() -> void:
	set_process(false)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func cast(id: String, distance: int, origin: Vector2, target: Vector2, grams := 167) -> void:
	_grams = grams
	mix = id
	metres = distance
	_from = origin
	_to = target + Vector2(28,9)
	_tint = Loc.tackle.ITEMS[id].color
	_age = 0.
	_flight = .48 + .12*sqrt(distance)
	Soundscape.throw_groundbait()
	set_process(true)
	queue_redraw()


func _process(dt: float) -> void:
	var old := _age
	_age += dt
	if old < _flight and _age >= _flight:
		Soundscape.groundbait_hit(metres)
		landed.emit(mix,metres,_grams)
	if _age >= _flight+1.25:
		set_process(false)
		mix = ""
	queue_redraw()


func _draw() -> void:
	if mix.is_empty(): return
	var t := _age/_flight
	var scale_at_hit := 9./(9.+metres)
	if t < 1.:
		var arc := 4.*t*(1.-t)
		var p := _from.lerp(_to,t) - Vector2(0,arc*(210.+metres*7.))
		var radius: float = 68.*pow(_grams/167.,.333)*lerpf(1.,scale_at_hit,t)/(1.+t*1.2)
		draw_set_transform(p,t*5.4)
		draw_texture_rect(ball, Rect2(-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,_tint)
		return
	var sec := _age - _flight
	var k := .45+scale_at_hit
	draw_set_transform(_to,0.,Vector2(k,k*.33))
	for i in 3:
		var u := sec-.11*i
		if u <= 0. or u >= 1.: continue
		var r := 8.+146.*sqrt(u)
		draw_arc(Vector2.ZERO,r,0.,TAU,64,Color("284454",.55*(1.-u)),6.,true)
		draw_arc(Vector2.ZERO,r+4.,0.,TAU,64,Color("fff2d6",.82*(1.-u)),4.,true)
	draw_set_transform(_to,0.,Vector2.ONE*k)
	for i in 30:
		var u := sec/(.36+.18*sin(i*7.9))
		if u >= 1.: continue
		var a := i*2.4
		var p := Vector2(cos(a)*u*93.,sin(a)*u*25.-4.*u*(1.-u)*(48.+27.*cos(i*3.4)))
		draw_line(p,p+Vector2(1.,9.*(1.-u)),Color("daf6ff",.85*(1.-u)),4.,true)
