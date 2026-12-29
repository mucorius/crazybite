extends ColorRect

# A single screen copy for the wet lens, followed by one instanced draw
# for all the falling streaks. Both sit behind the interactive HUD.
var _lens := ShaderMaterial.new()
var _streaks := ShaderMaterial.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens.shader = preload("res://shaders/rain_camera.gdshader")
	_lens.set_shader_parameter("clouds_lut", preload("res://assets/ui/mist_lut.png"))
	material = _lens
	_streaks.shader = preload("res://shaders/rain_streaks.gdshader")
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_2D
	drops.mesh = QuadMesh.new()
	drops.instance_count = 960
	for i in drops.instance_count:
		drops.set_instance_transform_2d(i, Transform2D.IDENTITY)
	var layer := MultiMeshInstance2D.new()
	layer.multimesh = drops
	layer.material = _streaks
	add_child(layer)
	resized.connect(_resize)
	_resize()


func _resize() -> void:
	_streaks.set_shader_parameter("viewport_size", size)


func set_intensity(intensity: float) -> void:
	visible = intensity > 0.0
	_lens.set_shader_parameter("rain", intensity)
	_streaks.set_shader_parameter("rain", intensity)


func set_darkness(darkness: float) -> void:
	_lens.set_shader_parameter("night", darkness)
	_streaks.set_shader_parameter("night", darkness)
