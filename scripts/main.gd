extends Control

const TEX_START_PLAQUE: Texture2D = preload("res://assets/ui/btn_start.png")
const TEX_ICON_MASTERS: Texture2D = preload("res://assets/ui/icon_masters.png")
const TEX_ICON_OPTIONS: Texture2D = preload("res://assets/ui/icon_options.png")

## Smart focal anchor for adaptive cover across any phone or tablet aspect ratio:
## biased slightly right (0.64) so tall phones keep the boat, campfire & lantern inside frame.
const BG_FOCAL := Vector2(0.64, 0.52)

@onready var lake_backdrop: TextureRect = $LakeBackdrop

var _ui_font: Font
var _bold_font: Font
var _shadow_tex: ImageTexture
var _slider_grabber_tex: ImageTexture

var _ambient_layer: AmbientLayer
var _logo := preload("res://scripts/title_logo.gd").new()
var _logo_float: Tween
var _menu_col: VBoxContainer
var _start_wrap: Control
var _start_btn: TextureButton
var _start_lbl: Label
var _icons_row: HBoxContainer
var _masters_wrap: Control
var _options_wrap: Control
var _masters_icon_box: Control
var _options_icon_box: Control
var _masters_btn: TextureButton
var _options_btn: TextureButton
var _masters_lbl: Label
var _options_lbl: Label
var _masters_wobble_tween: Tween
var _options_spin_tween: Tween
var _options_target_rot: float = 0.0

var _fade_overlay: ColorRect
var _sheet_scrim: ColorRect
var _sheet_container: PanelContainer
var _sheet_scroll: ScrollContainer
var _sheet_title: Label
var _sheet_close_btn: Button
var _sheet_body: VBoxContainer
var _sheet_visible: bool = false
var _sheet_animating: bool = false
var _sheet_tween: Tween
var _current_sheet_kind: String = ""

var _transitioning: bool = false


func _ready() -> void:
	Soundscape.enter("camp")
	_ui_font = UITheme.create_ui_font()
	_bold_font = UITheme.create_bold_font()
	_shadow_tex = _create_soft_shadow_texture(32)

	# Switch backdrop to explicit top-left focal-point cover (GROW_DIRECTION_END avoids half-size shift!)
	lake_backdrop.set_anchors_preset(Control.PRESET_TOP_LEFT)
	lake_backdrop.grow_horizontal = Control.GROW_DIRECTION_END
	lake_backdrop.grow_vertical = Control.GROW_DIRECTION_END
	lake_backdrop.stretch_mode = TextureRect.STRETCH_SCALE

	_ambient_layer = AmbientLayer.new()
	_ambient_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ambient_layer.bg_rect_provider = _get_covered_bg_rect
	add_child(_ambient_layer)

	_setup_subtle_bottom_shade()
	add_child(_logo)
	_setup_start_screen_ui()
	_setup_modal_sheet()
	_setup_fade_overlay()

	Loc.language_changed.connect(_on_language_changed)
	Loc.settings_changed.connect(_apply_saved_visual_settings)
	_apply_saved_visual_settings()
	_apply_localized_texts()

	resized.connect(_on_viewport_resized)
	_on_viewport_resized()
	_play_entrance_animation()


## Proportional UI scale factor: 1.0 at 1080px width, scales smoothly across phones & tablets.
func _ui_scale() -> float:
	var ref_w := minf(size.x, size.y * 0.62)
	return clampf(ref_w / 1080.0, 0.55, 1.85)


func _get_covered_bg_rect() -> Rect2:
	var vp := size
	var tex := lake_backdrop.texture
	if tex == null or vp.x <= 0.0 or vp.y <= 0.0:
		return Rect2(Vector2.ZERO, vp)
	var tex_size := tex.get_size()
	var scale_factor := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
	var drawn_size := tex_size * scale_factor
	# Focal-biased cover: keeps boat, campfire & lantern naturally framed on tall phones & tablets
	var offset := Vector2(
		(vp.x - drawn_size.x) * BG_FOCAL.x,
		(vp.y - drawn_size.y) * BG_FOCAL.y
	)
	return Rect2(offset, drawn_size)


