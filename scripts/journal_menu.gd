extends "res://scripts/catch_menu.gd"

const BACKGROUNDS := {
	"": "res://assets/backgrounds/lake_camp_night.png",
	"dnipro": "res://assets/backgrounds/dnipro_dawn.png",
	"svitiaz": "res://assets/backgrounds/svitiaz_dawn.png",
	"tisza": "res://assets/backgrounds/loc_tisza_bg.png"
}
const Bites := preload("res://scripts/float_bites.gd")
const Gear := preload("res://scripts/tackle.gd")
const Art := preload("res://scripts/tackle_art.gd")
const BOOK := preload("res://assets/ui/map/nav_journal.png")
const INK := Color("213a36")
const BRONZE := Color("82542b")
const LEATHER := Color("492c21")
const PAPER := Color("f6e8c7")
var water := ""
var _ids: Array
var _preview := false
var _index := -1
var _charts := false
var _guide := false
var _lake := ""
const Chart := preload("res://scripts/depth_chart.gd")
var _page: VBoxContainer
var _scroll: ScrollContainer
var _list_offset := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ids = Catalog.SPECIES.keys() if water.is_empty() else Catalog.WATERS[water]
	var bg := _image(self, load(BACKGROUNDS[water]), 0, 0)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color("c6bdb0")
	_render()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.16)


func go_back() -> void:
	if _guide or _charts:
		_guide = false
		_charts = false
		_render()
	elif _index == -1:
		closed.emit()
	else:
		_index = -1
		_render()


func _visible_species(id: String) -> bool:
	return _preview or Loc.journal.known(water, id)


static func _catchable(id: String) -> bool:
	return Bites.SPECIES.has(id) or Bites.Bottom.SPECIES.has(id)


func _open(index: int) -> void:
	if index < 0 or index >= _ids.size():
		return
	if _index == -1:
		_list_offset = _scroll.scroll_vertical
	_index = index
	_render()


func _step(direction: int) -> void:
	_open(posmod(_index + direction, _ids.size()))


func _toggle_preview() -> void:
	_preview = not _preview
	_list_offset = _scroll.scroll_vertical
	_render()


func _show_guide() -> void:
	_list_offset = _scroll.scroll_vertical
	_guide = true
	_render()


