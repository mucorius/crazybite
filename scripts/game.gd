extends Control

# ---------------------------------------------------------------------------
# Assets
# ---------------------------------------------------------------------------
const TEX_EUROPE_MAP: Texture2D = preload("res://assets/map/europe_map.png")
const TEX_EUROPE_DETAIL: Texture2D = preload("res://assets/map/europe_detail.png")
const TEX_COMPASS_ROSE: Texture2D = preload("res://assets/ui/map/atlas_compass.svg")

const TEX_ICON_GOLD: Texture2D = preload("res://assets/ui/map/icon_gold.png")
const TEX_ICON_PEARL: Texture2D = preload("res://assets/ui/map/icon_pearl.png")
const TEX_ICON_LOCK: Texture2D = preload("res://assets/ui/map/icon_lock.png")
const TEX_ICON_PIN: Texture2D = preload("res://assets/ui/map/fishing_pin.svg")

const TEX_NAV_MARKET: Texture2D = preload("res://assets/ui/map/nav_market.png")
const TEX_NAV_SHOP: Texture2D = preload("res://assets/ui/map/nav_shop.png")
const TEX_NAV_TACKLE: Texture2D = preload("res://assets/ui/map/nav_tackle.png")
const TEX_NAV_JOURNAL: Texture2D = preload("res://assets/ui/map/nav_journal.png")
const TEX_NAV_AWARDS: Texture2D = preload("res://assets/ui/map/nav_achievements.png")
const TEX_NAV_SETTINGS: Texture2D = preload("res://assets/ui/map/nav_settings.png")

const SHADER_ATMOSPHERE: Shader = preload("res://shaders/map_atmosphere.gdshader")

const ATLAS := preload("res://assets/map/map_regions.json")

# Palette matching the dark slate-navy & brushed antique gold map HUD
const HUD_BG := Color(0.082, 0.118, 0.152, 0.88)
const HUD_BG_STRONG := Color(0.072, 0.105, 0.138, 0.94)
const HUD_BG_HOVER := Color(0.13, 0.18, 0.23, 0.94)
const HUD_BORDER := Color(0.76, 0.64, 0.43, 0.68)
const HUD_BORDER_BRIGHT := Color(0.95, 0.79, 0.47, 0.92)
const HUD_TEXT := Color(0.96, 0.94, 0.89, 1.0)
const HUD_TEXT_MUTED := Color(0.76, 0.78, 0.79, 0.90)
const HUD_TEXT_GOLD := Color(0.97, 0.82, 0.50, 1.0)

# Geometry, masks and fishing coordinates are produced together by the atlas renderer.
var _countries: Dictionary = {}
var _detail_rect: Rect2

const UKRAINE_SPOTS: Array[Dictionary] = [
	{
		"id": "svitiaz",
		"name_key": "spot_svitiaz_name",
		"region_key": "spot_svitiaz_region",
		"desc_key": "spot_svitiaz_desc",
	},
	{
		"id": "tisza",
		"name_key": "spot_tisza_name",
		"region_key": "spot_tisza_region",
		"desc_key": "spot_tisza_desc",
	},
	{
		"id": "dnipro",
		"name_key": "spot_dnipro_name",
		"region_key": "spot_dnipro_region",
		"desc_key": "spot_dnipro_desc",
	},
]

# ---------------------------------------------------------------------------
# Runtime State
# ---------------------------------------------------------------------------
var _ui_font: Font
var _bold_font: Font
var _slider_grabber_tex: ImageTexture
var _pin_glow_tex: ImageTexture

var _map_view := Control.new()
var _map_stage: Control
var _map_canvas: Control
var _map_base: TextureRect
var _atlas_mat: ShaderMaterial
var _compass_rose: TextureRect

var _country_highlights: Dictionary = {}   # id -> TextureRect
var _country_mask_tex: Dictionary = {}     # id -> Texture2D
var _country_mask_img: Dictionary = {}     # id -> Image (for pixel-accurate hit testing)
var _country_markers: Dictionary = {}         # id -> Control
var _spot_markers: Dictionary = {}         # id -> Dictionary(root, btn, halo, label, pill)

# Camera state (UV focus + zoom multiplier over cover; overview starts closer & pans horizontally only!)
const OVERVIEW_ZOOM := 1.0
const OVERVIEW_LATITUDE_V := 0.5
var _overview_focus_uv := Vector2(0.52, OVERVIEW_LATITUDE_V)
var _camera_focus_uv := Vector2(0.52, OVERVIEW_LATITUDE_V)
var _camera_zoom: float = OVERVIEW_ZOOM
const PAN_DRAG := 7.5
const PAN_SMOOTHING := 19.0
const MOUSE_POINTER := -1
var _pointer_id := MOUSE_POINTER
var _last_pan_us := 0
var _pan_vel_u := 0.0
var _camera_tween: Tween
var _zoomed_country: String = ""           # Empty on the Europe overview
var _hovered_country: String = ""
var _dim_amount: float = 0.22
var _time_acc: float = 0.0

# Pointer / drag state
var _pointer_down: bool = false
var _pointer_start: Vector2 = Vector2.ZERO
var _pointer_last: Vector2 = Vector2.ZERO
var _pointer_dragged: bool = false

# HUD nodes
var _top_hud_margin: MarginContainer
var _top_row: HBoxContainer
var _gold_pill: PanelContainer
var _gold_icon: TextureRect
var _gold_lbl: Label
var _level_lbl: Label
var _level_pill: PanelContainer
var _pearl_pill: PanelContainer
var _pearl_icon: TextureRect
var _pearl_lbl: Label
var _settings_btn: Button
var _settings_icon: TextureRect

# Region pill & back button above bottom dock
var _region_bar: HBoxContainer
var _back_europe_btn: Button
var _region_pill: PanelContainer
var _region_lbl: Label

# Bottom navigation dock
var _bottom_dock_margin: MarginContainer
var _bottom_dock: PanelContainer
var _nav_items: Array[Dictionary] = []
var _award_count: Label

# Toast pill
var _toast_pill: PanelContainer
var _toast_lbl: Label
var _toast_tween: Tween

# Spot preview & Settings modal sheet
var _sheet_scrim: ColorRect
var _sheet_container: PanelContainer
var _sheet_scroll: ScrollContainer
var _sheet_title: Label
var _sheet_close_btn: Button
var _sheet_body: VBoxContainer
const TackleMenu := preload("res://scripts/tackle_menu.gd")
const JournalMenu := preload("res://scripts/journal_menu.gd")
const MapMenu := preload("res://scripts/map_menu.gd")
var _map_menu: MapMenu
var _sheet_visible: bool = false
var _sheet_animating: bool = false
var _sheet_tween: Tween
var _current_sheet_kind: String = ""
var _selected_spot_id: String = ""
var _displayed_level := 0

var _fade_overlay: ColorRect
var _transitioning: bool = false


func _ready() -> void:
	Soundscape.enter("map")
	_ui_font = UITheme.create_ui_font()
	_bold_font = UITheme.create_bold_font()
	_pin_glow_tex = _create_radial_glow(48)

	_load_country_resources()
	_map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_map_view)
	_setup_map_layers()
	_setup_top_hud()
	_setup_region_bar()
	_setup_bottom_dock()
	_setup_toast()
	_setup_modal_sheet()
	_setup_fade_overlay()

	Loc.language_changed.connect(_on_language_changed)
	Loc.settings_changed.connect(_apply_visual_settings)
	resized.connect(_on_viewport_resized)

	_apply_visual_settings()
	_apply_localized_texts()
	_on_viewport_resized()
	_apply_camera_transform()
	_fade_in()
	_handle_cli_screenshot_if_requested()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_cancel_pan()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_action()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_back_action()
		get_viewport().set_input_as_handled()


func _handle_back_action() -> void:
	if is_instance_valid(_map_menu):
		_map_menu.go_back()
	elif _sheet_visible:
		_close_sheet()
	elif not _zoomed_country.is_empty():
		_zoom_out_to_europe()
	else:
		_return_to_main_menu()