func _on_viewport_resized() -> void:
	var bg_rect := _get_covered_bg_rect()
	lake_backdrop.offset_left = bg_rect.position.x
	lake_backdrop.offset_top = bg_rect.position.y
	lake_backdrop.offset_right = bg_rect.position.x + bg_rect.size.x
	lake_backdrop.offset_bottom = bg_rect.position.y + bg_rect.size.y

	var s := _ui_scale()

	# Both supplied logos have the same transparent padding and visual centre.
	var width := minf(size.x * 1.075, size.y * .57)
	_logo.size = Vector2(width,width * 9. / 16.)
	_logo.pivot_offset = _logo.size * .5
	_logo.position = Vector2(size.x*.5+width*.0085,size.y*.236) - _logo.pivot_offset

	# Keep the Start plaque at the exact neat, compact proportion (~60% of phone width)
	var tex_sz := TEX_START_PLAQUE.get_size()
	var aspect := tex_sz.y / maxf(tex_sz.x, 1.0)
	var plaque_w := clampf(minf(size.x * 0.60, size.y * 0.36), 340.0, 960.0)
	var plaque_h := plaque_w * aspect
	if _start_wrap and _start_btn:
		_start_wrap.custom_minimum_size = Vector2(plaque_w, plaque_h)
		_start_btn.pivot_offset = Vector2(plaque_w, plaque_h) * 0.5
	if _start_lbl:
		_start_lbl.add_theme_font_size_override("font_size", int(round(40.0 * s)))

	# Masters & Options icons scaled proportionally beneath the Start plaque
	var icon_sz := clampf(172.0 * s, 110.0, 280.0)
	if _masters_icon_box:
		_masters_icon_box.custom_minimum_size = Vector2(icon_sz, icon_sz)
	if _options_icon_box:
		_options_icon_box.custom_minimum_size = Vector2(icon_sz, icon_sz)
	if _masters_lbl:
		_masters_lbl.add_theme_font_size_override("font_size", int(round(27.0 * s)))
	if _options_lbl:
		_options_lbl.add_theme_font_size_override("font_size", int(round(27.0 * s)))
	if _icons_row:
		_icons_row.add_theme_constant_override("separation", int(round(92.0 * s)))

	if _sheet_title:
		_sheet_title.add_theme_font_size_override("font_size", int(round(48.0 * s)))
	if _sheet_close_btn:
		var csz := int(round(88.0 * s))
		_sheet_close_btn.custom_minimum_size = Vector2(csz, csz)
		_sheet_close_btn.add_theme_font_size_override("font_size", int(round(36.0 * s)))

	if _sheet_container:
		_layout_sheet(_sheet_visible)


func _get_sheet_rect(is_open: bool) -> Rect2:
	# Wide sheet across 94% of phone width (leaving a sleek 3% margin on each edge),
	# capped cleanly on wide portrait tablets so it stays balanced.
	var max_w := minf(size.x * 0.94, size.y * 0.62)
	var sheet_w := maxf(max_w, 360.0)
	var sheet_h := clampf(size.y * 0.64, 620.0, size.y * 0.78)
	var x := (size.x - sheet_w) * 0.5
	var y := (size.y - sheet_h) if is_open else (size.y + 40.0)
	return Rect2(Vector2(x, y), Vector2(sheet_w, sheet_h))


func _layout_sheet(is_open: bool) -> void:
	if not _sheet_container:
		return
	var s := _ui_scale()
	var r := _get_sheet_rect(is_open)
	_sheet_container.custom_minimum_size = r.size
	_sheet_container.size = r.size
	_sheet_container.position = r.position
	if _sheet_scroll:
		_sheet_scroll.custom_minimum_size.y = maxf(260.0, r.size.y - 190.0 * s)


func _apply_saved_visual_settings() -> void:
	var v: bool = Loc.visual_effects_enabled
	if lake_backdrop.material is ShaderMaterial:
		var sm := lake_backdrop.material as ShaderMaterial
		sm.set_shader_parameter("water_strength", 0.0014 if v else 0.0)
		sm.set_shader_parameter("fire_flicker_strength", 0.24 if v else 0.0)
		sm.set_shader_parameter("lantern_glow_strength", 0.12 if v else 0.0)
		sm.set_shader_parameter("mist_strength", 0.46 if v else 0.0)
	if _ambient_layer:
		_ambient_layer.visible = v
	_logo.animate(v)
	if _logo_float:
		if v: _logo_float.play()
		else:
			_logo_float.pause()
			_logo.rotation = 0.
			_logo.position.y = size.y*.236 - _logo.pivot_offset.y


