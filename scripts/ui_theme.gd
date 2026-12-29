class_name UITheme
extends RefCounted

const COL_BG_GLASS := Color(0.085, 0.062, 0.048, 0.84)
const COL_BG_GLASS_STRONG := Color(0.095, 0.068, 0.050, 0.94)
const COL_BG_CARD := Color(0.145, 0.102, 0.072, 0.88)
const COL_BG_CARD_HOVER := Color(0.195, 0.138, 0.096, 0.94)

const COL_BORDER_SUBTLE := Color(0.82, 0.64, 0.38, 0.34)
const COL_BORDER_GOLD := Color(0.95, 0.72, 0.34, 0.78)

const COL_AMBER := Color(0.90, 0.56, 0.18, 1.0)
const COL_AMBER_HOVER := Color(0.98, 0.66, 0.26, 1.0)

const COL_TEXT_MAIN := Color(0.98, 0.95, 0.89, 1.0)
const COL_TEXT_MUTED := Color(0.80, 0.75, 0.68, 0.90)
const COL_TEXT_GOLD := Color(1.0, 0.84, 0.48, 1.0)
const COL_TEXT_DARK := Color(0.14, 0.08, 0.03, 1.0)


static func make_panel_style(
	bg: Color = COL_BG_GLASS,
	border: Color = COL_BORDER_SUBTLE,
	radius: int = 24,
	border_width: int = 2,
	pad_h: int = 20,
	pad_v: int = 14
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 5)
	return sb


static func privacy_section(scale_factor: float) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = "Privacy"
	section.add_theme_constant_override("separation", int(16 * scale_factor))
	var toggle := Button.new()
	toggle.text = Loc.tr_key("privacy_title")
	toggle.toggle_mode = true
	toggle.custom_minimum_size.y = 90 * scale_factor
	toggle.add_theme_font_override("font", create_bold_font())
	toggle.add_theme_font_size_override("font_size", int(32 * scale_factor))
	style_glass_button(toggle)
	section.add_child(toggle)
	var policy := Label.new()
	policy.text = Loc.tr_key("privacy_text")
	policy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	policy.add_theme_font_override("font", create_ui_font())
	policy.add_theme_font_size_override("font_size", int(30 * scale_factor))
	policy.add_theme_color_override("font_color", COL_TEXT_MAIN)
	policy.visible = false
	section.add_child(policy)
	toggle.toggled.connect(policy.set_visible)
	return section


static func cast_credit() -> Label:
	var credit := Label.new()
	var title := "Звук закидання · адаптовано" if Loc.language == "uk" else "Cast sound · adapted"
	credit.text = title + " · Lake fishing.wav · juskiddink · CC BY 4.0"
	credit.text += "\nfreesound.org/s/102828/  ·  creativecommons.org/licenses/by/4.0/"
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit.add_theme_font_override("font", create_ui_font())
	credit.add_theme_font_size_override("font_size", 25)
	credit.add_theme_color_override("font_color", COL_TEXT_MUTED)
	return credit


static func make_sheet_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_BG_GLASS_STRONG
	sb.border_color = COL_BORDER_GOLD
	sb.border_width_top = 3
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 0
	sb.corner_radius_top_left = 34
	sb.corner_radius_top_right = 34
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 34
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, -6)
	return sb


static func style_glass_button(btn: Button, radius: int = 20, pad_h: int = 14, pad_v: int = 12) -> void:
	var normal := make_panel_style(COL_BG_CARD, COL_BORDER_SUBTLE, radius, 1, pad_h, pad_v)
	normal.shadow_size = 4
	var hover := make_panel_style(COL_BG_CARD_HOVER, COL_BORDER_GOLD, radius, 2, pad_h, pad_v)
	hover.shadow_size = 6
	var pressed := make_panel_style(Color(0.09, 0.06, 0.04, 0.95), COL_BORDER_GOLD, radius, 2, pad_h, pad_v)
	pressed.shadow_size = 2
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", COL_TEXT_MAIN)
	btn.add_theme_color_override("font_hover_color", COL_TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", COL_TEXT_GOLD)
	btn.add_theme_color_override("font_focus_color", COL_TEXT_GOLD)


static func create_ui_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Noto Sans", "Roboto", "DejaVu Sans", "Liberation Sans", "sans-serif"])
	font.font_weight = 500
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return font


static func create_bold_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Noto Sans", "Roboto", "DejaVu Sans", "Liberation Sans", "sans-serif"])
	font.font_weight = 800
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return font
