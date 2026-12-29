@abstract
extends Control

const TEX_WATER_NORMAL: Texture2D = preload("res://assets/textures/water_normal_seamless.png")

const TackleMenu := preload("res://scripts/tackle_menu.gd")
const TEX_TACKLE := preload("res://assets/ui/map/nav_tackle.png")
const TEX_ICON_RAIN := preload("res://assets/ui/map/icon_rain.svg")
const TEX_ICON_MOON := preload("res://assets/ui/map/icon_moon.png")
const TEX_ICON_SUN: Texture2D     = preload("res://assets/ui/map/icon_sun.png")

const HUD_BG := Color(0.082, 0.118, 0.152, 0.84)
const HUD_BG_HOVER := Color(0.13, 0.18, 0.23, 0.92)
const HUD_BORDER := Color(0.76, 0.64, 0.43, 0.68)
const HUD_BORDER_BRIGHT := Color(0.95, 0.79, 0.47, 0.92)
const HUD_TEXT := Color(0.96, 0.94, 0.89, 1.0)
const HUD_TEXT_GOLD := Color(0.97, 0.82, 0.50, 1.0)

const BG_FOCAL := Vector2(0.50, 0.54)

var _ui_font: Font
var _bold_font: Font

var _lit_materials: Array[ShaderMaterial] = []
# Cap the cost of water and weather on high-density screens. Tackle, the
# magnifier, fish and controls stay in the native window at full refresh.
const LANDSCAPE_PIXELS := 1458000.0
var _scenery: SubViewport
var _backdrop: TextureRect
var _water_mat: ShaderMaterial
var _rain_layer := preload("res://scripts/rain_layer.gd").new()

var _bank := Node2D.new()
var _design_size: Vector2
var _title_key: String

var _top_margin: MarginContainer
var _top_row: HBoxContainer
var _back_btn: Button
var _fishing := preload("res://scripts/float_fishing.gd").new()
var _tackle_btn: Button
var _tackle_menu: TackleMenu
var _title_pill: PanelContainer
var _title_lbl: Label
var _time_pill: PanelContainer
var _time_icon: TextureRect
var _time_lbl: Label

var _fade_overlay: ColorRect
var _transitioning: bool = false


func _ready() -> void:
	_ui_font = UITheme.create_ui_font()
	_bold_font = UITheme.create_bold_font()

	var landscape: Node = self
	if get_window().size.x * get_window().size.y > LANDSCAPE_PIXELS * 1.15:
		_scenery = SubViewport.new()
		_scenery.disable_3d = true
		_scenery.gui_disable_input = true
		_scenery.size_2d_override_stretch = true
		add_child(_scenery)
		_resize_scenery()
		var view := TextureRect.new()
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.mouse_filter = MOUSE_FILTER_IGNORE
		view.texture_filter = TEXTURE_FILTER_LINEAR
		view.texture = _scenery.get_texture()
		add_child(view)
		view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_fishing.rig.scenery = view.texture
		landscape = _scenery

	_setup_location()
	landscape.add_child(_backdrop)
	landscape.add_child(_bank)
	landscape.add_child(_rain_layer)
	_fishing.water = _title_key.trim_prefix("spot_").trim_suffix("_name")
	Soundscape.enter(_fishing.water)
	add_child(_fishing)
	_fishing.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_setup_hud()
	_fishing.controls_changed.connect(_place_tackle_button)
	Loc.rain_changed.connect(_update_rain)
	Loc.settings_changed.connect(_refresh_weather)
	_refresh_weather()
	Loc.clock_changed.connect(_update_clock)
	Loc.light_changed.connect(_update_lighting)
	_update_clock(Loc.minutes)
	_update_lighting(Loc.night_factor)
	_setup_fade_overlay()

	Loc.language_changed.connect(func(_l: String): _apply_texts())
	Loc.settings_changed.connect(_apply_visual_settings)
	resized.connect(_on_viewport_resized)

	_apply_texts()
	_apply_visual_settings()
	_on_viewport_resized()
	_fade_in()
	_handle_cli_capture_if_requested()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_back()
		get_viewport().set_input_as_handled()