func _process(delta: float) -> void:
	# Keep the atlas visible through the fade, then cull it and stop its animation.
	if is_instance_valid(_map_menu) and _map_menu.modulate.a >= 1.0:
		_map_view.hide()
		set_process(false)
		return
	if _sheet_visible:
		return
	_time_acc += delta

	if not _pointer_down and _pan_vel_u != 0.0 and _zoomed_country.is_empty():
		# Integrate the decay analytically so a flick travels the same distance at 30–120 Hz.
		var decay := exp(-delta * PAN_DRAG)
		_pan_by(_pan_vel_u * (1.0 - decay) / PAN_DRAG)
		_pan_vel_u *= decay
		if absf(_pan_vel_u) < 0.0005:
			_pan_vel_u = 0.0

	# Smooth highlight ONLY when hovering or selecting/zooming a country (no permanent outline on overview!)
	var pulse := 0.5 + 0.5 * sin(_time_acc * 2.4)
	if _zoomed_country.is_empty():
		for cid in _countries:
			var hl: TextureRect = _country_highlights[cid]
			var target_a: float = 1.0 if _hovered_country == cid else 0.0
			if not is_equal_approx(hl.modulate.a, target_a):
				hl.modulate.a = lerpf(hl.modulate.a, target_a, minf(1.0, delta * 12.0))

		# Subtle dim around hovered country only
		var target_dim: float = 0.28 if not _hovered_country.is_empty() else 0.045
		if not is_equal_approx(_dim_amount, target_dim):
			_dim_amount = lerpf(_dim_amount, target_dim, minf(1.0, delta * 10.0))
			_atlas_mat.set_shader_parameter("dim_alpha", _dim_amount)
	else:
		for cid in _countries:
			var hl: TextureRect = _country_highlights[cid]
			var target_a: float = (0.94 + 0.06 * pulse) if cid == _zoomed_country else 0.0
			if not is_equal_approx(hl.modulate.a, target_a):
				hl.modulate.a = lerpf(hl.modulate.a, target_a, minf(1.0, delta * 8.0))
		if not is_equal_approx(_dim_amount, 0.42):
			_dim_amount = lerpf(_dim_amount, 0.42, minf(1.0, delta * 8.0))
			_atlas_mat.set_shader_parameter("dim_alpha", _dim_amount)

		# Subtle halo breath on fishing spot markers
		for i in range(UKRAINE_SPOTS.size()):
			var sid: String = UKRAINE_SPOTS[i]["id"]
			var entry: Dictionary = _spot_markers[sid]
			var halo: TextureRect = entry["halo"]
			if not halo.visible: continue
			var p := 0.5 + 0.5 * sin(_time_acc * 2.8 + float(i) * 1.4)
			halo.modulate.a = 0.34 + 0.28 * p
			var hs := 0.94 + 0.14 * p
			halo.scale = Vector2(hs, hs)


# ---------------------------------------------------------------------------
# Resource Loading & Helpers
# ---------------------------------------------------------------------------
func _ui_scale() -> float:
	var ref_w := minf(size.x, size.y * 0.62)
	return clampf(ref_w / 1080.0, 0.52, 1.85)


func _atlas_rect(coords: Array) -> Rect2:
	return Rect2(coords[0], coords[1], coords[2], coords[3])


func _load_country_resources() -> void:
	_detail_rect = _atlas_rect(ATLAS.data.detail)
	for cid in ["ukraine", "germany", "britain"]:
		var region: Dictionary = ATLAS.data[cid]
		_countries[cid] = {
			"unlocked": cid == "ukraine",
			"name_key": "country_" + cid,
			"uv_rect": _atlas_rect(region.uv_rect),
			"bbox_uv": _atlas_rect(region.bbox_uv),
			"center_uv": Vector2(region.center_uv[0], region.center_uv[1]),
			"lock_uv": Vector2(region.lock_uv[0], region.lock_uv[1]),
			"highlight_path": "res://assets/map/highlight_%s.png" % cid,
		}
		var mask: Texture2D = load("res://assets/map/mask_%s.png" % cid)
		_country_mask_tex[cid] = mask
		_country_mask_img[cid] = mask.get_image()


func _create_radial_glow(tex_size: int) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var half := float(tex_size - 1) * 0.5
	for y in range(tex_size):
		for x in range(tex_size):
			var d := Vector2(x - half, y - half).length() / half
			if d >= 1.0:
				img.set_pixel(x, y, Color(1.0, 0.85, 0.45, 0.0))
			else:
				var a := exp(-d * d * 4.2) * (1.0 - smoothstep(0.65, 1.0, d))
				img.set_pixel(x, y, Color(1.0, 0.86, 0.48, a))
	return ImageTexture.create_from_image(img)


func _make_hud_pill_style(radius: int, pad_h: int, pad_v: int, bg: Color = HUD_BG, border: Color = HUD_BORDER) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 5)
	return sb


func _style_hud_button(btn: Button, radius: int, pad_h: int, pad_v: int) -> void:
	var normal := _make_hud_pill_style(radius, pad_h, pad_v, HUD_BG, HUD_BORDER)
	var hover := _make_hud_pill_style(radius, pad_h, pad_v, HUD_BG_HOVER, HUD_BORDER_BRIGHT)
	var pressed := _make_hud_pill_style(radius, pad_h, pad_v, HUD_BG_STRONG, HUD_BORDER_BRIGHT)
	pressed.shadow_size = 6
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", HUD_TEXT)
	btn.add_theme_color_override("font_hover_color", HUD_TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", HUD_TEXT_GOLD)
	btn.add_theme_color_override("font_focus_color", HUD_TEXT_GOLD)


# ---------------------------------------------------------------------------
# Map Layers (Europe Base + 4x Ukraine HD + Cutout Dim + Golden Outlines + Markers)
# ---------------------------------------------------------------------------
func _setup_map_layers() -> void:
	_map_stage = Control.new()
	_map_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_stage.clip_contents = true
	_map_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_stage.gui_input.connect(_on_map_gui_input)
	_map_stage.mouse_exited.connect(func():
		if _zoomed_country.is_empty():
			_set_hovered_country("")
	)
	_map_view.add_child(_map_stage)

	_map_canvas = Control.new()
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_stage.add_child(_map_canvas)

	# Europe overview
	_map_base = TextureRect.new()
	_map_base.texture = TEX_EUROPE_MAP
	_map_base.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_map_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_base.stretch_mode = TextureRect.STRETCH_SCALE
	_map_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.add_child(_map_base)

	# Composite the opaque atlas, close-up detail, tint and atmosphere once.
	_atlas_mat = ShaderMaterial.new()
	_atlas_mat.shader = SHADER_ATMOSPHERE
	_atlas_mat.set_shader_parameter("mist_lut", preload("res://assets/ui/mist_lut.png"))
	_atlas_mat.set_shader_parameter("detail", TEX_EUROPE_DETAIL)
	_atlas_mat.set_shader_parameter("detail_rect", Vector4(_detail_rect.position.x, _detail_rect.position.y, _detail_rect.size.x, _detail_rect.size.y))
	_atlas_mat.set_shader_parameter("dim_alpha", _dim_amount)
	_map_base.material = _atlas_mat

	# Vintage golden compass rose watermark (north-west of Ukraine, just like reference!)
	_compass_rose = TextureRect.new()
	_compass_rose.texture = TEX_COMPASS_ROSE
	_compass_rose.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_compass_rose.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_compass_rose.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_compass_rose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_rose.modulate = Color(1.0, 1.0, 1.0, 0.24)
	_map_canvas.add_child(_compass_rose)

	# Exact silhouette golden highlights for all 3 countries (hidden until hovered or selected!)
	for cid in _countries:
		var info: Dictionary = _countries[cid]
		var hl := TextureRect.new()
		hl.texture = load(info["highlight_path"])
		hl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		hl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hl.stretch_mode = TextureRect.STRETCH_SCALE
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hl.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_map_canvas.add_child(hl)
		_country_highlights[cid] = hl

	# No country cutout active until user hovers or selects a region
	_apply_dim_mask("")

	# Fishing and locked-region markers.
	for cid in _countries:
		var marker := TextureRect.new()
		marker.texture = TEX_ICON_PIN if _countries[cid].unlocked else TEX_ICON_LOCK
		marker.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_canvas.add_child(marker)
		_country_markers[cid] = marker

	# Ukraine fishing spot pin markers (shown when zoomed into Ukraine!)
	for spot in UKRAINE_SPOTS:
		var sid: String = spot["id"]
		var root := Control.new()
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.visible = false
		_map_stage.add_child(root)

		var halo := TextureRect.new()
		halo.texture = _pin_glow_tex
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		halo.stretch_mode = TextureRect.STRETCH_SCALE
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halo.modulate = Color(1.0, 0.88, 0.52, 0.50)
		root.add_child(halo)

		var btn := TextureButton.new()
		btn.texture_normal = TEX_ICON_PIN
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(func(): _on_spot_tapped(sid))
		btn.mouse_entered.connect(func():
			var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(btn, "scale", Vector2(1.14, 1.14), 0.18)
		)
		btn.mouse_exited.connect(func():
			var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(btn, "scale", Vector2.ONE, 0.16)
		)
		root.add_child(btn)

		var tag_pill := PanelContainer.new()
		# A language or level change can resize the label after the map has settled.
		tag_pill.resized.connect(_center_spot_label.bind(tag_pill))
		tag_pill.mouse_filter = Control.MOUSE_FILTER_STOP
		tag_pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tag_pill.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_on_spot_tapped(sid)
		)
		tag_pill.add_theme_stylebox_override("panel", _make_hud_pill_style(16, 14, 6, Color(0.06, 0.09, 0.12, 0.84), Color(0.84, 0.70, 0.44, 0.65)))
		root.add_child(tag_pill)

		var tag_lbl := Label.new()
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_lbl.add_theme_font_override("font", _bold_font)
		tag_lbl.add_theme_color_override("font_color", HUD_TEXT)
		tag_pill.add_child(tag_lbl)

		_spot_markers[sid] = {
			"root": root,
			"halo": halo,
			"btn": btn,
			"pill": tag_pill,
			"lbl": tag_lbl,
		}


