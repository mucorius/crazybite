extends TextureRect

const MOTION := preload("res://shaders/title_logo.gdshader")
const BEAT := 4.8
# A loose bead of water in the original illustration, reused for the spray.
const DROP := Rect2(684,338,40,25)

var _motion := ShaderMaterial.new()
var _spray := Node2D.new()
var _seconds := 0.


func _init() -> void:
	name = "TitleLogo"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	modulate.a = 0.
	_motion.shader = MOTION
	add_child(_spray)
	_spray.draw.connect(_draw_spray)


func animate(enabled: bool) -> void:
	material = _motion if enabled else null
	_spray.visible = enabled
	set_process(enabled)


func _process(delta: float) -> void:
	_seconds += delta
	_motion.set_shader_parameter("seconds",_seconds)
	_spray.queue_redraw()


func _draw_spray() -> void:
	if not texture: return
	var beat := fmod(_seconds,BEAT)
	if beat < .95 or beat > 2.85: return
	var unit := size.x / texture.get_width()
	# Shorter second splash as the fish falls back. Each bead follows its
	# own parabola, pointing along the velocity and shrinking as it lands.
	for i in 12:
		var side := -1. if i%2 else 1.
		var launch := .95 if i < 6 else 1.89
		var u := (beat-launch-.043*(i%3)) / (.61+.14*sin(i*7.))
		if u <= 0. or u >= 1.: continue
		var h := (94.+31.*cos(4.*i)) * (1. if i < 6 else .69)
		var dx := side*(98.+55.*sin(i*4.3))
		var pos := Vector2(993.+side*181.+dx*u,354.-4.*h*u*(1.-u))
		var v := Vector2(dx,-4.*h*(1.-2.*u))
		var radius := unit*(.34+.16*sin(1.7*i))*sqrt(sin(PI*u))
		_spray.draw_set_transform(pos*unit, v.angle()+2.85, Vector2.ONE*radius)
		_spray.draw_texture_rect_region(texture,Rect2(-DROP.size*.5,DROP.size),DROP)