func _apply_localized_texts() -> void:
	var lang := "uk" if Loc.language == "uk" else "en"
	_logo.texture = load("res://assets/ui/title_%s.png" % lang)
	if _start_lbl:
		_start_lbl.text = Loc.tr_key("btn_start")
	if _masters_lbl:
		_masters_lbl.text = Loc.tr_key("btn_masters")
	if _options_lbl:
		_options_lbl.text = Loc.tr_key("btn_options")


func _on_language_changed(_lang: String) -> void:
	_apply_localized_texts()
	if _sheet_visible and not _current_sheet_kind.is_empty():
		_populate_sheet(_current_sheet_kind)


func _create_soft_shadow_texture(tex_size: int) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var half := float(tex_size - 1) * 0.5
	for y in range(tex_size):
		for x in range(tex_size):
			var d := Vector2(x - half, y - half).length() / half
			if d >= 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				var a := exp(-d * d * 4.0) * (1.0 - smoothstep(0.65, 1.0, d))
				img.set_pixel(x, y, Color(0.02, 0.015, 0.01, a))
	return ImageTexture.create_from_image(img)


func _create_slider_grabber_texture(diam: int) -> ImageTexture:
	var img := Image.create(diam, diam, false, Image.FORMAT_RGBA8)
	var half := float(diam - 1) * 0.5
	for y in range(diam):
		for x in range(diam):
			var d := Vector2(x - half, y - half).length() / half
			if d > 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			elif d > 0.84:
				var aa := clampf((1.0 - d) / 0.16, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.28, 0.16, 0.06, aa))
			else:
				var shade := 1.0 - d * 0.25
				img.set_pixel(x, y, Color(1.0 * shade, 0.78 * shade, 0.36 * shade, 1.0))
	return ImageTexture.create_from_image(img)


func _setup_subtle_bottom_shade() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.02, 0.02, 0.04, 0.0),
		Color(0.02, 0.02, 0.04, 0.50),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)

	var shade := TextureRect.new()
	shade.texture = tex
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_left = 0.0
	shade.anchor_right = 1.0
	shade.anchor_top = 0.70
	shade.anchor_bottom = 1.0
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)


# ---------------------------------------------------------------------------
# Start Screen UI
# ---------------------------------------------------------------------------
func _setup_start_screen_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 96)
	add_child(margin)

	var bottom_align := VBoxContainer.new()
	bottom_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_align.alignment = BoxContainer.ALIGNMENT_END
	margin.add_child(bottom_align)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_align.add_child(center)

	_menu_col = VBoxContainer.new()
	_menu_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_col.add_theme_constant_override("separation", 24)
	center.add_child(_menu_col)

	# --- 1. START PLAQUE ---
	var start_center := CenterContainer.new()
	start_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_col.add_child(start_center)

	_start_wrap = Control.new()
	_start_wrap.custom_minimum_size = Vector2(860, 286)
	_start_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_center.add_child(_start_wrap)

	var plaque_shadow := TextureRect.new()
	plaque_shadow.texture = _shadow_tex
	plaque_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque_shadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	plaque_shadow.offset_left = -22
	plaque_shadow.offset_right = 22
	plaque_shadow.offset_top = 18
	plaque_shadow.offset_bottom = 28
	plaque_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque_shadow.modulate = Color(1.0, 1.0, 1.0, 0.72)
	_start_wrap.add_child(plaque_shadow)

	_start_btn = TextureButton.new()
	_start_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_btn.texture_normal = TEX_START_PLAQUE
	_start_btn.ignore_texture_size = true
	_start_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_start_btn.resized.connect(func(): _start_btn.pivot_offset = _start_btn.size * 0.5)
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_start_wrap.add_child(_start_btn)

	_start_lbl = Label.new()
	_start_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_start_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_lbl.add_theme_font_override("font", _bold_font)
	_start_lbl.add_theme_font_size_override("font_size", 52)
	_start_lbl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.76, 1.0))
	_start_lbl.add_theme_color_override("font_outline_color", Color(0.20, 0.10, 0.04, 0.95))
	_start_lbl.add_theme_constant_override("outline_size", 8)
	_start_lbl.add_theme_color_override("font_shadow_color", Color(0.08, 0.04, 0.01, 0.85))
	_start_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_start_lbl.add_theme_constant_override("shadow_offset_y", 5)
	_start_btn.add_child(_start_lbl)

	_wire_tactile_button(_start_btn, 1.045, 0.955, 0.0)
	_start_btn.pressed.connect(_on_start_pressed)

	# --- 2. BOTTOM ICON ROW (Masters + Options) ---
	var icons_center := CenterContainer.new()
	icons_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_col.add_child(icons_center)

	_icons_row = HBoxContainer.new()
	_icons_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_icons_row.add_theme_constant_override("separation", 120)
	icons_center.add_child(_icons_row)

	var masters_pair := _create_icon_tile(TEX_ICON_MASTERS, func(): _open_sheet("masters"))
	_masters_wrap = masters_pair["wrap"]
	_masters_icon_box = masters_pair["icon_box"]
	_masters_btn = masters_pair["btn"]
	_masters_lbl = masters_pair["lbl"]
	_wire_masters_animation(_masters_btn)
	_icons_row.add_child(_masters_wrap)

	var options_pair := _create_icon_tile(TEX_ICON_OPTIONS, func(): _open_sheet("options"))
	_options_wrap = options_pair["wrap"]
	_options_icon_box = options_pair["icon_box"]
	_options_btn = options_pair["btn"]
	_options_lbl = options_pair["lbl"]
	_wire_options_animation(_options_btn)
	_icons_row.add_child(_options_wrap)