func _handle_back() -> void:
	if is_instance_valid(_tackle_menu):
		_tackle_menu.go_back()
	elif not _fishing.handle_back():
		_return_to_map()


func _open_my_tackle() -> void:
	if _transitioning or is_instance_valid(_tackle_menu) or not _fishing.can_edit():
		return
	_tackle_menu = TackleMenu.new()
	_tackle_menu.mode = TackleMenu.Mode.SHORE
	_top_margin.hide()
	_fishing.hide()
	_tackle_btn.hide()
	# Keep the current scenery behind the translucent gear menu without
	# redrawing water and rain under a full-screen list every frame.
	if _scenery: _scenery.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_tackle_menu.closed.connect(func():
		if _scenery: _scenery.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		_tackle_menu.queue_free()
		_tackle_menu = null
		_top_margin.show()
		_fishing.refresh_gear()
	)
	add_child(_tackle_menu)


func _ui_scale() -> float:
	var ref_w := minf(size.x, size.y * 0.62)
	return clampf(ref_w / 1080.0, 0.52, 1.85)


func _get_covered_bg_rect() -> Rect2:
	var vp := size
	var tex_sz := _backdrop.texture.get_size()
	if vp.x <= 0.0 or vp.y <= 0.0 or tex_sz.x <= 0.0 or tex_sz.y <= 0.0:
		return Rect2(Vector2.ZERO, vp)
	var sc := maxf(vp.x / tex_sz.x, vp.y / tex_sz.y)
	var drawn := tex_sz * sc
	var off := Vector2(
		(vp.x - drawn.x) * BG_FOCAL.x,
		(vp.y - drawn.y) * BG_FOCAL.y
	)
	return Rect2(off, drawn)


@abstract
func _setup_location() -> void


func _set_landscape(tex: Texture2D, night_tex: Texture2D, shader: Shader, title_key: String, design_size: Vector2) -> void:
	_title_key = title_key
	_design_size = design_size
	_backdrop = TextureRect.new()
	_backdrop.texture = tex
	_backdrop.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_backdrop.grow_horizontal = Control.GROW_DIRECTION_END
	_backdrop.grow_vertical = Control.GROW_DIRECTION_END
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_water_mat = ShaderMaterial.new()
	_water_mat.shader = shader
	_lit_materials.append(_water_mat)
	_water_mat.set_shader_parameter("night_landscape", night_tex)
	_water_mat.set_shader_parameter("water_normal", TEX_WATER_NORMAL)
	_backdrop.material = _water_mat


func _update_clock(minutes: int) -> void:
	_time_lbl.text = "%02d:%02d" % [minutes / 60, minutes % 60]
	_update_weather_icon()
	_water_mat.set_shader_parameter("sunset", minutes >= Loc.NIGHT_START - Loc.TWILIGHT_MINUTES)


func _update_weather_icon() -> void:
	var sky := TEX_ICON_MOON if Loc.is_night() else TEX_ICON_SUN
	_time_icon.texture = TEX_ICON_RAIN if Loc.is_raining() else sky


func _refresh_weather() -> void:
	_update_rain(Loc.rain_intensity)


func _update_rain(intensity: float) -> void:
	_update_weather_icon()
	var amount := intensity if Loc.visual_effects_enabled else 0.0
	_rain_layer.set_intensity(amount)
	_water_mat.set_shader_parameter("rain", amount)


func _update_lighting(darkness: float) -> void:
	_rain_layer.set_darkness(darkness)
	for material in _lit_materials:
		material.set_shader_parameter("night", darkness)


func _place_bank() -> void:
	pass


func _make_pill(radius: int, pad_h: int, pad_v: int, bg: Color = HUD_BG, border: Color = HUD_BORDER) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.44)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 4)
	return sb