# ---------------------------------------------------------------------------
# Camera Projection, Hover Hit-Test & Zoom Animation
# ---------------------------------------------------------------------------
func _get_base_map_size() -> Vector2:
	var vp := size
	var tex_sz := TEX_EUROPE_MAP.get_size()
	if vp.x <= 0.0 or vp.y <= 0.0 or tex_sz.x <= 0.0 or tex_sz.y <= 0.0:
		return Vector2(1080, 1920)
	var cover_scale := maxf(vp.x / tex_sz.x, vp.y / tex_sz.y)
	return tex_sz * cover_scale


func _clamp_focus_uv(uv: Vector2, zoom_val: float) -> Vector2:
	var vp := size
	var drawn := _get_base_map_size() * zoom_val
	var half_u := minf(0.5, (vp.x * 0.5) / maxf(drawn.x, 1.0))
	var half_v := minf(0.5, (vp.y * 0.5) / maxf(drawn.y, 1.0))
	return Vector2(
		clampf(uv.x, half_u, 1.0 - half_u),
		clampf(uv.y, half_v, 1.0 - half_v)
	)


func _get_map_rect() -> Rect2:
	var vp := size
	var drawn := _get_base_map_size() * _camera_zoom
	var clamped_uv := _clamp_focus_uv(_camera_focus_uv, _camera_zoom)
	var top_left := vp * 0.5 - Vector2(clamped_uv.x * drawn.x, clamped_uv.y * drawn.y)
	return Rect2(top_left, drawn)


func _screen_to_map_uv(screen_pos: Vector2) -> Vector2:
	var r := _get_map_rect()
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return Vector2(-1, -1)
	return Vector2(
		(screen_pos.x - r.position.x) / r.size.x,
		(screen_pos.y - r.position.y) / r.size.y
	)


func _apply_camera_transform() -> void:
	var r := _get_map_rect()
	_map_canvas.position = r.position
	_map_canvas.size = r.size

	_map_base.position = Vector2.ZERO
	_map_base.size = r.size

	_atlas_mat.set_shader_parameter("detail_alpha", clampf((_camera_zoom - (OVERVIEW_ZOOM + 0.08)) / 0.42, 0.0, 1.0))

	# Compass in the Norwegian Sea, clear of the country silhouettes.
	var rose_sz := r.size.x * 0.088
	var rose_pos := Vector2(0.309 * r.size.x, 0.215 * r.size.y) - Vector2(rose_sz, rose_sz) * 0.5
	_compass_rose.position = rose_pos
	_compass_rose.size = Vector2(rose_sz, rose_sz)
	_compass_rose.modulate.a = 0.80 * (1.0 - smoothstep(1.0, 1.55, _camera_zoom))

	# Country golden highlight overlays locked to exact map UV rects
	for cid in _countries:
		var info: Dictionary = _countries[cid]
		var uv_r: Rect2 = info["uv_rect"]
		var hl: TextureRect = _country_highlights[cid]
		hl.position = Vector2(uv_r.position.x * r.size.x, uv_r.position.y * r.size.y)
		hl.size = Vector2(uv_r.size.x * r.size.x, uv_r.size.y * r.size.y)

	# Overview markers fade as the camera moves in.
	var s := _ui_scale()
	var marker_size := clampf(78.0 * s, 48.0, 126.0)
	var marker_alpha := clampf(1.0 - (_camera_zoom - (OVERVIEW_ZOOM + 0.06)) / 0.45, 0.0, 1.0)
	for cid in _country_markers.keys():
		var marker: TextureRect = _country_markers[cid]
		var pos: Vector2 = r.size * _countries[cid]["lock_uv"]
		if _countries[cid].unlocked:
			pos.y -= 0.26 * marker_size
		marker.size = Vector2.ONE * marker_size
		marker.position = pos - marker.size * 0.5
		marker.modulate.a = marker_alpha
		marker.visible = marker_alpha > 0.02

	# The pins are hidden on the moving overview. Lay them out once at arrival.
	if _zoomed_country.is_empty() or (_camera_tween and _camera_tween.is_running()): return
	# Ukraine fishing spot pins
	var pin_sz := clampf(86.0 * s, 54.0, 138.0)
	var halo_sz := pin_sz * 1.85
	for spot in UKRAINE_SPOTS:
		var sid: String = spot["id"]
		var entry: Dictionary = _spot_markers[sid]
		var root: Control = entry["root"]
		var halo: TextureRect = entry["halo"]
		var btn: TextureButton = entry["btn"]
		var pill: PanelContainer = entry["pill"]
		var lbl: Label = entry["lbl"]

		var coord: Array = ATLAS.data.spots[sid]
		var pos := r.position + r.size * Vector2(coord[0], coord[1])
		root.position = pos
		root.size = Vector2.ZERO

		halo.size = Vector2(halo_sz, halo_sz)
		halo.position = -Vector2(halo_sz, halo_sz) * 0.5 - Vector2(0, pin_sz * 0.54)
		halo.pivot_offset = Vector2(halo_sz, halo_sz) * 0.5

		btn.size = Vector2(pin_sz, pin_sz)
		btn.position = -Vector2(pin_sz * 0.5, pin_sz)
		btn.pivot_offset = Vector2(pin_sz * 0.5, pin_sz)

		var px := roundi(26.0 * s)
		if lbl.get_theme_font_size("font_size") != px:
			lbl.add_theme_font_size_override("font_size", px)
		pill.reset_size()
		pill.position.y = pin_sz * 0.14
		_center_spot_label(pill)


func _center_spot_label(pill: PanelContainer) -> void:
	var x := pill.get_parent_control().position.x
	pill.position.x = clampf(-pill.size.x * 0.5, 14.0 - x, size.x - pill.size.x - 14.0 - x)


# Markers share pointer handling with the map so a swipe can start on an icon.
func _country_at(pos: Vector2) -> String:
	if _zoomed_country.is_empty():
		for cid in _country_markers:
			var marker: TextureRect = _country_markers[cid]
			if marker.visible and marker.get_rect().has_point(pos - _map_canvas.position):
				return cid
	return _hit_test_country(_screen_to_map_uv(pos))


func _hit_test_country(map_uv: Vector2) -> String:
	if map_uv.x < 0.0 or map_uv.x > 1.0 or map_uv.y < 0.0 or map_uv.y > 1.0:
		return ""
	# Pixel-exact mask check against the 3 regions
	for cid in _countries:
		var uv_r: Rect2 = _countries[cid]["uv_rect"]
		if not uv_r.has_point(map_uv):
			continue
		var img: Image = _country_mask_img.get(cid, null)
		if img == null:
			continue
		var lx := clampi(int((map_uv.x - uv_r.position.x) / uv_r.size.x * img.get_width()), 0, img.get_width() - 1)
		var ly := clampi(int((map_uv.y - uv_r.position.y) / uv_r.size.y * img.get_height()), 0, img.get_height() - 1)
		if img.get_pixel(lx, ly).r > 0.35:
			return cid
	return ""


func _apply_dim_mask(cid: String) -> void:
	if cid.is_empty() or not _countries.has(cid):
		_atlas_mat.set_shader_parameter("has_mask", 0.0)
		return
	var uv_r: Rect2 = _countries[cid]["uv_rect"]
	_atlas_mat.set_shader_parameter("country_mask", _country_mask_tex[cid])
	_atlas_mat.set_shader_parameter("mask_uv_rect", Vector4(uv_r.position.x, uv_r.position.y, uv_r.size.x, uv_r.size.y))
	_atlas_mat.set_shader_parameter("has_mask", 1.0)