func _create_icon_tile(icon_tex: Texture2D, on_click: Callable) -> Dictionary:
	var wrap := VBoxContainer.new()
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	wrap.add_theme_constant_override("separation", 10)

	var icon_box := Control.new()
	var icon_sz := 220.0
	icon_box.custom_minimum_size = Vector2(icon_sz, icon_sz)
	icon_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.add_child(icon_box)

	var shadow := TextureRect.new()
	shadow.texture = _shadow_tex
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	shadow.offset_left = -22
	shadow.offset_right = 22
	shadow.offset_top = -6
	shadow.offset_bottom = 26
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.modulate = Color(1.0, 1.0, 1.0, 0.78)
	icon_box.add_child(shadow)

	var btn := TextureButton.new()
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.texture_normal = icon_tex
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.pivot_offset = Vector2(icon_sz, icon_sz) * 0.5
	btn.resized.connect(func(): btn.pivot_offset = btn.size * 0.5)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	icon_box.add_child(btn)

	btn.pressed.connect(on_click)

	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", _bold_font)
	lbl.add_theme_font_size_override("font_size", 34)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.80, 0.98))
	lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.03, 0.95))
	lbl.add_theme_constant_override("outline_size", 7)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	wrap.add_child(lbl)

	return {"wrap": wrap, "icon_box": icon_box, "btn": btn, "lbl": lbl}


func _wire_masters_animation(btn: TextureButton) -> void:
	_wire_tactile_button(btn, 1.08, 0.91, 0.0)
	btn.mouse_entered.connect(func():
		btn.pivot_offset = btn.size * 0.5
		if _masters_wobble_tween and _masters_wobble_tween.is_valid():
			_masters_wobble_tween.kill()
		btn.rotation_degrees = 0.0
		_masters_wobble_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_masters_wobble_tween.tween_property(btn, "rotation_degrees", 12.0, 0.11)
		_masters_wobble_tween.tween_property(btn, "rotation_degrees", -10.0, 0.14)
		_masters_wobble_tween.tween_property(btn, "rotation_degrees", 5.0, 0.11)
		_masters_wobble_tween.tween_property(btn, "rotation_degrees", -2.0, 0.09)
		_masters_wobble_tween.tween_property(btn, "rotation_degrees", 0.0, 0.08)
	)
	btn.mouse_exited.connect(func():
		if _masters_wobble_tween and _masters_wobble_tween.is_valid():
			_masters_wobble_tween.kill()
		_masters_wobble_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_masters_wobble_tween.tween_property(btn, "rotation_degrees", 0.0, 0.18)
	)


func _wire_options_animation(btn: TextureButton) -> void:
	_wire_tactile_button(btn, 1.08, 0.91, 0.0)
	btn.mouse_entered.connect(func():
		btn.pivot_offset = btn.size * 0.5
		if _options_spin_tween and _options_spin_tween.is_valid():
			_options_spin_tween.kill()
		_options_target_rot = fmod(_options_target_rot + 90.0, 3600.0)
		_options_spin_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_options_spin_tween.tween_property(btn, "rotation_degrees", _options_target_rot, 0.42)
	)