func _render() -> void:
	if _page:
		_page.hide()
		_page.queue_free()
	_page = VBoxContainer.new()
	add_child(_page)
	_page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page.offset_left = 34
	_page.offset_right = -34
	_page.offset_top = 68
	_page.offset_bottom = -68
	_page.add_theme_constant_override("separation", 20)
	var hud := _box(_page, true)
	var back := _t("Карта", "Map") if water.is_empty() else _t("Водойма", "Location")
	if _index != -1 or _charts or _guide:
		back = Loc.tr_key("nav_journal" if water.is_empty() else "species")
	_button(hud, "‹  " + back, go_back).name = "back"
	_box(hud, false)
	var place := _box(_panel(hud, NAVY, EDGE, 28, 12), true)
	var name_key := "spot_" + water + "_name"
	_label(place, _t("Усі водойми", "All waters") if water.is_empty() else Loc.tr_key(name_key), 34, GOLD, true)
	var header := _box(_page, true, 20)
	header.custom_minimum_size.y = 182
	_image(header, BOOK, 106, 106)
	var title := _label(header, Loc.tr_key("nav_journal" if water.is_empty() else "species"), 66, CREAM, true)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color("251912c9"))
	title.size_flags_horizontal = SIZE_EXPAND_FILL

	if _index == -1 and not _charts and not _guide:
		_button(header, _t("Карти глибин","Depth charts"), _show_charts, false, null, 31).name = "charts"
	if Loc.debug_enabled and _index == -1 and not _charts and not _guide:
		_button(header, _t("Перегляд", "Preview"), _toggle_preview, _preview, null, 30).name = "preview"
	var cover := _panel(_page, LEATHER, EDGE, 18, 20)
	var sheet := _panel(cover, PAPER, Color("c79a5b"), 24, 24)
	var body := _box(sheet, false, 12)
	cover.size_flags_vertical = SIZE_EXPAND_FILL
	if _guide:
		var guide := preload("res://scripts/float_guide.gd").new()
		guide.name = "guide"
		guide.size_flags_vertical = SIZE_EXPAND_FILL
		guide.closed.connect(go_back)
		body.add_child(guide)
		return
	if _charts:
		_chart_page(body)
		return
	if _index == -1:
		var guide_btn := _button(body, _t("Посібник з риболовлі", "Fishing guide") + "   ›", _show_guide, true, BOOK)
		guide_btn.name = "open_guide"
		guide_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	var heading := _box(body, true)
	var available := _ids.filter(_catchable)
	var discovered := available.filter(_visible_species)
	var heading_text := _t("Відкрито видів", "Species discovered")
	if _preview:
		heading_text = _t("Перегляд без збереження", "Preview only")
	var count := "%d / %d" % [discovered.size(), available.size()]
	if _index >= 0:
		heading_text = Loc.tr_key("species")
		count = "%02d / %02d" % [_index + 1, _ids.size()]
	_label(heading, heading_text, 39, INK, true).size_flags_horizontal = SIZE_EXPAND_FILL
	_label(heading, count, 32, BRONZE, true)
	_rule(body)
	_scroll = preload("res://scripts/menu_scroll.gd").new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(_scroll)
	var content := _box(_scroll, false, 8)
	content.size_flags_vertical = SIZE_EXPAND_FILL
	if _index == -1:
		for i in _ids.size():
			if i > 0:
				_rule(content)
			_entry(content, i)
		for lake in Catalog.WATERS:
			if water == lake or (water.is_empty() and lake in Loc.secrets):
				_rule(content)
				_mystery(content,lake)
		_scroll.set_deferred("scroll_vertical", _list_offset)
	else:
		content.add_theme_constant_override("separation", 12)
		_detail(content, Catalog.SPECIES[_ids[_index]])
		if _ids.size() > 1:
			_rule(body)
			var nav := _box(body, true, 24)
			var prev := _button(nav, "‹  " + _t("Попередня", "Previous"), _step.bind(-1))
			var next := _button(nav, _t("Наступна", "Next") + "  ›", _step.bind(1))
			prev.name = "prev"
			next.name = "next"
			prev.size_flags_horizontal = SIZE_EXPAND_FILL
			next.size_flags_horizontal = SIZE_EXPAND_FILL
	content.modulate.a = 0.0
	content.create_tween().tween_property(content, "modulate:a", 1.0, 0.15)


func _rule(parent: Node) -> void:
	var line := ColorRect.new()
	line.custom_minimum_size.y = 2
	line.color = Color("ae844988")
	parent.add_child(line)


func _entry(parent: Node, index: int) -> void:
	var id: String = _ids[index]
	var item: Dictionary = Catalog.SPECIES[id]
	var known := _visible_species(id)
	var button := Button.new()
	button.name = id if known else "unknown_%d" % index
	button.flat = true
	button.focus_mode = FOCUS_NONE
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.custom_minimum_size.y = 190
	button.size_flags_vertical = SIZE_EXPAND_FILL
	button.pressed.connect(_open.bind(index))
	for state in ["hover", "pressed"]:
		var style := UITheme.make_panel_style(Color("d8b57655"), Color.TRANSPARENT, 20, 0, 0, 0)
		style.shadow_size = 0
		button.add_theme_stylebox_override(state, style)
	parent.add_child(button)
	var row := _box(button, true, 20)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	_fish(row, index, 366, 184)
	var text := _box(row, false, 6)
	text.mouse_filter = MOUSE_FILTER_IGNORE
	if not known:
		_label(text, _t("Невідома риба", "Unknown fish"), 38, INK, true)
		var hint := _t("Як ловити", "Fishing tips") if _catchable(id) else _t("Поки недоступна", "Not catchable yet")
		_label(text, hint, 31, BRONZE)
		_label(row, "›", 58, BRONZE, true)
		return
	_label(text, _t(item.uk, item.en), 39, INK, true)
	_label(text, item.latin, 31, BRONZE)
	_personal_best(text, id, true)
	_label(row, "›", 58, BRONZE, true)


class TrophyStar extends Control:
	func _draw() -> void:
		var points := PackedVector2Array()
		var centre := size * 0.5
		for i in 10:
			var radius := 0.45 if i % 2 == 0 else 0.22
			points.append(centre + Vector2.UP.rotated(i * PI / 5.0) * size.x * radius)
		draw_colored_polygon(points, Color("f5ac30"))
		for i in range(0, 10, 2):
			draw_colored_polygon([centre, points[i], points[(i+9)%10]], Color("ffe28a"))
		points.append(points[0])
		draw_polyline(points, Color("864911"), 3.0, true)


