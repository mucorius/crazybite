extends Control

signal closed

const NAVY := Color("10202ef7")
const EDGE := Color("a78955")
const CREAM := Color("fff3db")
const MUTED := Color("b4c6cf")
const MINT := Color("95e4bf")
const GOLD := Color("ffda8b")

var _normal := UITheme.create_ui_font()
var _bold := UITheme.create_bold_font()


func go_back() -> void:
	closed.emit()


func _t(uk: String, en: String) -> String:
	return uk if Loc.language == "uk" else en


func _image(parent: Node, tex: Texture2D, w: int, h: int) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = tex
	rect.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(w, h)
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _box(parent: Node, horizontal: bool, gap: int = 12) -> BoxContainer:
	var box: BoxContainer = HBoxContainer.new() if horizontal else VBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(box)
	return box


func _panel(parent: Node, color := NAVY, border := EDGE, x := 26, y := 24) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := UITheme.make_panel_style(color, border, 26, 2, x, y)
	style.shadow_size = 6
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _label(parent: Node, caption: String, px: int, color := CREAM, bold := false) -> Label:
	var lbl := Label.new()
	lbl.text = caption
	lbl.add_theme_font_override("font", _bold if bold else _normal)
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(lbl)
	return lbl


func _button(parent: Node, caption: String, action: Callable, primary := false, icon: Texture2D = null, px := 34) -> Button:
	var btn := Button.new()
	btn.focus_mode = FOCUS_NONE
	btn.text = caption
	btn.icon = icon
	btn.add_theme_constant_override("icon_max_width", 56)
	btn.add_theme_constant_override("h_separation", 13)
	btn.add_theme_font_override("font", _bold)
	btn.add_theme_font_size_override("font_size", px)
	btn.custom_minimum_size.y = 96
	btn.size_flags_vertical = SIZE_SHRINK_CENTER
	var bg := Color("f5b444") if primary else NAVY
	var fg := Color("321e0c") if primary else CREAM
	for state in ["normal", "hover", "pressed", "disabled"]:
		var color := bg
		if state == "hover": color = bg.lightened(0.08)
		if state == "pressed": color = bg.darkened(0.13)
		var style := UITheme.make_panel_style(color, GOLD if primary else EDGE, 22, 2, 24, 8)
		style.shadow_size = 0
		btn.add_theme_stylebox_override(state, style)
		btn.add_theme_color_override("font_" + state + "_color" if state != "normal" else "font_color", fg)
	if action.is_valid():
		btn.pressed.connect(action)
	parent.add_child(btn)
	return btn
