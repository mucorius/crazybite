extends "res://scripts/fishing_location.gd"

const TEX_BG: Texture2D = preload("res://assets/backgrounds/loc_tisza_bg.png")
const WATER_MASK := preload("res://assets/backgrounds/loc_tisza_bg_water_mask.png")
const TREE := preload("res://assets/props/tisza_alder.png")
const TREE_SHADER := preload("res://shaders/tree_breeze.gdshader")
const REEDS := preload("res://assets/props/tisza_reeds.png")
const GRASS := preload("res://assets/props/tisza_grass_tall.png")
const TUFT := preload("res://assets/props/tisza_grass_tuft.png")
const FLOWERS := preload("res://assets/props/tisza_grass_flowers.png")
const ROCK := preload("res://assets/props/tisza_rock_shore.png")
const WOOD := preload("res://assets/props/tisza_driftwood.png")
const DESIGN_SIZE := Vector2(450, 800)
const CURRENT_SPEED := 1.07
const Current := preload("res://scripts/tisza_current.gd")
const SHADER_WATER: Shader        = preload("res://shaders/tisza_water_flow.gdshader")

var _tree_mat := ShaderMaterial.new()
var _shadows := Node2D.new()
var _contact := GradientTexture2D.new()
var _alder := MeshInstance2D.new()
var _root_mat := ShaderMaterial.new()


func _setup_location() -> void:
	_lit_materials.append_array([_tree_mat, _root_mat])
	_set_landscape(TEX_BG, preload("res://assets/backgrounds/tisza_night.png"), SHADER_WATER, "spot_tisza_name", DESIGN_SIZE)
	_water_mat.set_shader_parameter("water_mask", WATER_MASK)
	_water_mat.set_shader_parameter("breakup", preload("res://assets/textures/water_caustics_seamless.png"))
	_water_mat.set_shader_parameter("wood", WOOD)
	_water_mat.set_shader_parameter("flow_speed", CURRENT_SPEED)
	_water_mat.set_shader_parameter("current_field", Current.texture())
	_water_mat.set_shader_parameter("water_strength", 1.0)
	_setup_bank()


func _setup_bank() -> void:
	# Bake the feathering once, then batch one quad per contact patch.
	_contact.width = 96
	_contact.height = 96
	_contact.fill = GradientTexture2D.FILL_RADIAL
	_contact.fill_from = Vector2(.5,.5)
	_contact.fill_to = Vector2(1.,.5)
	_contact.gradient = Gradient.new()
	_contact.gradient.offsets = PackedFloat32Array([0., .45, .74, 1.])
	_contact.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.,1.,1.,.66), Color.TRANSPARENT])
	_bank.draw.connect(_draw_shore)
	_root_mat.shader = preload("res://shaders/tisza_shore.gdshader")
	var plane := PlaneMesh.new()
	plane.orientation = PlaneMesh.FACE_Z
	plane.size = Vector2(305, 694)
	plane.subdivide_width = 72
	plane.subdivide_depth = 96
	_alder.mesh = plane
	_alder.texture = TREE
	_alder.position = Vector2(160, 319)
	_tree_mat.shader = TREE_SHADER
	_alder.material = _tree_mat
	_bank.add_child(_alder)
	_bank.add_child(_shadows)

	_prop(REEDS, Vector2(75, 667), 106)
	_prop(GRASS, Vector2(41, 678), 132)
	_prop(ROCK, Vector2(60, 698), 68, false)
	_prop(TUFT, Vector2(94, 706), 82)
	_prop(FLOWERS, Vector2(30, 714), 81)
	_prop(ROCK, Vector2(163, 761), 56, false)
	_prop(TUFT, Vector2(144, 768), 59)
	_prop(FLOWERS, Vector2(207, 802), 100)
	_prop(GRASS, Vector2(264, 826), 91)


func _prop(tex: Texture2D, root: Vector2, width: float, plant := true) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.material = _root_mat
	sprite.set_instance_shader_parameter("flex", (0.024 if tex == REEDS else 0.041) if plant else 0.0)
	sprite.set_instance_shader_parameter("phase", root.x * 0.021)
	sprite.centered = false
	sprite.offset = -tex.get_size() * Vector2(0.5, 1.0)
	sprite.position = root
	sprite.scale = Vector2.ONE * width / tex.get_width()
	_bank.add_child(sprite)

	# Project each silhouette along the ground, away from the dawn light.
	var shadow := Sprite2D.new()
	shadow.texture = tex
	shadow.centered = false
	shadow.offset = sprite.offset
	shadow.material = _root_mat
	shadow.set_instance_shader_parameter("flex", sprite.get_instance_shader_parameter("flex"))
	shadow.set_instance_shader_parameter("phase", root.x * 0.021)
	shadow.set_instance_shader_parameter("shadow", true)
	var scale_factor := sprite.scale.x
	var cast := Vector2(0.13, 0.32) if plant else Vector2(0.22, 0.42)
	shadow.transform = Transform2D(Vector2.RIGHT * scale_factor, -cast * scale_factor, root - Vector2(0, 4))
	_shadows.add_child(shadow)


func _draw_shore() -> void:
	if "--flow-guides" in OS.get_cmdline_user_args() or "--far-guides" in OS.get_cmdline_user_args():
		Current.draw_guides(_bank)
	# Feather contact shadows into the painted soil underneath the sprites.
	for prop in _bank.get_children():
		if prop is Sprite2D:
			var width: float = prop.texture.get_width() * prop.scale.x
			_draw_contact_shadow(prop.position, width)
	_bank.draw_set_transform(Vector2.ZERO)


func _draw_contact_shadow(root: Vector2, width: float) -> void:
	_bank.draw_set_transform(root - Vector2(3.0, 3.0), 0.12, Vector2(1.0, 0.23))
	var span := Vector2.ONE * width * .98
	_bank.draw_texture_rect(_contact, Rect2(-span*.5, span), false, Color(.045,.045,.025,.58))


func _place_bank() -> void:
	# Pin the middle of the trunk to the visible left edge.
	_alder.position.x = 138.0 - _bank.position.x / _bank.scale.x


func _apply_visual_settings() -> void:
	var v: bool = Loc.visual_effects_enabled
	_water_mat.set_shader_parameter("water_strength", 1.0 if v else 0.0)
	_tree_mat.set_shader_parameter("wind", 1.0 if v else 0.0)
	_root_mat.set_shader_parameter("wind", 1.0 if v else 0.0)
