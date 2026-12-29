extends Control

# A brief glint travels around the catch portrait, with a second
# layer of sparks for a new journal entry. The frame stays still.
const GOLD := Color("ffbf52")
const LIGHT := Color("fff3bc")
var _time := 0.
var _discovery := false
var _rim := StyleBoxFlat.new()


func attach(panel: PanelContainer, discovery: bool) -> void:
	_discovery = discovery
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_rim.draw_center = false
	_rim.set_corner_radius_all(26)
	_rim.set_border_width_all(4)
	_rim.shadow_size = 34 if discovery else 24
	_rim.shadow_offset = Vector2.ZERO


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= 1.95:
		queue_free()


func _draw() -> void:
	var frame: Vector2 = get_parent().size
	draw_set_transform(-position)
	var glow := smoothstep(0.,.11,_time) * (1.-smoothstep(.24,1.90,_time))
	_rim.shadow_color = Color(GOLD,glow*(.86 if _discovery else .63))
	_rim.border_color = Color(GOLD.lerp(LIGHT,glow),glow)
	draw_style_box(_rim,Rect2(Vector2.ZERO,frame))
	# Keep the highlights clear of the fish and the weight label.
	for side in [-1.,1.]:
		for i in (12 if _discovery else 8):
			var t := (_time-.07*i)/1.04
			if t <= 0. or t >= 1.: continue
			var edge := -1. if i%2 == 0 else 1.
			var anchor := frame*.5 + Vector2(side*(frame.x*.5-34.)*(1.-fmod(.39*i,1.)),edge*frame.y*.5)
			var pos := anchor + Vector2(side*t*14.,edge*(5.+28.*t)-13.*t*t)
			var pulse := sin(t*PI)
			var radius := (6.+float(i%3)*3.)*pulse
			if radius < .8: continue
			draw_circle(pos,radius*1.35,Color(GOLD,.14*pulse),true,-1.,true)
			var points := PackedVector2Array()
			for j in 8:
				var ray := Vector2.RIGHT.rotated(j*PI*.25+.24*t)
				points.append(pos+ray*Vector2(.8,1.25)*radius*(1. if j%2==0 else .23))
			draw_colored_polygon(points,Color(LIGHT,pulse))