func _set_hovered_country(cid: String) -> void:
	if _hovered_country == cid:
		return
	_hovered_country = cid
	if _zoomed_country.is_empty():
		if not cid.is_empty():
			_apply_dim_mask(cid)
			_map_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		else:
			_apply_dim_mask("")
			_map_stage.mouse_default_cursor_shape = Control.CURSOR_ARROW
		_update_region_bar_text()


func _cancel_pan() -> void:
	_pointer_down = false
	_pointer_dragged = false
	_pan_vel_u = 0.0


func _pan_by(du: float) -> void:
	# All country markers are children of the atlas. Translate the one parent
	# without resizing the textures, fonts or hidden fishing spot controls.
	var width := maxf(_map_canvas.size.x, 1.0)
	var edge := minf(0.5, 0.5 * size.x / width)
	var next := _camera_focus_uv.x + du
	_camera_focus_uv.x = clampf(next, edge, 1.0 - edge)
	_map_canvas.position.x = size.x * 0.5 - width * _camera_focus_uv.x
	if next < edge or next > 1.0 - edge:
		_pan_vel_u = 0.0


func _move_pointer(pos: Vector2, now: int) -> void:
	if not _pointer_dragged:
		if pos.distance_squared_to(_pointer_start) < 8.0 * 8.0: return
		_pointer_dragged = true
		_set_hovered_country("")
	if not _zoomed_country.is_empty(): return
	var du := (_pointer_last.x - pos.x) / maxf(_map_canvas.size.x, 1.0)
	_pointer_last = pos
	# Filter velocity in seconds. Batched Android samples can share a timestamp.
	var dt := maxf(0.0, (now - _last_pan_us) * 0.000001)
	_last_pan_us = now
	var decay := exp(-PAN_SMOOTHING * dt)
	var gain := (1.0 - decay) / dt if dt > 0.00001 else PAN_SMOOTHING
	_pan_vel_u = _pan_vel_u * decay + du * gain
	_pan_by(du)


func _on_map_gui_input(event: InputEvent) -> void:
	if _sheet_visible or _transitioning or is_instance_valid(_map_menu): return
	# Android generates a mouse counterpart to a finger, and desktops do the
	# reverse. Only the original pointer owns the drag, including its release.
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	var finger := MOUSE_POINTER
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger = event.index
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT: return
	elif not event is InputEventMouseMotion:
		return
	if _pointer_down and _pointer_id != finger: return
	if _camera_tween and _camera_tween.is_running(): return

	var now := Time.get_ticks_usec()
	var pos: Vector2 = event.position
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _pointer_down:
			_move_pointer(pos, now)
		elif finger == MOUSE_POINTER and _zoomed_country.is_empty():
			_set_hovered_country(_country_at(pos))
	elif event.is_canceled():
		_cancel_pan()
	elif event.pressed:
		_pointer_down = true
		_pointer_id = finger
		_pointer_start = pos
		_pointer_last = pos
		_last_pan_us = now
		_pointer_dragged = false
		_pan_vel_u = 0.0
		if _zoomed_country.is_empty():
			_set_hovered_country(_country_at(pos))
	elif _pointer_down:
		if pos != _pointer_last:
			_move_pointer(pos, now)
		_pointer_down = false
		if _pointer_dragged:
			_pointer_dragged = false
			if now - _last_pan_us > 95000:
				_pan_vel_u = 0.0
			else:
				_pan_vel_u = clampf(_pan_vel_u, -2.0, 2.0)
			return
		var hit := _country_at(pos)
		if _zoomed_country.is_empty():
			if not hit.is_empty(): _zoom_into_country(hit)
		elif hit != _zoomed_country:
			_zoom_out_to_europe()


func _glide_camera(zoom: float, focus: Vector2, duration: float) -> void:
	var start_zoom := _camera_zoom
	var start_focus := _camera_focus_uv
	var end_focus := _clamp_focus_uv(focus, zoom)
	_camera_tween = create_tween().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_camera_tween.tween_method(func(t: float):
		_camera_zoom = lerpf(start_zoom, zoom, t)
		_camera_focus_uv = start_focus.lerp(end_focus, t)
		_apply_camera_transform()
	, 0.0, 1.0, duration)


func _country_zoom(cid: String) -> float:
	var box: Rect2 = _countries[cid]["bbox_uv"]
	var span := _get_base_map_size() * box.size
	var width_fraction := 0.87 if cid == "ukraine" else 0.72
	return minf(size.x * width_fraction / span.x, size.y * 0.61 / span.y)


func _zoom_into_country(cid: String, instant := false) -> void:
	if not _countries.has(cid):
		return
	if _zoomed_country.is_empty():
		_overview_focus_uv = _clamp_focus_uv(_camera_focus_uv, OVERVIEW_ZOOM)
	_cancel_pan()
	if _camera_tween and _camera_tween.is_valid():
		_camera_tween.kill()

	_zoomed_country = cid
	_hovered_country = cid
	_apply_dim_mask(cid)
	_map_stage.mouse_default_cursor_shape = Control.CURSOR_ARROW

	var target_zoom := _country_zoom(cid)
	var target_focus: Vector2 = _countries[cid]["center_uv"]
	if instant:
		_camera_zoom = target_zoom
		_camera_focus_uv = _clamp_focus_uv(target_focus, target_zoom)
		_apply_camera_transform()
		if _countries[cid].unlocked:
			_show_ukraine_spots(true)
		_update_region_bar_text()
		return

	# Crisp golden pulse before gliding in
	var hl: TextureRect = _country_highlights[cid]
	var flash := create_tween()
	flash.tween_property(hl, "modulate", Color(1.25, 1.18, 1.0, 1.0), 0.14)
	flash.tween_property(hl, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.30)

	_glide_camera(target_zoom, target_focus, 0.78)
	_camera_tween.finished.connect(func():
		if _countries[cid].unlocked:
			_show_ukraine_spots(false)
	)
	_update_region_bar_text()


func _zoom_out_to_europe() -> void:
	_cancel_pan()
	if _camera_tween and _camera_tween.is_valid():
		_camera_tween.kill()

	_hide_ukraine_spots()
	_zoomed_country = ""
	_hovered_country = ""
	_apply_dim_mask("")
	_update_region_bar_text()

	_glide_camera(OVERVIEW_ZOOM, _overview_focus_uv, 0.62)


func _show_ukraine_spots(instant: bool) -> void:
	_apply_camera_transform()
	for i in range(UKRAINE_SPOTS.size()):
		var sid: String = UKRAINE_SPOTS[i]["id"]
		var entry: Dictionary = _spot_markers[sid]
		var root: Control = entry["root"]
		root.visible = true
		if instant:
			root.modulate.a = 1.0
			root.scale = Vector2.ONE
		else:
			root.modulate.a = 0.0
			root.scale = Vector2(0.45, 0.45)
			var tw := create_tween().set_parallel(true)
			var delay := float(i) * 0.09
			tw.tween_property(root, "modulate:a", 1.0, 0.28).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(root, "scale", Vector2.ONE, 0.42).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hide_ukraine_spots() -> void:
	for sid in _spot_markers.keys():
		var root: Control = _spot_markers[sid]["root"]
		root.visible = false


func _on_spot_tapped(sid: String) -> void:
	_selected_spot_id = sid
	_open_sheet("spot")


# ---------------------------------------------------------------------------
# Top HUD Bar (Gold + Pearls + Time + Settings — matching reference mockup!)
# ---------------------------------------------------------------------------
func _setup_top_hud() -> void:
	_top_hud_margin = MarginContainer.new()
	_top_hud_margin.anchor_left = 0.0
	_top_hud_margin.anchor_right = 1.0
	_top_hud_margin.anchor_top = 0.0
	_top_hud_margin.anchor_bottom = 0.0
	_top_hud_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_view.add_child(_top_hud_margin)

	_top_row = HBoxContainer.new()
	_top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_hud_margin.add_child(_top_row)

	# Gold currency pill (main currency)
	_gold_pill = PanelContainer.new()
	_gold_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	_top_row.add_child(_gold_pill)
	var gold_h := HBoxContainer.new()
	gold_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_gold_pill.add_child(gold_h)
	_gold_icon = _make_icon_rect(TEX_ICON_GOLD)
	gold_h.add_child(_gold_icon)
	_gold_lbl = _make_label(Loc.format_number(Loc.gold), 34, HUD_TEXT, true)
	_gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gold_h.add_child(_gold_lbl)

	# Pearls earned from achievements
	_pearl_pill = PanelContainer.new()
	_pearl_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	_top_row.add_child(_pearl_pill)
	var pearl_h := HBoxContainer.new()
	pearl_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_pearl_pill.add_child(pearl_h)
	_pearl_icon = _make_icon_rect(TEX_ICON_PEARL)
	pearl_h.add_child(_pearl_icon)
	_pearl_lbl = _make_label(Loc.format_number(Loc.pearls), 34, HUD_TEXT, true)
	_pearl_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pearl_h.add_child(_pearl_lbl)

	_level_pill = PanelContainer.new()
	_top_row.add_child(_level_pill)
	_level_lbl = _make_label(_level_text(),30,Color("ffda8b"),true)
	_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_pill.add_child(_level_lbl)

	# Flexible spacer
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(spacer)

	# Circular Settings button
	_settings_btn = Button.new()
	_settings_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_settings_btn.pressed.connect(func(): _open_sheet("options"))
	_top_row.add_child(_settings_btn)

	var settings_center := CenterContainer.new()
	settings_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_btn.add_child(settings_center)
	_settings_icon = _make_icon_rect(TEX_NAV_SETTINGS)
	settings_center.add_child(_settings_icon)