func _wire_tactile_button(btn: TextureButton, hover_scale: float, press_scale: float, hover_rot_deg: float) -> void:
	btn.mouse_entered.connect(func():
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(hover_scale, hover_scale), 0.22)
		tw.tween_property(btn, "modulate", Color(1.10, 1.06, 1.00, 1.0), 0.18)
		if absf(hover_rot_deg) > 0.01:
			tw.tween_property(btn, "rotation_degrees", hover_rot_deg, 0.28)
	)
	btn.mouse_exited.connect(func():
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.22)
		tw.tween_property(btn, "modulate", Color.WHITE, 0.18)
		if absf(hover_rot_deg) > 0.01:
			tw.tween_property(btn, "rotation_degrees", 0.0, 0.28)
	)
	btn.button_down.connect(func():
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(press_scale, press_scale), 0.08)
		tw.tween_property(btn, "modulate", Color(0.92, 0.88, 0.84, 1.0), 0.08)
	)
	btn.button_up.connect(func():
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.18)
		tw.tween_property(btn, "modulate", Color.WHITE, 0.14)
	)


func _play_entrance_animation() -> void:
	# Wait 2 frames so initial GPU pipeline warm-up finishes before tweening (zero launch stutter)
	await get_tree().process_frame
	await get_tree().process_frame

	if Loc.visual_effects_enabled:
		_logo.scale = Vector2.ONE * .87
		_logo.rotation = -.032
		_logo.position.y += _logo.size.y * .17
		var intro := create_tween().set_parallel(true)
		intro.tween_property(_logo,"modulate:a",1.,.38).set_trans(Tween.TRANS_SINE)
		intro.tween_property(_logo,"scale",Vector2.ONE,.83).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		intro.tween_property(_logo,"position:y",size.y*.236-_logo.pivot_offset.y,.87).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		intro.tween_property(_logo,"rotation",0.,.86).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		intro.finished.connect(_start_logo_float)
	else:
		_logo.modulate.a = 1.
		_start_logo_float()

	var start_y := _start_wrap.position.y
	var masters_y := _masters_wrap.position.y
	var options_y := _options_wrap.position.y

	_start_wrap.modulate.a = 0.0
	_start_wrap.position.y = start_y + 180.0
	_start_btn.scale = Vector2(0.90, 0.90)

	_masters_wrap.modulate.a = 0.0
	_masters_wrap.position.y = masters_y + 120.0

	_options_wrap.modulate.a = 0.0
	_options_wrap.position.y = options_y + 120.0

	var tw := create_tween().set_parallel(true)
	tw.tween_property(_start_wrap, "modulate:a", 1.0, 0.65).set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_start_wrap, "position:y", start_y, 0.85).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_start_btn, "scale", Vector2.ONE, 0.80).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tw.tween_property(_masters_wrap, "modulate:a", 1.0, 0.55).set_delay(0.56).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_masters_wrap, "position:y", masters_y, 0.72).set_delay(0.56).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tw.tween_property(_options_wrap, "modulate:a", 1.0, 0.55).set_delay(0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_options_wrap, "position:y", options_y, 0.72).set_delay(0.68).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _start_logo_float() -> void:
	_logo_float = create_tween().set_loops()
	_logo_float.tween_method(_float_title,0.,TAU,5.6)
	if not Loc.visual_effects_enabled: _logo_float.pause()


func _float_title(phase: float) -> void:
	_logo.position.y = size.y*.236 - _logo.pivot_offset.y - sin(phase)*_logo.size.y*.014
	_logo.rotation = .009*sin(phase)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or _transitioning or _sheet_animating:
		return
	if _sheet_visible:
		_close_sheet()
	else:
		Loc.request_exit()


func _unhandled_input(event: InputEvent) -> void:
	if _sheet_visible and event.is_action_pressed("ui_cancel"):
		_close_sheet()
		get_viewport().set_input_as_handled()


func _on_start_pressed() -> void:
	if _transitioning or _sheet_visible:
		return
	_transitioning = true
	_fade_overlay.visible = true
	var tw := create_tween()
	tw.tween_property(_fade_overlay, "color:a", 1.0, 0.38)
	tw.tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/game.tscn")
	)


