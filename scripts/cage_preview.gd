extends TextureRect

# Inspect the actual cage used on the bank, with the charge rising inside.
const Gear := preload("res://scripts/tackle.gd")
var _mat := ShaderMaterial.new()
var _time := 0.
var _level := 0.


func _ready() -> void:
	custom_minimum_size = Vector2(280,328)
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = Vector2i(320,368)
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var camera := Camera3D.new()
	camera.position.z = 350.
	camera.size = 500.
	camera.far = 1500.
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(camera)
	var obj := MeshInstance3D.new()
	obj.mesh = load("res://assets/tackle/iso/feeder/"+Loc.tackle.equipped.terminal+".res")
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = preload("res://shaders/feeder.gdshader")
	_mat.set_shader_parameter("frame",Vector2(vp.size))
	_mat.set_shader_parameter("kind",3)
	_mat.set_shader_parameter("anchor",Vector2(184.,38.))
	_mat.set_shader_parameter("turn",.18)
	_mat.set_shader_parameter("zoom",3.17)
	var color: Color = Gear.ITEMS[Loc.tackle.mixture].color
	_mat.set_shader_parameter("mix_color",Vector3(color.r*.84,color.g*.72,color.b*.59))
	obj.material_override = _mat
	vp.add_child(obj)
	texture = vp.get_texture()
	_level = 1. if Loc.tackle.packed else 0.


func _process(delta: float) -> void:
	_time += delta
	_level = move_toward(_level,1. if Loc.tackle.packed else 0.,delta*2.35)
	_mat.set_shader_parameter("twist",.55+.24*sin(_time*1.7))
	_mat.set_shader_parameter("fill_amount",smoothstep(.0,1.,_level))
