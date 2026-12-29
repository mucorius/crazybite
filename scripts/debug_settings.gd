extends PanelContainer

# Shared by the map and title screen. Loc also checks permissions at commit time.
var _scale: float
var _font: Font
var _gold: LineEdit
var _pearls: LineEdit
var _hour: LineEdit
var _minute: LineEdit
var _weather_buttons: Array[Button] = []
var _apply: Button
var _time_dirty := false


func setup(s: float, font: Font) -> void:
	name = "DebugSettings"
	_scale = s
	_font = font
	add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color("18222e"), UITheme.COL_BORDER_SUBTLE, int(22*s), 2, int(26*s), int(24*s)))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", int(18*s))
	add_child(body)
	var balances := _row(body)
	_gold = _balance(balances, "debug_gold", preload("res://assets/ui/map/icon_gold.png"))
	_pearls = _balance(balances, "debug_pearls", preload("res://assets/ui/map/icon_pearl.png"))
	var time := _row(body)
	var title := _label(Loc.tr_key("debug_time"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time.add_child(title)
	_hour = _number(time, 2)
	time.add_child(_label(":"))
	_minute = _number(time, 2)
	_preset(time, "06:00", Loc.DAY_START, preload("res://assets/ui/map/icon_sun.png"))
	_preset(time, "20:00", Loc.NIGHT_START, preload("res://assets/ui/map/icon_moon.png"))
	var weather := _row(body)
	weather.add_child(_label(Loc.tr_key("debug_weather")))
	var group := ButtonGroup.new()
	for key in ["weather_auto", "weather_clear", "weather_rain"]:
		var btn := _button(Loc.tr_key(key))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.toggle_mode = true
		btn.button_group = group
		btn.add_theme_color_override("font_pressed_color", UITheme.COL_TEXT_GOLD)
		btn.pressed.connect(func(): _apply.text = Loc.tr_key("debug_apply"))
		weather.add_child(btn)
		_weather_buttons.append(btn)
	_apply = _button(Loc.tr_key("debug_apply"))
	var accent := UITheme.make_panel_style(UITheme.COL_AMBER, UITheme.COL_BORDER_GOLD, int(18*s), 1)
	for state in ["normal", "hover", "pressed"]:
		_apply.add_theme_stylebox_override(state, accent)
	_apply.add_theme_color_override("font_color", UITheme.COL_TEXT_DARK)
	_apply.add_theme_color_override("font_hover_color", UITheme.COL_TEXT_DARK)
	_apply.add_theme_color_override("font_pressed_color", UITheme.COL_TEXT_DARK)
	_apply.pressed.connect(_commit)
	body.add_child(_apply)
	Loc.clock_changed.connect(_clock_tick)
	_reload()


func toggle(enabled: bool) -> void:
	Loc.set_debug_enabled(enabled)
	_reload()
	if visible:
		# The scroll range is not updated until the card has been laid out.
		await RenderingServer.frame_post_draw
		if is_inside_tree() and visible:
			var scroll := get_parent().get_parent() as ScrollContainer
			if scroll:
				scroll.ensure_control_visible(_apply)


func _reload() -> void:
	visible = Loc.debug_enabled
	_gold.text = str(Loc.gold)
	_pearls.text = str(Loc.pearls)
	_weather_buttons[Loc.debug_weather].button_pressed = true
	_time_dirty = false
	_show_time(Loc.minutes)
	_apply.text = Loc.tr_key("debug_apply")


func _clock_tick(minutes: int) -> void:
	if not _time_dirty and not _hour.has_focus() and not _minute.has_focus():
		_show_time(minutes)


func _show_time(minutes: int) -> void:
	_hour.text = "%02d" % (minutes / 60)
	_minute.text = "%02d" % (minutes % 60)


func _valid(field: LineEdit, limit: int) -> bool:
	var value := field.text
	return value.is_valid_int() and value.to_int() >= 0 and value.to_int() <= limit


func _commit() -> void:
	if not Loc.debug_enabled:
		return
	for field in [_gold, _pearls, _hour, _minute]:
		var limit := 23 if field == _hour else (59 if field == _minute else Loc.MAX_BALANCE)
		if not _valid(field, limit):
			_apply.text = Loc.tr_key("debug_invalid")
			field.grab_focus()
			field.select_all()
			return
	var minutes := _hour.text.to_int() * 60 + _minute.text.to_int() if _time_dirty else -1
	var weather := _weather_buttons.find(_weather_buttons[0].button_group.get_pressed_button())
	if Loc.apply_debug_values(_gold.text.to_int(), _pearls.text.to_int(), minutes, weather):
		get_viewport().gui_release_focus()
		_reload()
		_apply.text = Loc.tr_key("debug_saved")


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(14 * _scale))
	parent.add_child(row)
	return row


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", int(31 * _scale))
	label.add_theme_color_override("font_color", UITheme.COL_TEXT_MAIN)
	return label


func _balance(parent: Control, key: String, icon: Texture2D) -> LineEdit:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var row := _row(box)
	var pic := TextureRect.new()
	pic.texture = icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2.ONE * 43 * _scale
	row.add_child(pic)
	row.add_child(_label(Loc.tr_key(key)))
	return _number(box, 9)


func _number(parent: Control, digits: int) -> LineEdit:
	var field := LineEdit.new()
	field.max_length = digits
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.select_all_on_focus = true
	field.custom_minimum_size = Vector2(102 if digits == 2 else 260, 86) * _scale
	field.add_theme_font_override("font", _font)
	field.add_theme_font_size_override("font_size", int(36 * _scale))
	field.add_theme_color_override("font_color", UITheme.COL_TEXT_GOLD)
	for state in ["normal", "focus"]:
		var border := UITheme.COL_BORDER_GOLD if state == "focus" else Color("506071")
		field.add_theme_stylebox_override(state, UITheme.make_panel_style(
			Color("0c151f"), border, int(16*_scale), 2, int(9*_scale), int(8*_scale)))
	field.text_changed.connect(func(_value: String):
		if digits == 2:
			_time_dirty = true
		_apply.text = Loc.tr_key("debug_apply")
	)
	parent.add_child(field)
	return field


func _button(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = 86 * _scale
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", int(30 * _scale))
	btn.add_theme_constant_override("icon_max_width", int(40 * _scale))
	var style := UITheme.make_panel_style(Color("263748"), Color("506071"), int(18*_scale), 1, int(16*_scale), int(10*_scale))
	style.shadow_size = 3
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", UITheme.make_panel_style(Color("37485b"), UITheme.COL_BORDER_GOLD, int(18*_scale)))
	btn.add_theme_color_override("font_color", UITheme.COL_TEXT_MAIN)
	return btn


func _preset(parent: Control, text: String, minutes: int, icon: Texture2D) -> void:
	var btn := _button(text)
	btn.icon = icon
	btn.pressed.connect(func():
		_time_dirty = true
		_show_time(minutes)
		_apply.text = Loc.tr_key("debug_apply")
	)
	parent.add_child(btn)