func _personal_best(parent: Node, id: String, compact := false) -> void:
	# Preview can reveal the picture, never a record in an undiscovered entry.
	if not Loc.journal.known(water, id): return
	var grams: int = Loc.journal.best_grams.get(id, 0)
	var trophy := id in Loc.achievements.species or Loc.Economy.trophy(id, grams)
	if not trophy and grams == 0: return
	var row := _box(parent, true, 10)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	if compact: row.alignment = BoxContainer.ALIGNMENT_BEGIN
	if trophy:
		var star := TrophyStar.new()
		star.name = "trophy_star"
		var side := 36 if compact else 46
		star.custom_minimum_size = Vector2(side, side)
		star.size_flags_vertical = SIZE_SHRINK_CENTER
		star.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(star)
	var text := _t("Трофей", "Trophy")
	# Older saves can prove a trophy without its exact weight. Don't label
	# a smaller fish as the personal best in that case.
	if grams > 0 and (not trophy or Loc.Economy.trophy(id, grams)):
		text = _t("Мій рекорд", "Personal best") + "  ·  " + _exact_weight(grams)
	_label(row, text, 30 if compact else 36, INK, true).name = "personal_best"


func _mystery(parent: Node, place: String) -> void:
	var panel := _panel(parent, Color("352f38"), Color("aa7741"), 26, 18)
	panel.name = "mystery"
	panel.custom_minimum_size.y = 172
	var row := _box(panel, true, 28)
	if place in Loc.secrets:
		var rare: Dictionary = Loc.Economy.SECRETS[place]
		_fish_image(row,rare.id,260,116,rare.tint)
		var info := _box(row,false,6)
		_label(info,_t(rare.uk,rare.en),39,GOLD,true)
		var base: Dictionary = Catalog.SPECIES[rare.id]
		var note := _label(info, _t(base.spot[0], base.spot[1]), 30, CREAM)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	_label(row, "✦  ?  ✦", 46, GOLD, true).custom_minimum_size.x = 244
	_label(row, _t("Загадкова риба", "Mystery fish"), 40, CREAM, true)


func _habitat_names(id: String) -> String:
	var names: PackedStringArray = []
	for lake in Catalog.WATERS:
		if id in Catalog.WATERS[lake]:
			names.append(Loc.tr_key("spot_" + lake + "_name"))
	return "   •   ".join(names)