func _setup_hud() -> void:
	_top_margin = MarginContainer.new()
	_top_margin.anchor_left = 0.0
	_top_margin.anchor_right = 1.0
	_top_margin.anchor_top = 0.0
	_top_margin.anchor_bottom = 0.0
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_margin)

	_top_row = HBoxContainer.new()
	_top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_child(_top_row)

	_back_btn = Button.new()
	_back_btn.add_theme_font_override("font", _bold_font)
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.pressed.connect(_return_to_map)
	_top_row.add_child(_back_btn)

	_tackle_btn = Button.new()
	_tackle_btn.icon = TEX_TACKLE
	_tackle_btn.add_theme_font_override("font", _bold_font)
	_tackle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tackle_btn.focus_mode = Control.FOCUS_NONE
	_tackle_btn.pressed.connect(_open_my_tackle)
	add_child(_tackle_btn)
	_tackle_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_tackle_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tackle_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(sp1)

	_title_pill = PanelContainer.new()
	_title_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(_title_pill)
	_title_lbl = Label.new()
	_title_lbl.add_theme_font_override("font", _bold_font)
	_title_lbl.add_theme_color_override("font_color", HUD_TEXT_GOLD)
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_pill.add_child(_title_lbl)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(sp2)

	_time_pill = PanelContainer.new()
	_time_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(_time_pill)
	var th := HBoxContainer.new()
	th.alignment = BoxContainer.ALIGNMENT_CENTER
	_time_pill.add_child(th)
	_time_icon = TextureRect.new()
	_time_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_time_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	th.add_child(_time_icon)
	_time_lbl = Label.new()
	_time_lbl.add_theme_font_override("font", _bold_font)
	_time_lbl.add_theme_color_override("font_color", HUD_TEXT)
	_time_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	th.add_child(_time_lbl)


func _resize_scenery() -> void:
	if not _scenery or size.x <= 0. or size.y <= 0.: return
	var pixels := Vector2(get_window().size)
	if pixels.x <= 0. or pixels.y <= 0.: return
	var scale_factor := minf(1., sqrt(LANDSCAPE_PIXELS / (pixels.x * pixels.y)))
	_scenery.size_2d_override = Vector2i(size.round())
	_scenery.size = Vector2i((pixels * scale_factor).round())