# ---------------------------------------------------------------------------
# Region Pill + Back Button (just above bottom navigation dock!)
# ---------------------------------------------------------------------------
func _setup_region_bar() -> void:
	_region_bar = HBoxContainer.new()
	_region_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_region_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_view.add_child(_region_bar)

	_back_europe_btn = Button.new()
	_back_europe_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_europe_btn.add_theme_font_override("font", _bold_font)
	_back_europe_btn.visible = false
	_back_europe_btn.pressed.connect(_zoom_out_to_europe)
	_region_bar.add_child(_back_europe_btn)

	_region_pill = PanelContainer.new()
	_region_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	_region_pill.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if _zoomed_country.is_empty():
				_zoom_into_country("ukraine")
	)
	_region_bar.add_child(_region_pill)

	_region_lbl = _make_label("", 32, HUD_TEXT, false)
	_region_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_region_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_region_pill.add_child(_region_lbl)


func _update_region_bar_text() -> void:
	if _region_lbl == null:
		return
	_back_europe_btn.visible = not _zoomed_country.is_empty()
	_back_europe_btn.text = Loc.tr_key("map_back_europe")
	var cid := _zoomed_country if _back_europe_btn.visible else _hovered_country
	var info: Dictionary = _countries[cid if not cid.is_empty() else "ukraine"]
	var status := Loc.tr_key("map_locked_badge")
	if info.unlocked:
		var count := 0
		for spot in UKRAINE_SPOTS:
			if Loc.can_fish_at(spot.id): count += 1
		status = Loc.tr_key("map_spots_open") % [count, UKRAINE_SPOTS.size()]
	_region_lbl.text = "%s • %s" % [Loc.tr_key(info.name_key), status]
	_layout_floating_bars()


# ---------------------------------------------------------------------------
# Bottom Navigation Dock (4 icons: Market, Shop, Tackle, Journal)
# ---------------------------------------------------------------------------
func _setup_bottom_dock() -> void:
	_bottom_dock_margin = MarginContainer.new()
	_bottom_dock_margin.anchor_left = 0.0
	_bottom_dock_margin.anchor_right = 1.0
	_bottom_dock_margin.anchor_top = 1.0
	_bottom_dock_margin.anchor_bottom = 1.0
	_bottom_dock_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom_dock_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_view.add_child(_bottom_dock_margin)

	_bottom_dock = PanelContainer.new()
	_bottom_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_bottom_dock_margin.add_child(_bottom_dock)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_dock.add_child(row)

	var defs := [
		{"id": "market",  "tex": TEX_NAV_MARKET,  "key": "nav_market"},
		{"id": "shop",    "tex": TEX_NAV_SHOP,    "key": "nav_shop"},
		{"id": "tackle",  "tex": TEX_NAV_TACKLE,  "key": "nav_tackle"},
		{"id": "journal", "tex": TEX_NAV_JOURNAL, "key": "nav_journal"},
		{"id": "achievements", "tex": TEX_NAV_AWARDS, "key": "btn_masters"},
	]

	for d in defs:
		var tid: String = d["id"]
		var btn := Button.new()
		btn.flat = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("hover", empty_sb)
		btn.add_theme_stylebox_override("pressed", empty_sb)
		btn.add_theme_stylebox_override("focus", empty_sb)
		btn.name = "nav_" + tid
		btn.pressed.connect(func(): _on_nav_tab_pressed(tid))
		row.add_child(btn)

		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(col)

		var icon_center := CenterContainer.new()
		icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(icon_center)

		var icon := _make_icon_rect(d["tex"])
		icon_center.add_child(icon)
		if tid == "achievements":
			_award_count = _make_label("", 23, Color("221505"), true)
			_award_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_award_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_award_count.mouse_filter = MOUSE_FILTER_IGNORE
			_award_count.add_theme_stylebox_override("normal", UITheme.make_panel_style(Color("ffbf43"), Color("fff0b0"), 22, 2, 6, 2))
			_award_count.custom_minimum_size = Vector2(40,40)
			icon.add_child(_award_count)
			_award_count.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE)
			_award_count.position += Vector2(20, -6)

		var lbl := _make_label("", 24, HUD_TEXT, false)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(lbl)

		btn.button_down.connect(func():
			var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(col, "modulate", Color(1.22, 1.12, 0.92, 1.0), 0.08)
		)
		btn.button_up.connect(func():
			var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(col, "modulate", Color.WHITE, 0.16)
		)

		_nav_items.append({"id": tid, "key": d["key"], "btn": btn, "col": col, "icon": icon, "lbl": lbl})


func _open_menu(tid: String, water := "") -> void:
	if is_instance_valid(_map_menu) or _transitioning:
		return
	if tid == "market":
		_map_menu = preload("res://scripts/market_menu.gd").new()
	elif tid == "journal":
		var journal := JournalMenu.new()
		journal.water = water
		_map_menu = journal
	else:
		var tackle := TackleMenu.new()
		tackle.mode = TackleMenu.Mode.SHOP if tid == "shop" else TackleMenu.Mode.INVENTORY
		_map_menu = tackle
	_cancel_pan()
	_set_hovered_country("")
	_map_menu.closed.connect(func():
		_map_view.show()
		set_process(true)
		_map_menu.queue_free()
		_map_menu = null
	)
	add_child(_map_menu)


func _on_nav_tab_pressed(tid: String) -> void:
	if tid == "achievements":
		_open_sheet("achievements")
	elif tid in ["market", "shop", "tackle", "journal"]:
		_open_menu(tid)
	else:
		var key := "nav_" + tid
		_show_toast("%s — %s" % [Loc.tr_key(key), Loc.tr_key("tab_coming_soon")])


func _return_to_main_menu() -> void:
	if _transitioning:
		return
	_transitioning = true
	_fade_overlay.visible = true
	var tw := create_tween()
	tw.tween_property(_fade_overlay, "color:a", 1.0, 0.30)
	tw.tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	)


func _enter_fishing_scene(sid: String) -> void:
	if _transitioning or not Loc.can_fish_at(sid):
		return
	var scene_path := "res://scenes/fishing_%s.tscn" % sid
	_close_sheet()
	_transitioning = true
	_fade_overlay.visible = true
	var tw := create_tween()
	tw.tween_property(_fade_overlay, "color:a", 1.0, 0.34)
	tw.tween_callback(func():
		get_tree().change_scene_to_file(scene_path)
	)


# ---------------------------------------------------------------------------
# Toast Notification Pill
# ---------------------------------------------------------------------------
func _setup_toast() -> void:
	_toast_pill = PanelContainer.new()
	_toast_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_pill.visible = false
	_toast_pill.modulate.a = 0.0
	_map_view.add_child(_toast_pill)

	_toast_lbl = _make_label("", 28, HUD_TEXT_GOLD, true)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_pill.add_child(_toast_lbl)