func _detail(parent: Node, item: Dictionary) -> void:
	var id: String = _ids[_index]
	var known := _visible_species(id)
	var title := _t(item.uk, item.en) if known else _t("Невідома риба", "Unknown fish")
	_label(parent, title, 53, INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if known:
		_label(parent, item.latin, 33, BRONZE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif _catchable(id):
		_label(parent, _t("Спіймайте рибу, щоб відкрити назву", "Catch this fish to reveal its name"), 32, BRONZE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fish(parent, _index, 0, 312)
	_personal_best(parent, id)
	_label(parent, _habitat_names(id), 33, INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for field in ["mark", "spot"]:
		_rule(parent)
		var heading := _t("Особливості", "Distinctive features")
		if field == "spot":
			heading = _t("Як ловити", "Fishing tips") if _catchable(id) else _t("Поки недоступна", "Not catchable yet")
		_label(parent, heading, 36, BRONZE, true)
		var note := _label(parent, _t(item[field][0], item[field][1]), 36, INK)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _catchable(id):
		var rows := _box(_panel(parent, Color("e9d8b0"),Color("c79a5b"),24,12),false,5)
		if id in Bites.SPECIES: _method(rows, Bites.SPECIES[id], false)
		if id in Bites.Bottom.SPECIES: _method(rows, Bites.Bottom.SPECIES[id], true)


# Use the same first-choice hook and bait weights as the bite engine.
# Browsing hints never records a catch or reveals a locked illustration.
func _method(parent: Node, fish: Dictionary, feeder: bool) -> void:
	var bait := ""
	for key in fish.bait:
		if fish.bait[key] > fish.bait.get(bait, 0): bait = key
	var food: Dictionary = Gear.ITEMS[bait]
	var hook := str(fish.hooks[0]) if feeder else str(Gear.ITEMS[fish.hooks[0]].size)
	var method := _t("Фідер","Feeder") if feeder else _t("Поплавок","Float")
	var row := _box(parent,true,16)
	row.name = "feeder_hint" if feeder else "float_hint"
	_label(row,method,34,INK,true).custom_minimum_size.x = 244
	_label(row,_t("№","#") + hook,34,BRONZE,true).custom_minimum_size.x = 152
	var icon: Texture2D = Art.bottom_art("bleak") if bait == Gear.LIVE else Art.sprite(food.sprite)
	_image(row,icon,94,76)
	_label(row,_t(food.label[0],food.label[1]),34,INK,true).size_flags_horizontal = SIZE_EXPAND_FILL


func _fish(parent: Node, index: int, w: int, h: int) -> void:
	var id: String = _ids[index]
	_fish_image(parent,id,w,h,Color.WHITE if _visible_species(id) else Color.BLACK)

func _show_charts() -> void:
	_list_offset = _scroll.scroll_vertical
	_charts = true
	_lake = water
	if _lake.is_empty():
		for place in Catalog.WATERS:
			if Loc.tackle.has_item("chart_" + place):
				_lake = place
				break
		if _lake.is_empty(): _lake = "dnipro"
	_render()


func _select_chart(place: String) -> void:
	_lake = place
	_render()


func _chart_page(body: VBoxContainer) -> void:
	body.alignment = BoxContainer.ALIGNMENT_BEGIN
	body.add_theme_constant_override("separation",24)
	_label(body, _t("Карти глибин","Depth charts"), 48, INK, true)
	if water.is_empty():
		var tabs := _box(body,true)
		for place in Catalog.WATERS:
			var short_name: String = {"dnipro":_t("Дніпро","Dnipro"),"tisza":_t("Тиса","Tisza"),"svitiaz":_t("Світязь","Svitiaz")}[place]
			var tab := _button(tabs,short_name,_select_chart.bind(place),place==_lake,null,32)
			tab.name = "chart_" + place
			tab.size_flags_horizontal = SIZE_EXPAND_FILL
	_rule(body)
	var name_text := Loc.tr_key("spot_" + _lake + "_name")
	_label(body,name_text,40,INK,true)
	if not Loc.tackle.has_item("chart_" + _lake):
		_image(body,preload("res://assets/ui/map/icon_lock.png"),0,164)
		var message := _t("Купіть карту цієї водойми в магазині в розділі «Карти глибин».","Find this chart in the Depth charts section of the shop.")
		var hint := _label(body,message,36,BRONZE)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	var unit := _t(" м"," m")
	var legend := _box(body,true)
	_label(legend,_t("↓  Глибина, м","↓  Depth, m"),30,INK,true).size_flags_horizontal = SIZE_EXPAND_FILL
	_label(legend,_t("Дальність закидання, м  →","Casting distance, m  →"),30,INK,true)
	var graph := Chart.new()
	graph.name = "profile"
	graph.custom_minimum_size.y = 420
	graph.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(graph)
	var marks := _box(body,true)
	var prev := _button(marks,"−",func(): graph.seek(graph.distance-1),false,null,48)
	var readout := _label(marks,"",36,INK,true)
	readout.size_flags_horizontal = SIZE_EXPAND_FILL
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var next := _button(marks,"+",func(): graph.seek(graph.distance+1),false,null,48)
	graph.selected.connect(func(m: int,dm: int):
		var depth := ("%.1f" % (dm*.1)).replace(".",_t(",","."))
		readout.text = _t("Закид ","Cast ") + str(m) + unit + _t("   •   Дно ","   •   Depth ") + depth + unit
		prev.disabled = m == 0
		next.disabled = m == graph.extent
	)
	graph.distance = Loc.tackle.distance_m
	graph.configure(_lake)
	var tip := _t("Гортайте карту вбік. Торкніться точки, щоб дізнатися глибину.","Swipe sideways to scroll. Tap a point to check its depth.")
	if _lake == "tisza":
		tip += _t(" Закид під кутом 45° за течією."," Casts run 45° downstream.")
	_label(body,tip,30,BRONZE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
