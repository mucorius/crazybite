extends "res://scripts/fishing_location.gd"

const LANDSCAPE := preload("res://assets/backgrounds/dnipro_dawn.png")
const SHORE := preload("res://assets/props/dnipro_shore.png")
const LILIES := preload("res://assets/props/dnipro_lilies.png")
const WATER := preload("res://shaders/dnipro_water.gdshader")
const REEDS := Rect2(26, 28, 564, 552)
const SEDGE := Rect2(652, 64, 582, 514)
const GRASS := Rect2(22, 737, 584, 389)
const STONES := Rect2(660, 779, 564, 320)
const PAD := Rect2(18, 220, 594, 242)
const RED_PAD := Rect2(648, 224, 590, 236)
const BLOOM := Rect2(16, 780, 598, 305)
const BUD := Rect2(689, 822, 501, 238)

var _shore_mat := ShaderMaterial.new()
var _lily_mat := ShaderMaterial.new()
var _ground := Node2D.new()


func _setup_location() -> void:
	_lit_materials.append_array([_shore_mat, _lily_mat])
	_set_landscape(LANDSCAPE, preload("res://assets/backgrounds/dnipro_night.png"), WATER, "spot_dnipro_name", LANDSCAPE.get_size())
	_shore_mat.shader = preload("res://shaders/dnipro_plants.gdshader")
	_lily_mat.shader = preload("res://shaders/dnipro_lilies.gdshader")

	# The centres of both the deeper channel and the casting area stay clear.
	_lily(RED_PAD, Vector2(749, 1214), 54)
	_lily(PAD, Vector2(790, 1233), 75)
	_lily(BUD, Vector2(713, 1245), 61)
	_lily(RED_PAD, Vector2(766, 1253), 78, true)
	_lily(PAD, Vector2(658, 1264), 49, true)
	_lily(RED_PAD, Vector2(158, 1309), 72)
	_lily(PAD, Vector2(226, 1307), 81)
	_lily(RED_PAD, Vector2(290, 1319), 64, true)
	_lily(PAD, Vector2(147, 1333), 99, true)
	_lily(BLOOM, Vector2(215, 1350), 114)
	_lily(PAD, Vector2(284, 1363), 74)
	_lily(RED_PAD, Vector2(204, 1399), 83, true)

	_bank.add_child(_ground)
	_plant(REEDS, Vector2(116, 1517), 203, 0.031)
	_plant(SEDGE, Vector2(825, 1546), 237, 0.042)
	_plant(STONES, Vector2(213, 1553), 137, 0.0)
	_plant(GRASS, Vector2(137, 1599), 194, 0.035)
	_plant(GRASS, Vector2(783, 1581), 139, 0.037, true)
	_plant(STONES, Vector2(659, 1598), 93, 0.0, true)
	_plant(GRASS, Vector2(756, 1698), 232, 0.028)


func _sprite(atlas: Texture2D, region: Rect2, root: Vector2, width: float, flipped: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.region_filter_clip_enabled = true
	sprite.centered = false
	sprite.offset = -region.size * Vector2(0.5, 1.0)
	sprite.position = root
	sprite.flip_h = flipped
	sprite.scale = Vector2.ONE * width / region.size.x
	sprite.material = _lily_mat if atlas == LILIES else _shore_mat
	sprite.set_instance_shader_parameter("region", Vector4(region.position.x, region.position.y,
			region.size.x, region.size.y) / float(atlas.get_width()))
	return sprite


func _plant(region: Rect2, root: Vector2, width: float, flex: float, flipped := false) -> void:
	for shadow in [true, false]:
		var sprite := _sprite(SHORE, region, root, width, flipped)
		sprite.set_instance_shader_parameter("phase", root.x * 0.009)
		sprite.set_instance_shader_parameter("flex", flex)
		sprite.set_instance_shader_parameter("cast_shadow", shadow)
		if shadow:
			var scale_factor := sprite.scale.x
			var cast := Vector2(0.20, -0.25) if flex > 0 else Vector2(0.23, -0.48)
			sprite.transform = Transform2D(Vector2.RIGHT * scale_factor, cast * scale_factor, root - Vector2(0, 7))
			_ground.add_child(sprite)
		else:
			_bank.add_child(sprite)


func _lily(region: Rect2, stem: Vector2, width: float, flipped := false) -> void:
	# Meniscus, reflection, contact shadow, then the upright pad.
	for layer in [3, 1, 2, 0]:
		var sprite := _sprite(LILIES, region, stem, width, flipped)
		sprite.set_instance_shader_parameter("units", region.size.x / width)
		sprite.set_instance_shader_parameter("stem", stem)
		sprite.set_instance_shader_parameter("layer", float(layer))
		if layer == 2:
			sprite.position += Vector2(-0.65, width * 0.018)
		_bank.add_child(sprite)


func _apply_visual_settings() -> void:
	var motion := 1.0 if Loc.visual_effects_enabled else 0.0
	for mat in [_water_mat, _lily_mat, _shore_mat]:
		mat.set_shader_parameter("motion", motion)