func _show_toast(msg: String) -> void:
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_lbl.text = msg
	_toast_pill.visible = true
	_layout_floating_bars()

	_toast_pill.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_pill, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(1.9)
	_toast_tween.tween_property(_toast_pill, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_toast_tween.tween_callback(func(): _toast_pill.visible = false)


# ---------------------------------------------------------------------------
# Modal Sheet (Fishing Spot Preview & Settings)
# ---------------------------------------------------------------------------
func _setup_modal_sheet() -> void:
	_sheet_scrim = ColorRect.new()
	_sheet_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet_scrim.color = Color(0.01, 0.02, 0.03, 0.0)
	_sheet_scrim.visible = false
	_sheet_scrim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_close_sheet()
	)
	add_child(_sheet_scrim)

	_sheet_container = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = HUD_BG_STRONG
	sb.border_color = HUD_BORDER_BRIGHT
	sb.border_width_top = 3
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 0
	sb.corner_radius_top_left = 34
	sb.corner_radius_top_right = 34
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 34
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, -6)
	_sheet_container.add_theme_stylebox_override("panel", sb)
	_sheet_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet_scrim.add_child(_sheet_container)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 22)
	_sheet_container.add_child(inner)

	var pill_center := CenterContainer.new()
	inner.add_child(pill_center)
	var handle := ColorRect.new()
	handle.custom_minimum_size = Vector2(130, 10)
	handle.color = Color(0.86, 0.72, 0.48, 0.50)
	pill_center.add_child(handle)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 18)
	inner.add_child(hdr)
	_sheet_title = _make_label("", 44, HUD_TEXT_GOLD, true)
	_sheet_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr.add_child(_sheet_title)

	_sheet_close_btn = Button.new()
	_sheet_close_btn.text = "✕"
	_sheet_close_btn.add_theme_font_override("font", _bold_font)
	_sheet_close_btn.pressed.connect(_close_sheet)
	hdr.add_child(_sheet_close_btn)

	_sheet_scroll = preload("res://scripts/menu_scroll.gd").new()
	_sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(_sheet_scroll)

	_sheet_body = VBoxContainer.new()
	_sheet_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_scroll.add_child(_sheet_body)


func _get_sheet_rect(is_open: bool) -> Rect2:
	var max_w := minf(size.x * 0.94, size.y * 0.62)
	var sheet_w := maxf(max_w, 360.0)
	var h_ratio := 0.32 if _current_sheet_kind == "spot" else 0.64
	if _current_sheet_kind == "achievements": h_ratio = 0.78
	var sheet_h := clampf(size.y * h_ratio, 340.0, size.y * 0.78)
	var x := (size.x - sheet_w) * 0.5
	var y := (size.y - sheet_h) if is_open else (size.y + 40.0)
	return Rect2(Vector2(x, y), Vector2(sheet_w, sheet_h))


func _open_sheet(kind: String, instant: bool = false) -> void:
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
	if _sheet_scroll:
		_sheet_scroll.custom_minimum_size.y = maxf(200.0, r_open.size.y - 175.0 * s)

	_sheet_scrim.visible = true
	_cancel_pan()
	_sheet_visible = true
	_atlas_mat.set_shader_parameter("atmosphere", false)
	if instant:
		_sheet_scrim.color = Color(0.01, 0.02, 0.03, 0.62)
		_sheet_container.position = r_open.position
		_sheet_animating = false
		return

	_sheet_container.position = r_closed.position
	_sheet_scrim.color = Color(0.01, 0.02, 0.03, 0.0)
	_sheet_animating = true
	_sheet_tween = create_tween().set_parallel(true)
	_sheet_tween.tween_property(_sheet_scrim, "color:a", 0.62, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sheet_tween.tween_property(_sheet_container, "position:y", r_open.position.y, 0.32).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_sheet_tween.finished.connect(func(): _sheet_animating = false)


func _close_sheet() -> void:
	if not _sheet_visible or _sheet_animating:
		return
	if _sheet_tween and _sheet_tween.is_valid():
		_sheet_tween.kill()

	_sheet_animating = true
	var r_closed := _get_sheet_rect(false)
	_sheet_tween = create_tween().set_parallel(true)
	_sheet_tween.tween_property(_sheet_scrim, "color:a", 0.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_sheet_tween.tween_property(_sheet_container, "position:y", r_closed.position.y, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_sheet_tween.finished.connect(func():
		_sheet_visible = false
		_atlas_mat.set_shader_parameter("atmosphere", Loc.visual_effects_enabled)
		_sheet_animating = false
		_current_sheet_kind = ""
		_sheet_scrim.visible = false
	)


func _populate_sheet(kind: String) -> void:
	var s := _ui_scale()
	_sheet_body.add_theme_constant_override("separation", int(round(18.0 * s)))
	for c in _sheet_body.get_children():
		_sheet_body.remove_child(c)
		c.queue_free()

	_sheet_scroll.scroll_vertical = 0
	if kind == "achievements":
		_sheet_title.text = Loc.tr_key("sheet_masters_title")
		_sheet_body.add_child(preload("res://scripts/achievement_menu.gd").new())
	elif kind == "spot":
		var spot := UKRAINE_SPOTS[0]
		for sp in UKRAINE_SPOTS:
			if sp["id"] == _selected_spot_id:
				spot = sp
				break
		_sheet_title.text = Loc.tr_key(spot["name_key"])

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_hud_pill_style(int(22 * s), int(24 * s), int(20 * s), Color(0.11, 0.16, 0.21, 0.90), HUD_BORDER))
		_sheet_body.add_child(card)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", int(10 * s))
		card.add_child(col)

		var reg := _make_label(Loc.tr_key(spot["region_key"]), int(30 * s), HUD_TEXT_GOLD, true)
		col.add_child(reg)

		var desc := _make_label(Loc.tr_key(spot["desc_key"]), int(28 * s), HUD_TEXT_MUTED, false)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(desc)

		var species_btn := Button.new()
		species_btn.name = "species"
		species_btn.icon = TEX_NAV_JOURNAL
		species_btn.add_theme_constant_override("icon_max_width", int(60 * s))
		species_btn.add_theme_constant_override("h_separation", int(16 * s))
		species_btn.custom_minimum_size.y = 96 * s
		species_btn.text = Loc.tr_key("species")
		species_btn.add_theme_font_override("font", _bold_font)
		species_btn.add_theme_font_size_override("font_size", int(34 * s))
		UITheme.style_glass_button(species_btn)
		species_btn.pressed.connect(func(): _open_menu("journal", _selected_spot_id))
		_sheet_body.add_child(species_btn)

		var fish_btn := Button.new()
		fish_btn.name = "fish_here"
		fish_btn.disabled = not Loc.can_fish_at(_selected_spot_id)
		if fish_btn.disabled:
			fish_btn.text = Loc.tr_key("water_unlock") % Loc.Economy.WATER_LEVELS[_selected_spot_id]
			fish_btn.icon = TEX_ICON_LOCK
			fish_btn.add_theme_constant_override("icon_max_width", int(48 * s))
			fish_btn.add_theme_constant_override("h_separation", int(14 * s))
			fish_btn.add_theme_stylebox_override("disabled", _make_hud_pill_style(int(26 * s), int(24 * s), int(16 * s), HUD_BG_STRONG, HUD_BORDER))
			fish_btn.add_theme_color_override("font_disabled_color", HUD_TEXT_GOLD)
		else:
			fish_btn.text = Loc.tr_key("btn_fish_here")
		fish_btn.custom_minimum_size = Vector2(0, int(104 * s))
		fish_btn.add_theme_font_override("font", _bold_font)
		fish_btn.add_theme_font_size_override("font_size", int(36 * s))
		var amber_sb := _make_hud_pill_style(int(26 * s), int(24 * s), int(16 * s), UITheme.COL_AMBER, Color(1.0, 0.90, 0.65, 0.92))
		var amber_hv := _make_hud_pill_style(int(26 * s), int(24 * s), int(16 * s), UITheme.COL_AMBER_HOVER, Color(1.0, 0.94, 0.72, 1.0))
		fish_btn.add_theme_stylebox_override("normal", amber_sb)
		fish_btn.add_theme_stylebox_override("hover", amber_hv)
		fish_btn.add_theme_stylebox_override("pressed", amber_sb)
		fish_btn.add_theme_stylebox_override("focus", amber_hv)
		fish_btn.add_theme_color_override("font_color", UITheme.COL_TEXT_DARK)
		fish_btn.add_theme_color_override("font_hover_color", UITheme.COL_TEXT_DARK)
		fish_btn.add_theme_color_override("font_pressed_color", UITheme.COL_TEXT_DARK)
		fish_btn.pressed.connect(_enter_fishing_scene.bind(_selected_spot_id))
		_sheet_body.add_child(fish_btn)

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
		_add_toggle_row(Loc.tr_key("opt_fps"), Loc.tr_key("opt_fps_desc"), Loc.show_fps, Loc.set_show_fps)
		if OS.is_debug_build():
			var tools := preload("res://scripts/debug_settings.gd").new()
			_add_toggle_row(Loc.tr_key("debug_title"), Loc.tr_key("debug_desc"), Loc.debug_enabled, tools.toggle)
			_sheet_body.add_child(tools)
			tools.setup(s, _bold_font)
		var back_title_btn := Button.new()
		back_title_btn.text = Loc.tr_key("btn_exit_to_title")
		back_title_btn.custom_minimum_size = Vector2(0, int(86 * s))
		back_title_btn.add_theme_font_override("font", _bold_font)
		back_title_btn.add_theme_font_size_override("font_size", int(30 * s))
		_style_hud_button(back_title_btn, int(22 * s), int(20 * s), int(12 * s))
		back_title_btn.pressed.connect(func():
			_close_sheet()
			_return_to_main_menu()
		)
		_sheet_body.add_child(back_title_btn)
		_sheet_body.add_child(UITheme.cast_credit())
		_sheet_body.add_child(UITheme.privacy_section(s))


func _add_language_selector_row() -> void:
	var s := _ui_scale()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_hud_pill_style(int(22 * s), int(24 * s), int(20 * s), Color(0.11, 0.16, 0.21, 0.90), HUD_BORDER))
	_sheet_body.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(14 * s))
	card.add_child(col)
	col.add_child(_make_label(Loc.tr_key("opt_language"), int(36 * s), HUD_TEXT_GOLD, true))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(14 * s))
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
	btn.custom_minimum_size = Vector2(0, int(88 * s))
	btn.add_theme_font_override("font", _bold_font)
	btn.add_theme_font_size_override("font_size", int(33 * s))
	if active:
		var sb := _make_hud_pill_style(int(18 * s), int(16 * s), int(10 * s), UITheme.COL_AMBER, Color(1.0, 0.90, 0.65, 0.92))
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
		btn.add_theme_color_override("font_color", UITheme.COL_TEXT_DARK)
		btn.add_theme_color_override("font_hover_color", UITheme.COL_TEXT_DARK)
		btn.add_theme_color_override("font_pressed_color", UITheme.COL_TEXT_DARK)
	else:
		_style_hud_button(btn, int(18 * s), int(16 * s), int(10 * s))
	return btn