# ---------------------------------------------------------------------------
# Resolution-Independent Warm Wood & Gold Modal Sheets (slide up from bottom)
# ---------------------------------------------------------------------------
func _setup_modal_sheet() -> void:
	_sheet_scrim = ColorRect.new()
	_sheet_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet_scrim.color = Color(0.01, 0.015, 0.025, 0.0)
	_sheet_scrim.visible = false
	_sheet_scrim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_close_sheet()
	)
	add_child(_sheet_scrim)

	_sheet_container = PanelContainer.new()
	_sheet_container.add_theme_stylebox_override("panel", UITheme.make_sheet_style())
	_sheet_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet_scrim.add_child(_sheet_container)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 30)
	_sheet_container.add_child(inner)

	var pill_center := CenterContainer.new()
	inner.add_child(pill_center)
	var pill := ColorRect.new()
	pill.custom_minimum_size = Vector2(150, 12)
	pill.color = Color(0.92, 0.76, 0.48, 0.52)
	pill_center.add_child(pill)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 20)
	inner.add_child(hdr)
	_sheet_title = _make_label("", 60, UITheme.COL_TEXT_GOLD, true)
	_sheet_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr.add_child(_sheet_title)

	_sheet_close_btn = Button.new()
	_sheet_close_btn.text = "✕"
	_sheet_close_btn.custom_minimum_size = Vector2(116, 116)
	_sheet_close_btn.add_theme_font_override("font", _bold_font)
	_sheet_close_btn.add_theme_font_size_override("font_size", 46)
	UITheme.style_glass_button(_sheet_close_btn, 28, 0, 0)
	_sheet_close_btn.pressed.connect(_close_sheet)
	hdr.add_child(_sheet_close_btn)

	_sheet_scroll = preload("res://scripts/menu_scroll.gd").new()
	_sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(_sheet_scroll)

	_sheet_body = VBoxContainer.new()
	_sheet_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_body.add_theme_constant_override("separation", 26)
	_sheet_scroll.add_child(_sheet_body)


