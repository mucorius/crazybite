extends Control

# Print all packs from the same inventory records used by the shop and rig.
const Gear := preload("res://scripts/tackle.gd")
const Catalog := preload("res://scripts/fish_catalog.gd")
const CARD := Vector2(360,480)
const INK := Color("0d1016")
const PAPER := Color("faf9f4")
const STEEL := Color("b9c1c7")
const SILVER := Color("e4e6e5")
var _item: Dictionary
var _face: Font
var _decimal: String
var _fish := Polygon2D.new()
var _bounds: Rect2


func configure(id: String, face: Font, decimal: String) -> void:
	_item = Gear.ITEMS[id]
	_face = face
	_decimal = decimal
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var species := "catfish" if _item.size is String else ("carp" if _item.size <= 6 else "bream")
	var index := Catalog.WATERS.dnipro.find(species)
	_bounds = Catalog.SPECIES[species].bounds
	var outline := PackedVector2Array(Catalog.CUTS[index])
	var lower := PackedVector2Array(Catalog.CUTS[index+1])
	lower.reverse()
	outline.append_array(lower)
	_fish.polygon = outline
	_fish.uv = outline
	_fish.texture = preload("res://assets/journal/dnipro.png")
	var print_material := ShaderMaterial.new()
	print_material.shader = preload("res://shaders/packet_ink.gdshader")
	_fish.material = print_material
	add_child(_fish)
	resized.connect(_fit_print)
	_fit_print()


func _fit_print() -> void:
	var zoom := minf(size.x/CARD.x,size.y/CARD.y)
	var origin := (size-CARD*zoom)*.5
	_fish.scale = Vector2.ONE*zoom*minf(188./_bounds.size.x,145./_bounds.size.y)
	_fish.rotation = -.31
	_fish.position = origin+Vector2(259,344)*zoom-(_bounds.get_center()*_fish.scale).rotated(_fish.rotation)


func _type(value: String, x: float, y: float, w: float, px: int, color: Color) -> void:
	var span := _face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var fit := mini(px,floori(px*w/maxf(span,1.)))
	draw_string(_face,Vector2(x,y-(px-fit)*.35),value,HORIZONTAL_ALIGNMENT_CENTER,w,fit,color)


func _hook(heavy: bool) -> void:
	# Round bend, eye, needle point and barb, enlarged in a blister window.
	var path := PackedVector2Array([Vector2(144,384),Vector2(73,384)])
	for i in range(1,29):
		path.append(Vector2(73,346)+Vector2.from_angle(PI*.5+PI*i/28.)*38.)
	path.append(Vector2(91,308))
	var wide := 11. if heavy else 8.
	draw_polyline(path,INK,wide,true)
	draw_polyline(path,STEEL,wide*.4,true)
	draw_colored_polygon([Vector2(88,303),Vector2(127,314),Vector2(101,313),Vector2(93,320),Vector2(94,312),Vector2(88,312)],INK)
	draw_arc(Vector2(148,384),7,0,TAU,24,INK,5,true)


func _draw() -> void:
	var zoom := minf(size.x/CARD.x,size.y/CARD.y)
	draw_set_transform((size-CARD*zoom)*.5,0.,Vector2.ONE*zoom)
	var heavy := bool(_item.get("heavy",false))
	var leader: bool = _item.slot=="leader"
	var stripe := Color("ff9c18") if leader else Color("58b6e4")
	if heavy: stripe = Color("bce438")
	# Trace the hanging slot as part of the top edge, leaving the hole
	# transparent against both the shop list and the inspection panel.
	var edge := PackedVector2Array([Vector2(54,52),Vector2(54,14)])
	for i in 9:
		edge.append(Vector2(68,14)+14.*Vector2.from_angle(PI+PI*.5*i/8.))
	for i in 9:
		edge.append(Vector2(292,14)+14.*Vector2.from_angle(-PI*.5+PI*.5*i/8.))
	edge.append(Vector2(306,52))
	var rim := PackedVector2Array()
	for i in 13:
		rim.append(Vector2(269,38)+14.*Vector2.from_angle(PI*.5-PI*i/12.))
	for i in 17:
		rim.append(Vector2(180,29)+Vector2(25,18)*Vector2.from_angle(-.28-(PI-.56)*i/16.))
	for i in 13:
		rim.append(Vector2(91,38)+14.*Vector2.from_angle(-PI*.5-PI*i/12.))
	edge.append_array(rim)
	draw_colored_polygon(edge,INK)
	draw_rect(Rect2(54,52,252,18),INK)
	rim.append(rim[0])
	draw_polyline(rim,Color("636d74"),1.4,true)
	draw_rect(Rect2(0,68,360,412),INK)
	draw_rect(Rect2(2,157,356,269),PAPER)
	draw_circle(Vector2(91,111),34,Color("ed3531"),true,-1,true)
	draw_colored_polygon([Vector2(73,137),Vector2(91,81),Vector2(103,135),Vector2(92,118)],PAPER)
	_type("FG",127,142,119,84,PAPER)
	for i in 3:
		var x := 248+i*14
		draw_colored_polygon([Vector2(x,132),Vector2(x+13,90),Vector2(x+21,90),Vector2(x+8,132)],stripe)
	draw_rect(Rect2(0,155,360,56),stripe)
	draw_colored_polygon([Vector2(236,154),Vector2(360,154),Vector2(360,204),Vector2(254,204)],INK)
	var series := "WELS" if heavy else "FEEDER"
	if not leader: series = "CARP" if str(_item.size)=="6" else "MATCH"
	_type(series,6,198,226,49,INK)
	_type(Loc.localized("ШТ.", "QTY"),254,192,42,19,SILVER)
	_type(str(_item.pack),295,196,61,49,PAPER)
	var w := 109 if leader else 178
	draw_rect(Rect2(0,214,w,63),INK)
	_type("№",3,260,32,28,PAPER)
	_type(str(_item.size),36,265,w-39,59,PAPER)
	if leader:
		_type("Ø",w+3,247,24,27,INK)
		_type("mm",w+2,267,28,17,INK)
		_type("0%s%02d"%[_decimal,_item.diameter],w+28,261,95,42,INK)
		draw_line(Vector2(246,215),Vector2(238,276),INK,3,true)
		_type("%d cm"%_item.cm,250,261,102,40,INK)
	else:
		_type(Loc.localized("ГАЧКИ", "HOOKS"),182,260,173,42,INK)
	draw_rect(Rect2(0,274,360,4),INK)
	draw_rect(Rect2(12,285,154,124),STEEL)
	draw_rect(Rect2(17,290,144,114),Color.WHITE)
	_hook(heavy)
	draw_rect(Rect2(0,416,360,12),stripe)
	_type(Loc.localized("ПЕТЛЯ", "LOOP") if leader else Loc.localized("ОДИНАРНИЙ", "SINGLE"),12,464,134,32,PAPER)
	draw_line(Vector2(151,453),Vector2(272,453),STEEL,3,true)
	if leader:
		var loop := PackedVector2Array()
		for i in 37:
			var a := TAU*i/36.
			loop.append(Vector2(272.+33.*(1.-cos(a)),453.+sin(a)*(9.-5.*cos(a))))
		draw_polyline(loop,STEEL,4.,true)
	else:
		draw_line(Vector2(272,453),Vector2(303,453),STEEL,3,true)
		draw_arc(Vector2(315,453),12,0,TAU,28,STEEL,4,true)
	draw_set_transform(Vector2.ZERO)