func _add_toggle_row(label_text: String, desc_text: String, initial: bool, on_toggle: Callable) -> void:
	var s := _ui_scale()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_hud_pill_style(int(22 * s), int(24 * s), int(20 * s), Color(0.11, 0.16, 0.21, 0.90), HUD_BORDER))
	_sheet_body.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(16 * s))
	card.add_child(row)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", int(4 * s))
	row.add_child(text_col)
	var lbl := _make_label(label_text, int(35 * s), HUD_TEXT, true)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(lbl)
	var desc := _make_label(desc_text, int(26 * s), HUD_TEXT_MUTED, false)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(desc)

	var btn := Button.new()
	btn.toggle_mode = true
	btn.button_pressed = initial
	btn.custom_minimum_size = Vector2(int(172 * s), int(78 * s))
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_override("font", _bold_font)
	btn.add_theme_font_size_override("font_size", int(28 * s))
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
		var sb := _make_hud_pill_style(int(20 * s), int(14 * s), int(8 * s), UITheme.COL_AMBER, Color(1.0, 0.90, 0.65, 0.90))
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
		btn.add_theme_color_override("font_color", UITheme.COL_TEXT_DARK)
		btn.add_theme_color_override("font_hover_color", UITheme.COL_TEXT_DARK)
		btn.add_theme_color_override("font_pressed_color", UITheme.COL_TEXT_DARK)
	else:
		_style_hud_button(btn, int(20 * s), int(14 * s), int(8 * s))


func _add_slider_row(label_text: String, initial: float, on_change: Callable) -> void:
	var s := _ui_scale()
	if _slider_grabber_tex == null:
		_slider_grabber_tex = _create_slider_grabber_texture(int(clampf(round(48.0 * s), 34.0, 68.0)))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_hud_pill_style(int(22 * s), int(24 * s), int(20 * s), Color(0.11, 0.16, 0.21, 0.90), HUD_BORDER))
	_sheet_body.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(12 * s))
	card.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	var lbl := _make_label(label_text, int(35 * s), HUD_TEXT, true)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(lbl)
	var val_lbl := _make_label("%d%%" % int(round(initial)), int(33 * s), HUD_TEXT_GOLD, true)
	top.add_child(val_lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = initial
	slider.custom_minimum_size = Vector2(0, int(60 * s))
	slider.add_theme_icon_override("grabber", _slider_grabber_tex)
	slider.add_theme_icon_override("grabber_highlight", _slider_grabber_tex)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.05, 0.08, 0.11, 0.92)
	track.set_corner_radius_all(int(8 * s))
	track.content_margin_top = int(8 * s)
	track.content_margin_bottom = int(8 * s)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UITheme.COL_AMBER
	fill.set_corner_radius_all(int(8 * s))
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%d%%" % int(round(v))
		on_change.call(v)
	)
	col.add_child(slider)


func _create_slider_grabber_texture(diam: int) -> ImageTexture:
	var img := Image.create(diam, diam, false, Image.FORMAT_RGBA8)
	var half := float(diam - 1) * 0.5
	for y in range(diam):
		for x in range(diam):
			var d := Vector2(x - half, y - half).length() / half
			if d > 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d > 0.84:
				var aa := clampf((1.0 - d) / 0.16, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.28, 0.18, 0.08, aa))
			else:
				var shade := 1.0 - d * 0.25
				img.set_pixel(x, y, Color(1.0 * shade, 0.80 * shade, 0.42 * shade, 1.0))
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------------------
# Responsive Layout & Localization
# ---------------------------------------------------------------------------
func _on_viewport_resized() -> void:
	var s := _ui_scale()

	# Top HUD margins (extra top breathing room for phone status bar / camera cutout)
	var top_pad := int(round(maxf(34.0 * s, size.y * 0.028)))
	var side_pad := int(round(26.0 * s))
	_top_hud_margin.add_theme_constant_override("margin_left", side_pad)
	_top_hud_margin.add_theme_constant_override("margin_right", side_pad)
	_top_hud_margin.add_theme_constant_override("margin_top", top_pad)
	_top_hud_margin.add_theme_constant_override("margin_bottom", 0)
	_top_row.add_theme_constant_override("separation", int(round(14.0 * s)))

	var pill_h := int(round(82.0 * s))
	var pill_rad := int(round(41.0 * s))
	var pill_pad_h := int(round(20.0 * s))
	var pill_pad_v := int(round(10.0 * s))
	var hud_icon_sz := int(round(52.0 * s))
	var hud_font_sz := int(round(33.0 * s))

	var pill_sb := _make_hud_pill_style(pill_rad, pill_pad_h, pill_pad_v)
	_level_pill.add_theme_stylebox_override("panel", pill_sb)
	_level_lbl.add_theme_font_size_override("font_size",int(29*s))
	_gold_pill.add_theme_stylebox_override("panel", pill_sb)
	_gold_pill.custom_minimum_size = Vector2(0, pill_h)
	_gold_icon.custom_minimum_size = Vector2(hud_icon_sz, hud_icon_sz)
	_gold_lbl.add_theme_font_size_override("font_size", hud_font_sz)
	(_gold_pill.get_child(0) as HBoxContainer).add_theme_constant_override("separation", int(round(12.0 * s)))

	_pearl_pill.add_theme_stylebox_override("panel", pill_sb)
	_pearl_pill.custom_minimum_size = Vector2(0, pill_h)
	_pearl_icon.custom_minimum_size = Vector2(hud_icon_sz, hud_icon_sz)
	_pearl_lbl.add_theme_font_size_override("font_size", hud_font_sz)
	(_pearl_pill.get_child(0) as HBoxContainer).add_theme_constant_override("separation", int(round(12.0 * s)))

	_settings_btn.custom_minimum_size = Vector2(pill_h, pill_h)
	_style_hud_button(_settings_btn, pill_rad, 0, 0)
	_settings_icon.custom_minimum_size = Vector2(int(round(46.0 * s)), int(round(46.0 * s)))

	# Bottom Navigation Dock (wide floating rounded pill matching mockup!)
	var dock_bottom := int(round(maxf(38.0 * s, size.y * 0.028)))
	var dock_side := int(round(36.0 * s))
	_bottom_dock_margin.add_theme_constant_override("margin_left", dock_side)
	_bottom_dock_margin.add_theme_constant_override("margin_right", dock_side)
	_bottom_dock_margin.add_theme_constant_override("margin_bottom", dock_bottom)
	_bottom_dock_margin.add_theme_constant_override("margin_top", 0)

	var dock_h := int(round(172.0 * s))
	var dock_rad := int(round(86.0 * s))
	_bottom_dock.custom_minimum_size = Vector2(0, dock_h)
	_bottom_dock.add_theme_stylebox_override("panel", _make_hud_pill_style(dock_rad, int(round(26.0 * s)), int(round(14.0 * s)), HUD_BG, HUD_BORDER))

	var nav_icon_sz := int(round(76.0 * s))
	# Equal hit targets and a shared text size, including English "Achievements".
	var nav_font_sz := roundi(26.0 * s)
	var cell_width := (size.x - dock_side * 2 - 60.0 * s) / _nav_items.size() - 10.0
	for item in _nav_items:
		var title := Loc.tr_key(item["key"])
		while nav_font_sz > 18 and _ui_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, nav_font_sz).x > cell_width:
			nav_font_sz -= 1
	for item in _nav_items:
		(item["btn"] as Button).custom_minimum_size = Vector2(0, dock_h - int(round(24.0 * s)))
		(item["col"] as VBoxContainer).add_theme_constant_override("separation", int(round(6.0 * s)))
		(item["icon"] as TextureRect).custom_minimum_size = Vector2(nav_icon_sz, nav_icon_sz)
		(item["lbl"] as Label).add_theme_font_size_override("font_size", nav_font_sz)

	# Region bar + Toast styling
	_region_bar.add_theme_constant_override("separation", int(round(14.0 * s)))
	_region_pill.add_theme_stylebox_override("panel", _make_hud_pill_style(int(round(38.0 * s)), int(round(34.0 * s)), int(round(16.0 * s)), HUD_BG_STRONG, HUD_BORDER))
	_region_lbl.add_theme_font_size_override("font_size", int(round(32.0 * s)))
	_back_europe_btn.add_theme_font_size_override("font_size", int(round(30.0 * s)))
	_style_hud_button(_back_europe_btn, int(round(38.0 * s)), int(round(26.0 * s)), int(round(16.0 * s)))

	_toast_pill.add_theme_stylebox_override("panel", _make_hud_pill_style(int(round(28.0 * s)), int(round(28.0 * s)), int(round(14.0 * s)), HUD_BG_STRONG, HUD_BORDER_BRIGHT))
	_toast_lbl.add_theme_font_size_override("font_size", int(round(28.0 * s)))

	# Modal sheet buttons
	if _sheet_title:
		_sheet_title.add_theme_font_size_override("font_size", int(round(44.0 * s)))
	if _sheet_close_btn:
		var csz := int(round(82.0 * s))
		_sheet_close_btn.custom_minimum_size = Vector2(csz, csz)
		_sheet_close_btn.add_theme_font_size_override("font_size", int(round(34.0 * s)))
		_style_hud_button(_sheet_close_btn, int(round(24.0 * s)), 0, 0)
	if _sheet_visible and _sheet_container:
		var r_open := _get_sheet_rect(true)
		_sheet_container.custom_minimum_size = r_open.size
		_sheet_container.size = r_open.size
		_sheet_container.position = r_open.position

	_layout_floating_bars()

	if not _zoomed_country.is_empty():
		_camera_zoom = _country_zoom(_zoomed_country)
	_apply_camera_transform()