func _on_viewport_resized() -> void:
	_resize_scenery()
	var bg_r := _get_covered_bg_rect()
	_backdrop.offset_left = bg_r.position.x
	_backdrop.offset_top = bg_r.position.y
	_backdrop.offset_right = bg_r.position.x + bg_r.size.x
	_backdrop.offset_bottom = bg_r.position.y + bg_r.size.y

	_bank.position = bg_r.position
	_bank.scale = bg_r.size / _design_size
	_place_bank()

	var s := _ui_scale()
	var top_pad := int(round(maxf(34.0 * s, size.y * 0.028)))
	var side_pad := int(round(26.0 * s))
	_top_margin.add_theme_constant_override("margin_left", side_pad)
	_top_margin.add_theme_constant_override("margin_right", side_pad)
	_top_margin.add_theme_constant_override("margin_top", top_pad)

	var pill_h := int(round(78.0 * s))
	var rad := int(round(39.0 * s))
	var normal := _make_pill(rad, int(round(24.0 * s)), int(round(12.0 * s)))
	var hover := _make_pill(rad, int(round(24.0 * s)), int(round(12.0 * s)), HUD_BG_HOVER, HUD_BORDER_BRIGHT)
	_back_btn.custom_minimum_size = Vector2(0, pill_h)
	_back_btn.add_theme_font_size_override("font_size", int(round(30.0 * s)))
	_back_btn.add_theme_stylebox_override("normal", normal)
	_back_btn.add_theme_stylebox_override("hover", hover)
	_back_btn.add_theme_stylebox_override("pressed", hover)
	_back_btn.add_theme_stylebox_override("focus", hover)
	_back_btn.add_theme_color_override("font_color", HUD_TEXT)
	_back_btn.add_theme_color_override("font_hover_color", HUD_TEXT_GOLD)

	_tackle_btn.add_theme_font_size_override("font_size", int(34 * s))
	_tackle_btn.add_theme_constant_override("icon_max_width", int(68 * s))
	_tackle_btn.add_theme_constant_override("h_separation", int(16 * s))
	_tackle_btn.add_theme_stylebox_override("normal", _make_pill(int(56 * s), int(34 * s), int(18 * s), HUD_BG, HUD_BORDER_BRIGHT))
	_tackle_btn.add_theme_stylebox_override("hover", hover)
	_tackle_btn.add_theme_stylebox_override("pressed", hover)
	_tackle_btn.add_theme_color_override("font_color", HUD_TEXT)
	_tackle_btn.add_theme_color_override("font_hover_color", HUD_TEXT_GOLD)
	_tackle_btn.size = Vector2(366, 114) * s
	_place_tackle_button()

	_title_pill.custom_minimum_size = Vector2(0, pill_h)
	_title_pill.add_theme_stylebox_override("panel", normal)
	_title_lbl.add_theme_font_size_override("font_size", int(round(32.0 * s)))

	_time_pill.custom_minimum_size = Vector2(0, pill_h)
	_time_pill.add_theme_stylebox_override("panel", normal)
	_time_icon.custom_minimum_size = Vector2(int(round(40.0 * s)), int(round(40.0 * s)))
	_time_lbl.add_theme_font_size_override("font_size", int(round(30.0 * s)))
	(_time_pill.get_child(0) as HBoxContainer).add_theme_constant_override("separation", int(round(10.0 * s)))


func _place_tackle_button() -> void:
	_tackle_btn.visible = not is_instance_valid(_tackle_menu) and _fishing.can_edit()
	var pad := Vector2(26. * _ui_scale(), maxf(34. * _ui_scale(),size.y*.028))
	_tackle_btn.position = pad + Vector2(0,102.*_ui_scale()) if _fishing.visible else size - _tackle_btn.size - pad


func _apply_texts() -> void:
	_back_btn.text = "← Карта" if Loc.language == "uk" else "← Map"
	_title_lbl.text = Loc.tr_key(_title_key)
	_tackle_btn.text = Loc.tr_key("my_tackle")


@abstract
func _apply_visual_settings() -> void


func _setup_fade_overlay() -> void:
	_fade_overlay = ColorRect.new()
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color = Color(0.02, 0.03, 0.05, 1.0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_overlay)


func _fade_in() -> void:
	var tw := create_tween()
	tw.tween_property(_fade_overlay, "color:a", 0.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _fade_overlay.visible = false)


func _return_to_map() -> void:
	if _transitioning:
		return
	_transitioning = true
	_fade_overlay.visible = true
	var tw := create_tween()
	tw.tween_property(_fade_overlay, "color:a", 1.0, 0.30)
	tw.tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/game.tscn")
	)


# ---------------------------------------------------------------------------
# Automated live preview frame-capture via CLI args (--capture-dir=...)
# ---------------------------------------------------------------------------
func _handle_cli_capture_if_requested() -> void:
	var out_dir := ""
	var total_frames := 150
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			out_dir = arg.trim_prefix("--capture-dir=")
		elif arg.begins_with("--capture-frames="):
			total_frames = int(arg.trim_prefix("--capture-frames="))
	if out_dir.is_empty():
		return
	Loc.language = "uk"
	_apply_texts()
	_fade_overlay.visible = false
	_fade_overlay.color.a = 0.0
	for _w in range(3):
		await get_tree().process_frame
	for i in range(total_frames):
		await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/frame_%04d.png" % [out_dir, i])
	get_tree().quit(0)