func _open_sheet(kind: String) -> void:
	if _transitioning or _sheet_animating:
		return
	if _sheet_tween and _sheet_tween.is_valid():
		_sheet_tween.kill()

	_current_sheet_kind = kind
	_populate_sheet(kind)

	var s := _ui_scale()
	var r_closed := _get_sheet_rect(false)
	var r_open := _get_sheet_rect(true)
	_sheet_container.custom_minimum_size = r_open.size
	_sheet_container.size = r_open.size
	_sheet_container.position = r_closed.position
	if _sheet_scroll:
		_sheet_scroll.custom_minimum_size.y = maxf(260.0, r_open.size.y - 190.0 * s)

	_sheet_scrim.color = Color(0.01, 0.015, 0.025, 0.0)
	_sheet_scrim.visible = true
	_sheet_visible = true
	_sheet_animating = true

	_sheet_tween = create_tween().set_parallel(true)
	_sheet_tween.tween_property(_sheet_scrim, "color:a", 0.65, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sheet_tween.tween_property(_sheet_container, "position:y", r_open.position.y, 0.34).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_sheet_tween.finished.connect(func(): _sheet_animating = false)


func _populate_sheet(kind: String) -> void:
	var s := _ui_scale()
	_sheet_body.add_theme_constant_override("separation", int(round(20.0 * s)))
	for c in _sheet_body.get_children():
		c.queue_free()

	if kind == "masters":
		_sheet_title.text = Loc.tr_key("sheet_masters_title")
		var start := Loc.Economy.threshold(Loc.level)
		var needed := Loc.Economy.threshold(Loc.level+1)-start
		var level := ("Рівень " if Loc.language=="uk" else "Level ") + str(Loc.level)
		_add_sheet_card(level, "%d / %d XP" % [Loc.xp-start,needed], "+" + Loc.gold_text(Loc.Economy.level_bonus(Loc.level+1)))
		_add_sheet_card(Loc.tr_key("ach_first_title"), Loc.tr_key("ach_first_desc"), "%d / 1" % mini(1,Loc.catches))
		_add_sheet_card(Loc.tr_key("ach_night_title"), Loc.tr_key("ach_night_desc"), "%d / 10" % mini(10,Loc.night_catches))
		_add_sheet_card(Loc.tr_key("ach_trophy_title"), Loc.tr_key("ach_trophy_desc"), "%d / 1" % mini(1,Loc.trophies))
		_add_sheet_card(Loc.tr_key("ach_master_title"), Loc.tr_key("ach_master_desc"), "%d / 3" % Loc.secrets.size())
	elif kind == "options":
		_sheet_title.text = Loc.tr_key("sheet_options_title")
		_add_language_selector_row()
		_add_slider_row(Loc.tr_key("opt_music"), Loc.music_volume, func(v: float):
			Loc.music_volume = v
			Loc.save_settings()
		)
		_add_slider_row(Loc.tr_key("opt_ambience"), Loc.ambience_volume, func(v: float):
			Loc.ambience_volume = v
			Loc.save_settings()
		)
		_add_slider_row(Loc.tr_key("opt_sfx"), Loc.sfx_volume, func(v: float):
			Loc.sfx_volume = v
			Loc.save_settings()
		)
		_add_toggle_row(
			Loc.tr_key("opt_visual_effects"),
			Loc.tr_key("opt_visual_effects_desc"),
			Loc.visual_effects_enabled,
			func(v: bool):
				Loc.visual_effects_enabled = v
				Loc.save_settings()
		)
		_add_toggle_row(
			Loc.tr_key("opt_left_handed"),
			Loc.tr_key("opt_left_handed_desc"),
			Loc.left_handed,
			Loc.set_left_handed
		)
		_add_toggle_row(
			Loc.tr_key("opt_float_lens"),
			Loc.tr_key("opt_float_lens_desc"),
			Loc.float_lens_enabled,
			Loc.set_float_lens_enabled
		)
		if OS.is_debug_build():
			var tools := preload("res://scripts/debug_settings.gd").new()
			_add_toggle_row(Loc.tr_key("debug_title"), Loc.tr_key("debug_desc"), Loc.debug_enabled, tools.toggle)
			_sheet_body.add_child(tools)
			tools.setup(s, _bold_font)
		_sheet_body.add_child(UITheme.cast_credit())


func _close_sheet() -> void:
	if not _sheet_visible or _sheet_animating:
		return
	if _sheet_tween and _sheet_tween.is_valid():
		_sheet_tween.kill()

	_sheet_animating = true
	var r_closed := _get_sheet_rect(false)
	_sheet_tween = create_tween().set_parallel(true)
	_sheet_tween.tween_property(_sheet_scrim, "color:a", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_sheet_tween.tween_property(_sheet_container, "position:y", r_closed.position.y, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_sheet_tween.finished.connect(func():
		_sheet_visible = false
		_sheet_animating = false
		_current_sheet_kind = ""
		_sheet_scrim.visible = false
	)


func _add_language_selector_row() -> void:
	var s := _ui_scale()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_CARD, UITheme.COL_BORDER_GOLD, int(24 * s), 2, int(26 * s), int(22 * s)))
	_sheet_body.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(16 * s))
	card.add_child(col)

	col.add_child(_make_label(Loc.tr_key("opt_language"), int(38 * s), UITheme.COL_TEXT_GOLD, true))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(16 * s))
	col.add_child(row)

	var btn_uk := _make_lang_button("Українська", Loc.language == "uk")
	btn_uk.pressed.connect(func(): Loc.set_language("uk"))
	row.add_child(btn_uk)

	var btn_en := _make_lang_button("English", Loc.language == "en")
	btn_en.pressed.connect(func(): Loc.set_language("en"))
	row.add_child(btn_en)


func _make_lang_button(title: String, active: bool) -> Button:
	var s := _ui_scale()
	var btn := Button.new()
	btn.text = title
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, int(96 * s))
	btn.add_theme_font_override("font", _bold_font)
	btn.add_theme_font_size_override("font_size", int(35 * s))
	if active:
		var sb := UITheme.make_panel_style(UITheme.COL_AMBER, Color(1.0, 0.90, 0.65, 0.92), int(20 * s), 2, int(18 * s), int(12 * s))
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
		btn.add_theme_color_override("font_color", UITheme.COL_TEXT_DARK)
		btn.add_theme_color_override("font_hover_color", UITheme.COL_TEXT_DARK)
		btn.add_theme_color_override("font_pressed_color", UITheme.COL_TEXT_DARK)
	else:
		UITheme.style_glass_button(btn, int(20 * s), int(18 * s), int(12 * s))
	return btn