func _layout_floating_bars() -> void:
	var s := _ui_scale()
	var dock_bottom := maxf(38.0 * s, size.y * 0.028)
	var dock_h := 172.0 * s

	# Position region pill centered gracefully above bottom dock (exact placement from mockup!)
	_region_bar.reset_size()
	var bar_sz := _region_bar.get_combined_minimum_size()
	_region_bar.size = bar_sz
	_region_bar.position = Vector2(
		(size.x - bar_sz.x) * 0.5,
		size.y - dock_bottom - dock_h - bar_sz.y - 38.0 * s
	)

	# Position toast cleanly below top HUD bar
	var top_pad := maxf(34.0 * s, size.y * 0.028)
	_toast_pill.reset_size()
	var max_tw := minf(size.x * 0.86, 780.0 * s)
	_toast_lbl.custom_minimum_size = Vector2(0, 0)
	var t_sz := _toast_pill.get_combined_minimum_size()
	if t_sz.x > max_tw:
		_toast_lbl.custom_minimum_size = Vector2(max_tw - 56.0 * s, 0)
		_toast_pill.reset_size()
		t_sz = _toast_pill.get_combined_minimum_size()
	_toast_pill.size = t_sz
	_toast_pill.position = Vector2((size.x - t_sz.x) * 0.5, top_pad + 104.0 * s)


func _level_text() -> String:
	var start := Loc.Economy.threshold(Loc.level)
	var next := Loc.Economy.threshold(Loc.level+1)
	var prefix := "Рів." if Loc.language=="uk" else "Lv."
	return "%s %d   %d/%d XP" % [prefix,Loc.level,Loc.xp-start,next-start]


func _apply_localized_texts() -> void:
	_gold_lbl.text = Loc.format_number(Loc.gold)
	_level_lbl.text = _level_text()
	_pearl_lbl.text = Loc.format_number(Loc.pearls)
	for item in _nav_items:
		(item["lbl"] as Label).text = Loc.tr_key(item["key"])
		(item["btn"] as Button).accessibility_name = Loc.tr_key(item["key"])
	_refresh_spot_access()


func _refresh_spot_access() -> void:
	_displayed_level = Loc.level
	_update_region_bar_text()
	for spot in UKRAINE_SPOTS:
		var sid: String = spot["id"]
		var entry: Dictionary = _spot_markers[sid]
		var unlocked := Loc.can_fish_at(sid)
		var caption := Loc.tr_key(spot["name_key"])
		if not unlocked:
			caption += "\n" + Loc.tr_key("water_level") % Loc.Economy.WATER_LEVELS[sid]
		entry.lbl.text = caption
		entry.btn.accessibility_name = caption
		entry.btn.texture_normal = TEX_ICON_PIN if unlocked else TEX_ICON_LOCK
		entry.halo.visible = unlocked
	_apply_camera_transform()


func _on_language_changed(_lang: String) -> void:
	_apply_localized_texts()
	_on_viewport_resized()
	if _sheet_visible and not _current_sheet_kind.is_empty():
		_populate_sheet(_current_sheet_kind)


func _apply_visual_settings() -> void:
	# A release from the keepnet can unlock a spot without leaving the map.
	if _displayed_level != Loc.level:
		_refresh_spot_access()
		if _sheet_visible and _current_sheet_kind == "spot":
			_populate_sheet("spot")
	var pending := Loc.achievements.ready(Loc).size()
	_award_count.visible = pending > 0
	_award_count.text = str(pending)
	_gold_lbl.text = Loc.format_number(Loc.gold)
	_level_lbl.text = _level_text()
	_pearl_lbl.text = Loc.format_number(Loc.pearls)
	_atlas_mat.set_shader_parameter("atmosphere", Loc.visual_effects_enabled and not _sheet_visible)


func _setup_fade_overlay() -> void:
	_fade_overlay = ColorRect.new()
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color = Color(0.02, 0.03, 0.05, 1.0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_overlay)


func _fade_in() -> void:
	var tw := create_tween()
	tw.tween_property(_fade_overlay, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _fade_overlay.visible = false)


func _make_icon_rect(tex: Texture2D) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _make_label(txt: String, font_sz: int, col: Color, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", _bold_font if bold else _ui_font)
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	return l


# ---------------------------------------------------------------------------
# Optional automated visual verification hook via CLI args
# ---------------------------------------------------------------------------
func _handle_cli_screenshot_if_requested() -> void:
	var state := ""
	var out_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map-shot="):
			state = arg.trim_prefix("--map-shot=")
		elif arg.begins_with("--shot-out="):
			out_path = arg.trim_prefix("--shot-out=")
	if state.is_empty() or out_path.is_empty():
		return
	Loc.language = "uk"
	_apply_localized_texts()
	_fade_overlay.visible = false
	_fade_overlay.color.a = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	if state in ["germany", "britain"]:
		_zoom_into_country(state, true)
		_country_highlights[state].modulate.a = 1.0
	elif state == "hover":
		_set_hovered_country("ukraine")
		_country_highlights["ukraine"].modulate.a = 1.0
		_dim_amount = 0.42
		_atlas_mat.set_shader_parameter("dim_alpha", _dim_amount)
	elif state == "ukraine":
		_zoom_into_country("ukraine", true)
		_country_highlights["ukraine"].modulate.a = 1.0
		_dim_amount = 0.42
		_atlas_mat.set_shader_parameter("dim_alpha", _dim_amount)
	elif state == "spot":
		_zoom_into_country("ukraine", true)
		_country_highlights["ukraine"].modulate.a = 1.0
		_dim_amount = 0.42
		_atlas_mat.set_shader_parameter("dim_alpha", _dim_amount)
		_selected_spot_id = "dnipro"
		_open_sheet("spot", true)
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_path)
	get_tree().quit(0)