func _setup_fade_overlay() -> void:
	_fade_overlay = ColorRect.new()
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color = Color(0.02, 0.02, 0.04, 0.0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_overlay.visible = false
	add_child(_fade_overlay)


func _make_label(txt: String, font_sz: int, col: Color, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", _bold_font if bold else _ui_font)
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	return l


func _add_sheet_card(title: String, desc: String, progress: String) -> void:
	var s := _ui_scale()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_CARD, UITheme.COL_BORDER_SUBTLE, int(24 * s), 1, int(26 * s), int(22 * s)))
	_sheet_body.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(18 * s))
	card.add_child(row)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", int(6 * s))
	row.add_child(col)
	var title_lbl := _make_label(title, int(38 * s), UITheme.COL_TEXT_MAIN, true)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title_lbl)
	var desc_lbl := _make_label(desc, int(29 * s), UITheme.COL_TEXT_MUTED, false)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc_lbl)

	var badge := _make_label(progress, int(36 * s), UITheme.COL_TEXT_GOLD, true)
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(badge)


func _add_toggle_row(label_text: String, desc_text: String, initial: bool, on_toggle: Callable) -> void:
	var s := _ui_scale()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_CARD, UITheme.COL_BORDER_SUBTLE, int(24 * s), 1, int(26 * s), int(22 * s)))
	_sheet_body.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(18 * s))
	card.add_child(row)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", int(5 * s))
	row.add_child(text_col)

	var lbl := _make_label(label_text, int(38 * s), UITheme.COL_TEXT_MAIN, true)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(lbl)

	if not desc_text.is_empty():
		var desc := _make_label(desc_text, int(27 * s), UITheme.COL_TEXT_MUTED, false)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_col.add_child(desc)

	var btn := Button.new()
	btn.toggle_mode = true
	btn.button_pressed = initial
	btn.custom_minimum_size = Vector2(int(186 * s), int(82 * s))
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_override("font", _bold_font)
	btn.add_theme_font_size_override("font_size", int(30 * s))
	_style_pill_toggle(btn, initial)
	btn.toggled.connect(func(v: bool):
		_style_pill_toggle(btn, v)
		on_toggle.call(v)
	)
	row.add_child(btn)


func _style_pill_toggle(btn: Button, is_on: bool) -> void:
	var s := _ui_scale()
	btn.text = Loc.tr_key("state_on") if is_on else Loc.tr_key("state_off")
	if is_on:
		var sb := UITheme.make_panel_style(UITheme.COL_AMBER, Color(1.0, 0.90, 0.65, 0.90), int(22 * s), 2, int(16 * s), int(10 * s))
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
		btn.add_theme_color_override("font_color", UITheme.COL_TEXT_DARK)
		btn.add_theme_color_override("font_hover_color", UITheme.COL_TEXT_DARK)
		btn.add_theme_color_override("font_pressed_color", UITheme.COL_TEXT_DARK)
	else:
		UITheme.style_glass_button(btn, int(22 * s), int(16 * s), int(10 * s))


func _add_slider_row(label_text: String, initial: float, on_change: Callable) -> void:
	var s := _ui_scale()
	if _slider_grabber_tex == null:
		_slider_grabber_tex = _create_slider_grabber_texture(int(clampf(round(52.0 * s), 36.0, 72.0)))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_CARD, UITheme.COL_BORDER_SUBTLE, int(24 * s), 1, int(26 * s), int(22 * s)))
	_sheet_body.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(18 * s))
	card.add_child(col)

	var hdr := HBoxContainer.new()
	col.add_child(hdr)
	var lbl := _make_label(label_text, int(37 * s), UITheme.COL_TEXT_MAIN, true)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(lbl)
	var val_lbl := _make_label("%d%%" % int(initial), int(36 * s), UITheme.COL_TEXT_GOLD, true)
	hdr.add_child(val_lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = initial
	slider.custom_minimum_size = Vector2(0, int(68 * s))

	var track_m := int(round(11.0 * s))
	var track_bg := StyleBoxFlat.new()
	track_bg.bg_color = Color(0.05, 0.035, 0.025, 0.92)
	track_bg.set_corner_radius_all(track_m)
	track_bg.content_margin_top = track_m
	track_bg.content_margin_bottom = track_m

	var track_fill := StyleBoxFlat.new()
	track_fill.bg_color = UITheme.COL_AMBER
	track_fill.set_corner_radius_all(track_m)
	track_fill.content_margin_top = track_m
	track_fill.content_margin_bottom = track_m

	slider.add_theme_stylebox_override("slider", track_bg)
	slider.add_theme_stylebox_override("grabber_area", track_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", track_fill)
	slider.add_theme_icon_override("grabber", _slider_grabber_tex)
	slider.add_theme_icon_override("grabber_highlight", _slider_grabber_tex)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%d%%" % int(v)
		on_change.call(v)
	)
	col.add_child(slider)
