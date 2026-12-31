extends "res://scripts/catch_menu.gd"

const Tackle := preload("res://scripts/tackle.gd")
const WORKSHOP := preload("res://assets/tackle/workshop.png")
const RIGGING_MAT := preload("res://assets/tackle/rigging_mat.png")
const Art := preload("res://scripts/tackle_art.gd")
const COIN := preload("res://assets/ui/map/icon_gold.png")
const BAG := preload("res://assets/ui/map/nav_tackle.png")
const FLOAT_GEAR := ["rod","float","reel","line"]
const BOTTOM_GEAR := ["rod","reel","line","terminal"]
const EXTRAS := ["hook","leader","bait","feed","accessory","landing","keepnet","scale","chart"]
const SLOT_LABELS := {
	"leader":["Повідці з гачком","Hooklengths"], "terminal":["Монтаж","Feeders & leads"], "accessory":["Аксесуари","Accessories"],
	"feed": ["Прикормка", "Groundbait"],
	"chart": ["Карти глибин", "Depth charts"],
	"rod": ["Вудилище", "Rod"], "reel": ["Котушка", "Reel"],
	"line": ["Волосінь", "Line"], "float": ["Поплавець", "Float"], "hook": ["Гачок", "Hook"],
	"bait": ["Наживки", "Bait"], "keepnet": ["Садки", "Keepnets"], "scale": ["Ваги", "Scales"], "landing":["Підсаки","Landing nets"]
}

enum Mode { SHOP, INVENTORY, SHORE }
var mode := Mode.SHOP
var _method := 0
var _warehouse := false
var _slot := "rod"
var _choosing := false
var _rig_list := false
const CATCH_PAGE_SIZE := 20
var _catch_page := 0
var _catch_list := false
var _page: VBoxContainer
var _dialog: ColorRect
var _scroll: ScrollContainer


func _ready() -> void:
	if _building() and Loc.tackle.is_feeder(): _method = 2
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	if mode == Mode.INVENTORY:
		# Only the plain fabric stretches on taller screens. Keep the reel and floats in proportion.
		var mat := NinePatchRect.new()
		mat.texture = RIGGING_MAT
		mat.patch_margin_top = 610
		mat.patch_margin_left = 40
		mat.patch_margin_right = 600
		mat.patch_margin_bottom = 390
		mat.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(mat)
		var fit_mat := func():
			var ratio := minf(size.x / RIGGING_MAT.get_width(), 1.15)
			mat.scale = Vector2.ONE * ratio
			mat.size = size / ratio
		resized.connect(fit_mat)
		fit_mat.call()
	elif mode == Mode.SHOP:
		var bg := _image(self, WORKSHOP, 0, 0)
		bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var shade := GradientTexture2D.new()
	shade.fill_to = Vector2(0, 1)
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.0, 0.1, 0.24, 1.0])
	shade.gradient.colors = PackedColorArray([Color("070f1c99"), Color("21130000"), Color("120f1766"), Color("100f1677")])
	if mode == Mode.INVENTORY:
		shade.gradient.colors = PackedColorArray([Color("06122135"), Color("06122100"), Color("06122100"), Color("06122125")])
	elif mode == Mode.SHORE:
		shade.gradient.colors = PackedColorArray([Color("051623aa"), Color("05162345"), Color("06142269"), Color("051525aa")])
	var overlay := _image(self, shade, 0, 0)
	overlay.stretch_mode = TextureRect.STRETCH_SCALE
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_render()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.16)


func go_back() -> void:
	if is_instance_valid(_dialog):
		_dialog.queue_free()
		_dialog = null
	elif _choosing or _rig_list or _catch_list:
		_catch_list = false
		_rig_list = false
		_choosing = false
		_render()
	else:
		closed.emit()


func _slot_name(slot: String) -> String:
	if _method == 2 and slot == "line": return _t("Шнури","Braid")
	if slot=="hook" and not _building(): return _t("Гачки","Hooks")
	if slot=="leader" and _building(): return _t("Повідець","Hooklength")
	return _t(SLOT_LABELS[slot][0], SLOT_LABELS[slot][1])


func _num(value: float) -> String:
	return str(value).replace(".", _t(",", "."))


func _diameter(n: int) -> String:
	return _t("0,", "0.") + "%02d" % n


func _title(id: String) -> String:
	if id in Tackle.MIXES: return _t("Прикормка FG", "FG Groundbait")
	var item: Dictionary = Tackle.ITEMS[id]
	if item.get("bottom",false) and item.has("label"): return _t(item.label[0],item.label[1])
	if item.slot == "leader": return _t("Повідець №","Hooklength #") + str(item.size)
	match id:
		"whip": return _t("Махова вудка", "Whip pole")
		"bolo": return _t("Болонська вудка", "Bolognese rod")
		"stick": return _t("Поплавець «Голка»", "Stick float")
		"pear": return _t("Поплавець «Груша»", "Pear float")
	match item.slot:
		"chart": return Loc.tr_key("spot_" + item.water + "_name")
		"keepnet": return _t("Садок  ","Keepnet  ") + str(item.kg) + _t(" кг"," kg")
		"landing": return _t("Малий підсак","Small landing net") if id=="landing_small" else _t("Великий підсак","Large landing net")
		"scale": return _t("Електронні ваги","Digital scales")
		"bait", "feed", "accessory": return _t(item.label[0], item.label[1])
		"reel": return _slot_name("reel") + " " + str(item.size)
		"hook":
			if id == "hook6": return _t("Короповий №6", "Carp hook #6")
			return _slot_name("hook") + " №" + str(item.size)
		"line":
			var kind := _t("Шнур", "Braid") if item.type == "braid" else _slot_name("line")
			return kind + "  " + _diameter(item.diameter) + _t(" мм", " mm")
	return ""


func _detail(id: String) -> String:
	var item: Dictionary = Tackle.ITEMS[id]
	if item.get("bottom",false):
		match item.slot:
			"rod":
				if id=="wels": return _t("Склопластик • посилені кільця • гумове руків’я","Fibreglass • reinforced guides • rubber grip")
				return _t("Карбон • корок та EVA • три вершинки","Carbon • cork & EVA • three tips")
			"reel":
				return _t("%s см/оберт • %s м/с","%s cm/turn • %s m/s") % [_num(item.pickup_cm),_num(snappedf(Tackle.retrieve_speed(id),.01))] + "\n" + _t("%s∶1  •  %d г  •  фрикціон %d кг","%s∶1  •  %d g  •  drag %d kg") % [_num(item.ratio),item.mass,item.drag]
			"leader":
				return _t(item.target[0],item.target[1]) + "\n" + _t("Ø%s мм · %d см · %s кг","Ø%s mm · %d cm · %s kg") % [_diameter(item.diameter),item.cm,_num(item.load)] + "\n" + _t("%d у пачці  •  Запас %d","Pack of %d  •  Stock %d") % [item.pack,Loc.tackle.quantity(id)]
			"terminal":
				if id=="lead150": return _t("Для Wels 300 • без корму","Wels 300 • no groundbait")
				if not item.dose: return _t("Без корму • вільний хід шнура","No feed • line runs freely")
				var water := _t("Тиха вода","Still water") if id == "cage30" else (_t("Помірна течія","Gentle current") if id == "cage50" else _t("Сильна течія","Strong current"))
				return water + "\n" + _t("+%d г корму • разом %d г","+%d g mix • %d g loaded") % [item.dose,item.dose+item.mass]
			"accessory":
				if id == "fork": return _t("Обов’язковий для фідера й сомового вудилища. Купується один раз.","Required for feeder and wels rods. Buy once for both.")
				return _t("Причепіть після закиду. Дзвонить, коли клює риба.","Clip on after casting. Rings on a bite.")
	if id == Tackle.LIVE:
		return _t("Сом • №2, 2/0, 4/0, 5/0\n5 × 25 г • Запас %d","Wels • #2, 2/0, 4/0, 5/0\n5 × 25 g • Stock %d") % Loc.tackle.quantity(id)
	match item.slot:
		"accessory": return _t("Для замішування прикормки","For mixing groundbait")
		"feed":
			var effect := _t("для мирної риби","coarse fish")
			if id == "feed_carp": effect = _t("важка донна суміш","heavy bottom mix")
			if id == "feed_bream": effect = _t("для білої риби","also attracts roach")
			var mix_name := _t(item.label[0],item.label[1])
			if Loc.tackle.is_feeder():
				var dose := Loc.tackle.dose()
				if not dose: dose = 20
				return mix_name + _t(" • 1 кг • %d × %d г\nЗапас %d"," • 1 kg • %d × %d g\nStock %d") % [floori(float(Tackle.BAG_G)/dose),dose,Loc.tackle.quantity(id)]
			return mix_name + "  ·  " + effect + "\n" + _t("1 кг  •  %d куль  •  Запас %d","1 kg  •  %d balls  •  Stock %d") % [Tackle.BALLS_PER_BAG,Loc.tackle.quantity(id)]
		"chart": return _t("Карта глибин у щоденнику", "Depth chart in your journal")
		"keepnet":
			if id == "net5": return _t("Стартовий садок","Starter keepnet")
			return _t("Один активний садок","One active keepnet")
		"landing": return _t("Для риби легшої за 10 кг","For fish under 10 kg") if id=="landing_small" else _t("Для риби будь-якої ваги","For fish of any weight")
		"scale": return _t("Точна вага кожної риби","Weigh every fish to the gram")
		"bait", "hook":
			if id == Tackle.BREAD:
				return _t("Дрібна плітка й верховодка\nСвітязь і Дніпро", "Small roach and bleak\nLake Svitiaz and the Dnipro")
			if id in ["hook2", "hook_half"]:
				return _t("Лише для донки", "Bottom tackle only") + "  ×" + str(Loc.tackle.quantity(id))
			var stock := _t("У запасі %d", "Stock %d") % Loc.tackle.quantity(id)
			if not _building():
				return (_t("%d шт. у пачці", "Pack of %d") % Tackle.pack_size(id)) + "  •  " + stock
			return stock
		"rod":
			return _t("Телескопічна  •  ","Telescopic  •  ") + str(item.length_m) + _t(" м"," m")
		"line":
			var kind := _t("Плетений", "Braided") if item.type == "braid" else _t("Монофільна", "Monofilament")
			return kind + "  •  " + _num(item.load) + _t(" кг", " kg")
		"reel":
			return _num(item.pickup_cm) + _t(" см/оберт", " cm/turn") + "  •  " + _num(snappedf(Tackle.retrieve_speed(id),.1)) + _t(" м/с", " m/s")
		"float": return _t("Вантажність  ", "Capacity  ") + _num(item.weight) + _t(" г", " g")
	return ""


func _building() -> bool:
	return mode == Mode.SHORE or (mode == Mode.INVENTORY and not _warehouse)


func _inventory_view(warehouse: bool) -> void:
	if _warehouse == warehouse: return
	_warehouse = warehouse
	_method = 2 if Loc.tackle.is_feeder() else 0
	_slot = "rod"
	_render()


func _select_slot(slot: String) -> void:
	_slot = slot
	_choosing = _building()
	_render()


func _select_method(index: int) -> void:
	if index not in [0,2,3] or (index == 3 and _building()): return
	_method = index
	if not _building():
		_slot = "hook" if index == 3 else "rod"
	elif Loc.tackle.is_feeder() != (index == 2):
		Loc.tackle.switch_method(index == 2)
		Loc.save_settings()
	_render()


func _method_name(index: int) -> String:
	return [_t("Поплавок", "Float"), _t("Спінінг", "Spinning"), _t("Фідер", "Feeder"), _t("Спорядження","Gear")][index]


func _method_tabs(parent: Node) -> void:
	var types := _box(_panel(parent, NAVY, EDGE, 10, 10), true, 10)
	for index in ([0,2] if _building() else [0,2,3]):
		var tab := _button(types, _method_name(index), _select_method.bind(index), false, null, 33)
		tab.name = "method_" + str(index)
		tab.custom_minimum_size.y = 80
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.add_theme_constant_override("icon_max_width", 36)
		var selected: bool = _method == index
		var style := UITheme.make_panel_style(Color("394043") if selected else Color.TRANSPARENT, GOLD, 20, 2 if selected else 0, 10, 8)
		style.shadow_size = 0
		tab.add_theme_stylebox_override("normal", style)
		tab.add_theme_color_override("font_color", GOLD if selected else MUTED)


func _header() -> void:
	var shore := mode == Mode.SHORE
	var hud := _box(_page, true)
	var back := _t("Карта", "Map")
	if shore:
		back = Loc.tr_key("my_tackle") if _choosing or _rig_list or _catch_list else _t("До водойми", "Back to water")
	if not shore and (_catch_list or _choosing or _rig_list): back = Loc.tr_key("nav_tackle")
	_button(hud, "‹  " + back, go_back).name = "back"
	_box(hud, false)
	if mode == Mode.SHOP:
		var purse := _box(_panel(hud, NAVY, EDGE, 24, 10), true)
		_image(purse, COIN, 62, 62)
		_label(purse, Loc.format_number(Loc.gold), 40, CREAM, true)
	elif not _choosing and not _rig_list and not _catch_list:
		var mass := _weight(Loc.kept_grams())
		var limit := str(Tackle.ITEMS[Loc.tackle.active_net].kg) + _t(" кг"," kg")
		var net := _button(hud,_t("Садок","Keepnet")+"  ·  "+mass+" / "+limit,_show_catch,false,null,28)
		net.name = "my_catch"
		if _bold.get_string_size(net.text,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x > 337:
			net.text = _t("Садок","Keepnet")+"\n"+mass+" / "+limit
		if _building():
			_button(hud, _t("Комплекти", "Saved rigs"), _show_rigs).name = "rigs"
	var banner := _box(_page, true)
	banner.custom_minimum_size.y = 126 if shore else (230 if mode == Mode.INVENTORY else 174)
	var heading := Loc.tr_key("nav_shop" if mode == Mode.SHOP else "nav_tackle")
	if shore:
		heading = Loc.tr_key("my_tackle")
	if _choosing: heading = _slot_name(_slot)
	if _catch_list: heading = _t("Мій улов","My catch")
	if _rig_list:
		heading = _t("Комплекти", "Saved rigs")
	var captions := _box(banner, false, 12) if mode == Mode.INVENTORY else banner
	var title := _label(captions, heading, 72 if mode == Mode.INVENTORY else 68, CREAM, true)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color("160f0ad0"))
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	if _catch_list or _choosing or _rig_list: return
	if mode == Mode.INVENTORY:
		var views := _box(_page,true,14)
		for warehouse in [false,true]:
			var text := _t("Усі речі","All gear") if warehouse else _t("Зібрати снасть","Build rig")
			var item := _button(views,text,_inventory_view.bind(warehouse),_warehouse==warehouse)
			item.name = "all_gear" if warehouse else "build_rig"
			item.size_flags_horizontal = SIZE_EXPAND_FILL
	_method_tabs(_page)
	if not _building():
		var tabs := GridContainer.new()
		tabs.columns = 3 if _method == 3 else 4
		tabs.add_theme_constant_override("h_separation",10)
		tabs.add_theme_constant_override("v_separation",10)
		_page.add_child(tabs)
		var slots := FLOAT_GEAR if _method == 0 else EXTRAS
		if _method == 2: slots = BOTTOM_GEAR
		for slot in slots:
			var tab := _button(tabs, _slot_name(slot), _select_slot.bind(slot), _slot == slot, null, 27 if slot == "terminal" else 30)
			tab.custom_minimum_size.y = 77
			for state in ["normal", "hover", "pressed"]:
				var style := tab.get_theme_stylebox(state)
				style.content_margin_left = 10
				style.content_margin_right = 10
			tab.name = slot
			tab.size_flags_horizontal = SIZE_EXPAND_FILL


func _starter_card(parent: Node) -> void:
	var row := _box(_panel(parent, Color("133b39"), Color("52907b"), 24, 16), true, 16)
	_item_image(row, Tackle.BREAD, 112, 108)
	var info := _box(row, false, 4)
	_label(info, _t("Стартовий комплект", "Starter kit"), 37, CREAM, true)
	var hint := _t("Махова вудка, волосінь, поплавець, гачки №16 і хліб",
		"Whip pole, line, float, #16 hooks and unlimited bread")
	_label(info, hint, 30, MINT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ready := Loc.tackle.starter_ready()
	var caption := _t("Споряджено", "Equipped") if ready else _t("Безкоштовно", "Free")
	var button := _button(row, caption, _show_starter, not ready, null, 31)
	button.name = "starter_kit"
	button.custom_minimum_size.x = 202


func _show_starter() -> void:
	if is_instance_valid(_dialog): return
	var body := _modal()
	body.custom_minimum_size.x = 806
	_label(body, _t("Стартовий комплект", "Starter kit"), 46, CREAM, true)
	_rod_preview(body, "whip")
	var items := _box(body, true, 32)
	for id in ["mono14", "stick", "hook16", Tackle.BREAD]:
		_item_image(items, id, 150, 182)
	var tip := _t("Махова вудка 5 м, волосінь 0,14 мм, поплавець і гачки №16. Комплект можна зібрати знову безкоштовно.",
		"A 5 m whip pole, 0.14 mm line, a stick float and #16 hooks. You can equip this kit again for free.")
	_label(body, tip, 34, CREAM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var water := _t("Хліб не закінчується. Ловіть на нього дрібну плітку й верховодку на Дніпрі та Світязі.",
		"Bread never runs out. Use it for small roach and bleak on the Dnipro and Lake Svitiaz.")
	_label(body, water, 32, MINT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var actions := _box(body, true, 18)
	if Loc.tackle.starter_ready():
		_button(actions, _t("Готово", "Done"), go_back, true).size_flags_horizontal = SIZE_EXPAND_FILL
		return
	_button(actions, _t("Скасувати", "Cancel"), go_back)
	var equip := _button(actions, _t("Спорядити", "Equip kit"), _equip_starter, true)
	equip.name = "equip_starter"
	equip.size_flags_horizontal = SIZE_EXPAND_FILL


func _equip_starter() -> void:
	if not is_instance_valid(_dialog): return
	Loc.tackle.equip_starter()
	Loc.save_settings()
	_method = 0
	_slot = "rod"
	_warehouse = false
	go_back()
	_render()


func _catalog(list: Node) -> void:
	if mode == Mode.SHOP and _method == 0 and _slot == "rod":
		_starter_card(list)
	if _slot == "landing":
		var info := _panel(list)
		var hint := _t("Для риби від 1 кг потрібен підсак. Коли кнопка засвітиться, натисніть її біля берега.","Fish of 1 kg or more need a landing net. Tap the glowing net when the fish is near shore.")
		_label(info,hint,32,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _slot == "keepnet":
		var summary := _box(_panel(list),false,12)
		_capacity(summary)
		_label(summary,_t("Оберіть один садок у меню «Садок».","Choose one net in the Keepnet menu."),30,MUTED)
	var count := 0
	for id in Tackle.ITEMS:
		if Tackle.ITEMS[id].slot != _slot:
			continue
		if not _choosing and _slot in ["rod","reel","line"] and Tackle.ITEMS[id].get("bottom",false) != (_method == 2): continue
		if mode == Mode.SHOP and _slot == "hook" and not _can_restock(id): continue
		if mode != Mode.SHOP and not Loc.tackle.has_item(id):
			continue
		if _choosing and not Loc.tackle.fits(id):
			continue
		_product(list, id)
		count += 1
	if count == 0:
		var empty := _box(_panel(list, NAVY, EDGE, 34, 48), false, 18)
		_image(empty, BAG, 124, 124)
		var message := _t("У цій категорії ще немає покупок.", "No purchases in this category yet.")
		if _choosing:
			var category := _method_name(3 if _slot in EXTRAS else _method)
			var label := _t(SLOT_LABELS[_slot][0], SLOT_LABELS[_slot][1])
			if _slot=="hook": label = _t("Гачки","Hooks")
			if _slot=="line": label = _slot_name(_slot)
			message = _t("Немає сумісних речей. Відкрийте магазин на карті й виберіть «%s» → «%s».", "No compatible gear yet. Open the shop on the map and go to %s → %s.") % [category,label]
		var hint := _label(empty, message, 34, CREAM, true)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _render(keep_scroll := false) -> void:
	var offset := _scroll.scroll_vertical if keep_scroll and is_instance_valid(_scroll) else 0
	if _page:
		_page.hide()
		_page.queue_free()
	_page = VBoxContainer.new()
	add_child(_page)
	_page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page.offset_left = 34
	_page.offset_right = -34
	_page.offset_top = 68
	_page.offset_bottom = -30
	_page.add_theme_constant_override("separation", 20)
	_header()
	_scroll = preload("res://scripts/menu_scroll.gd").new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_page.add_child(_scroll)
	var list := _box(_scroll, false, 22)
	list.alignment = BoxContainer.ALIGNMENT_BEGIN
	if _catch_list:
		_catches(list)
	elif _rig_list:
		_rigs(list)
	elif _building() and not _choosing:
		_gear(list)
	else:
		_catalog(list)
	_scroll.set_deferred("scroll_vertical", offset)
	if not keep_scroll:
		list.modulate.a = 0.0
		list.create_tween().tween_property(list, "modulate:a", 1.0, 0.13)


func _stat(parent: Node, key: String, value: String) -> Label:
	var row := _box(parent, true)
	_label(row, key, 31, MUTED).size_flags_horizontal = SIZE_EXPAND_FILL
	return _label(row, value, 31, CREAM, true)


func _rod_stats(parent: Node, id: String) -> void:
	var rod: Dictionary = Tackle.ITEMS[id]
	_stat(parent, _t("Довжина в розкладеному стані", "Extended length"), _num(rod.length_m) + _t(" м"," m"))
	if rod.get("bottom",false):
		_stat(parent,_t("Рогачик","Bankstick"),_t("У наявності","Owned") if Loc.tackle.has_item("fork") else _t("Потрібно придбати","Required separately"))
		if id=="wels":
			_stat(parent,_t("Тест","Casting weight"),"%d–%d" % [rod.min_mass,rod.test]+_t(" г"," g"))
			_stat(parent,_t("Дальність до","Maximum reach"),str(rod.reach)+_t(" м"," m"))
			_stat(parent,_t("Котушка","Reel"),"Wels Power 10000")
			_stat(parent,_t("Шнур і повідець","Braid & hooklength"),_t("0,40 мм • №4/0 або №5/0","0.40 mm • heavy #4/0 or #5/0"))
			_stat(parent,_t("Монтаж","Rig"),_t("Грузило 150 г • живець","150 g lead • live bait"))
			return
		_stat(parent,_t("Тест із кормом","Test including mix"),str(rod.test)+_t(" г"," g"))
		_stat(parent,_t("Дальність до","Maximum reach"),str(rod.reach)+_t(" м"," m"))
		_stat(parent,_t("Котушка","Reel"),"5000 / 6000")
		_stat(parent,_t("Шнур","Braid"),_t("0,12–0,20 мм","0.12–0.20 mm"))
		_stat(parent,_t("Вершинки","Quivertips"),_t("1,5 / 2 / 3 oz","1.5 / 2 / 3 oz"))
		return
	var depth := mini(Loc.tackle.depth_dm,Tackle.depth_limit(id))
	var cast_label := _t("Дальність закидання", "Casting range")
	if not rod.reel:
		cast_label = _t("Закид на глибині %s м", "Cast at %s m depth") % _num(depth*.1)
		_stat(parent,_t("Волосінь / макс. спуск","Line / max drop"),"%s / %s" % [str(rod.length_m),_num(Tackle.depth_limit(id)*.1)]+_t(" м"," m"))
	_stat(parent, cast_label, "2–%d" % Tackle.cast_limit(id, depth) + _t(" м"," m"))
	_stat(parent, _t("Потужність", "Power"), _t("Середня", "Medium") if rod.reel else _t("Легка", "Light"))
	_stat(parent, _t("Стрій", "Action"), _t("Середньо-швидкий", "Moderate-fast") if rod.reel else _t("Середній", "Moderate"))
	_stat(parent, _t("Матеріал", "Material"), _t("Скловолоконний композит", "Fibreglass composite"))
	_stat(parent, _t("Навантаження", "Max load"), _num(rod.load) + _t(" кг", " kg"))
	var ranges: Array[String] = []
	for kind in rod.lines:
		var r: Array = rod.lines[kind]
		var prefix := _t("Шнур", "Braid") if kind == "braid" else _t("Моно", "Mono")
		ranges.append(prefix + " " + _diameter(r[0]) + "–" + _diameter(r[1]))
	_stat(parent, _t("Сумісність", "Line"), "  /  ".join(ranges) + _t(" мм", " mm"))


func _item_image(parent: Node, id: String, w: int, h: int) -> void:
	var item: Dictionary = Tackle.ITEMS[id]
	if item.slot == "leader" or (item.slot == "hook" and mode != Mode.SHORE):
		var pack := preload("res://scripts/hook_packet.gd").new()
		pack.custom_minimum_size = Vector2(w,h)
		pack.configure(id,_bold,_t(",","."))
		if mode in [Mode.SHOP,Mode.INVENTORY] and not is_instance_valid(_dialog):
			var inspect := Button.new()
			inspect.name = "inspect_"+id
			inspect.flat = true
			inspect.custom_minimum_size = Vector2(w,h)
			inspect.pressed.connect(_show_product.bind(id,true))
			parent.add_child(inspect)
			inspect.add_child(pack)
			pack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		else:
			parent.add_child(pack)
	elif item.get("bottom",false) or id == Tackle.LIVE:
		_image(parent,Art.bottom_art(id),w,h)
	elif item.slot == "feed" or id == "bucket":
		_image(parent,Art.feed(id),w,h)
	elif item.slot == "chart":
		var path: String = "loc_tisza_bg" if item.water == "tisza" else item.water + "_dawn"
		_image(parent, load("res://assets/backgrounds/%s.png" % path), w, h)
	elif item.slot == "reel":
		_image(parent, Art.shop_reel(id), w, h)
	elif id == "scale" or id in Art.REGIONS:
		_image(parent,Art.accessory(id),w,h)
	elif item.slot == "hook":
		var center := CenterContainer.new()
		center.custom_minimum_size = Vector2(w,h)
		parent.add_child(center)
		var k := Art.catalogue_scale(id)
		_image(center, Art.sprite(item.sprite), roundi(w*k), roundi(h*k))
	else:
		_image(parent, Art.sprite(item.sprite), w, h)


func _product(parent: Node, id: String) -> void:
	var item: Dictionary = Tackle.ITEMS[id]
	var inventory := mode == Mode.INVENTORY
	var card := _box(_panel(parent, Color("102f2df0") if inventory else NAVY), false, 2 if inventory else 6)
	var row := _box(card, true, 18)
	if item.slot != "rod":
		_item_image(row, id, 184, 240 if item.slot in ["hook","leader"] else 196)
	var info := _box(row, false, 4)
	_label(info, _title(id), 42 if item.slot == "rod" else 36, CREAM, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(info, _detail(id), 30, GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if id == Tackle.BREAD:
		_label(row, _t("Безкоштовно  ∞", "Free  ∞"), 31, MINT, true)
	elif not _building() and _can_restock(id):
		var free: bool = item.price == 0
		var price := _t("Безкоштовно", "Free") if free else str(item.price)
		var buy := _button(row, price, _buy_pack.bind(id), true, null if free else COIN, 31 if free else 38)
		buy.custom_minimum_size.x = 204
		buy.name = id
		buy.disabled = Loc.gold < item.price or (free and Loc.tackle.quantity(id) >= Tackle.pack_size(id))
		if buy.disabled: buy.modulate = Color("acaaaa")
	elif inventory and item.slot == "keepnet":
		_net_choice(row,id)
	elif mode == Mode.SHOP and id not in Loc.tackle.owned:
		var price := _button(row, str(item.price), _confirm.bind(id), true, COIN, 38)
		price.custom_minimum_size.x = 204
		price.name = id
	elif _choosing and Loc.tackle.equipped.get(item.slot) != id:
		_button(row, _t("Обрати", "Choose"), _equip.bind(id), true, null, 32).name = id
	else:
		var status := _t("Обрано", "Selected") if _choosing else _t("У наявності", "Owned")
		_label(row, status, 31, MINT, true)
	if item.slot == "rod":
		_rod_preview(card, id)
		_rod_stats(card, id)


func _rod_preview(parent: Node, id: String) -> void:
	var tray := _panel(parent, Color("d7c6a9"), Color("f6dcac"), 8, 0)
	if Tackle.ITEMS[id].get("bottom",false):
		_image(tray,Art.bottom_art(id),0,248)
		return
	var sprite: int = Tackle.ITEMS[id].sprite
	var rod := _image(tray, Art.sprite(sprite), 0, 130)
	rod.flip_v = sprite == 7


func _gear(parent: Node) -> void:
	var slots := Loc.tackle.required_slots()
	var ready := Loc.tackle.ready_to_fish()
	var summary := _box(_panel(parent), false, 18)
	var headline := _box(summary, true)
	var status := _t("Снасть готова", "Ready to fish") if ready else _t("Поплавкова снасть", "Float setup")
	if _method == 2 and not ready: status = _t("Фідерна снасть","Feeder setup")
	if Loc.tackle.is_heavy(): status = _t("Сомова снасть","Wels setup")
	_label(headline, status, 43, MINT if ready else CREAM, true).size_flags_horizontal = SIZE_EXPAND_FILL
	var have := Loc.tackle.equipped.size()
	var parts := slots.duplicate()
	if Loc.tackle.is_feeder():
		parts.append("fork")
		if Loc.tackle.has_item("fork"): have += 1
	_label(headline, "%d / %d" % [have,parts.size()], 40, GOLD, true)
	var meter := _box(summary, true, 10)
	for slot in parts:
		var part := ColorRect.new()
		part.custom_minimum_size.y = 10
		part.size_flags_horizontal = SIZE_EXPAND_FILL
		part.color = MINT if Loc.tackle.equipped.has(slot) or (slot=="fork" and Loc.tackle.has_item("fork")) else Color("405465")
		meter.add_child(part)
	if _method == 0:
		_starter_card(parent)
	if ready and Loc.tackle.equipped not in Loc.tackle.rigs:
		_button(summary, _t("Зберегти комплект", "Save rig"), _save_rig, true).name = "save_rig"
	if _method == 2:
		if Loc.tackle.needs_bankstick():
			var row := _box(summary,true,20)
			_item_image(row,"fork",102,112)
			var note := _label(row,_t("Для донної ловлі потрібен рогачик. Один на обидва вудилища.","Both bottom rods require a bankstick. One works for both."),30,GOLD,true)
			note.size_flags_horizontal = SIZE_EXPAND_FILL
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_button(row,_t("Купити ","Buy ")+str(Tackle.ITEMS.fork.price),_confirm.bind("fork"),true,COIN,31).name = "buy_fork"
		elif not ready:
			var instructions := _t("Обирайте вудилище, котушку, шнур, повідець і монтаж. Гачок уже на повідці.","Choose a rod, reel, braid, hooklength and feeder or lead. The hook comes tied.")
			if Loc.tackle.is_heavy():
				instructions = _t("Потрібні котушка 10000, шнур 0,40 мм, силовий повідець №4/0 або №5/0 і ковзне грузило 150 г.","Fit a 10000 reel, 0.40 mm braid, a heavy #4/0 or #5/0 hooklength and a 150 g running lead.")
			_label(summary,instructions,30,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		else:
			var grams := Loc.tackle.cast_weight()
			if Loc.tackle.overloaded(Loc.tackle.bait_id):
				_label(summary,_t("Важкий живець • змініть монтаж або наживку","Live bait too heavy • change rig or bait"),30,Color("ffb57b")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_stat(summary,_t("Вага закиду / тест","Cast weight / test"),"%d / %d" % [grams,Tackle.ITEMS[Loc.tackle.equipped.rod].test] + _t(" г"," g"))
	elif not Loc.tackle.equipped.has("rod"):
		_label(summary, _t("Почніть із вудки. Для болонської потрібна ще й котушка.", "Start with a rod. The Bolognese rod also needs a reel."), 30, MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not ready and _can_assemble():
		_button(summary,_t("Зібрати з наявного","Assemble from my gear"),_assemble,true).name = "assemble"
	for slot in slots:
		var id: String = Loc.tackle.equipped.get(slot, "")
		var card := _box(_panel(parent), false, 16)
		var row := _box(card, true, 20)
		row.custom_minimum_size.y = 150
		if slot != "rod" and id:
			_item_image(row, id, 148, 146)
		elif slot == "leader":
			_item_image(row, "leader_wels" if Loc.tackle.is_heavy() else "leader10", 148, 146)
			row.get_child(-1).modulate.a = .4
		elif slot != "rod":
			var icon: Texture2D
			if _method == 2: icon = Art.bottom_art({"line":"pe12","reel":"reel5000","terminal":"cage50"}[slot])
			else: icon = Art.sprite({"line":1, "float":3, "hook":5, "reel":0}[slot])
			_image(row, icon, 148, 146).modulate.a = .4
		var text := _box(row, false, 6)
		_label(text, _slot_name(slot), 30, GOLD)
		_label(text, _title(id) if id else _t("Не обрано", "Empty"), 36, CREAM if id else MUTED, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if id:
			_label(text, _detail(id), 28, MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var select := _button(row, _t("Змінити", "Change") if id else _t("Обрати", "Choose"), _select_slot.bind(slot), not id, null, 31)
		select.name = "choose_" + slot
		if not Loc.tackle.equipped.has("rod") and slot != "rod":
			select.disabled = true
			select.modulate.a = 0.45
		if id:
			_button(row, "×", _remove.bind(slot), false, null, 44).name = "remove_" + slot
			if slot == "rod":
				_rod_preview(card, id)


func _can_assemble() -> bool:
	return not Loc.tackle.assembly_plan().is_empty()


func _assemble() -> void:
	if not _building(): return
	var parts := Loc.tackle.assembly_plan()
	if parts.is_empty(): return
	for slot in parts:
		Loc.tackle.equip(parts[slot])
	Loc.save_settings()
	_render()


func _show_rigs() -> void:
	_rig_list = true
	_render()


func _save_rig() -> void:
	if Loc.tackle.save_rig():
		Loc.save_settings()
		_show_rigs()


func _use_rig(index: int) -> void:
	Loc.tackle.use_rig(index)
	_method = 2 if Loc.tackle.is_feeder() else 0
	Loc.save_settings()
	go_back()


func _forget_rig(index: int) -> void:
	Loc.tackle.rigs.remove_at(index)
	Loc.tackle.rig_names.remove_at(index)
	Loc.save_settings()
	_render(true)


func _rigs(list: Node) -> void:
	if Loc.tackle.rigs.is_empty():
		var hint := _t("Зберіть снасть і натисніть «Зберегти комплект».", "Complete a setup and tap Save rig.")
		_label(_panel(list), hint, 34, CREAM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in range(Loc.tackle.rigs.size() - 1, -1, -1):
		var rig: Dictionary = Loc.tackle.rigs[i]
		var card := _box(_panel(list), false, 16)
		var heading := _box(card, true)
		var title := _label(heading, _rig_name(i), 40, CREAM, true)
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if rig == Loc.tackle.equipped:
			_label(heading, _t("Обрано", "Selected"), 30, MINT, true)
		else:
			_button(heading, _t("Обрати", "Choose"), _use_rig.bind(i), true).name = "use_%d" % i
		_button(heading, "×", _forget_rig.bind(i), false, null, 44).name = "forget_%d" % i
		if rig.has("leader") and not Loc.tackle.has_item(rig.leader):
			_label(card,_t("Повідці закінчилися. Оберіть інший або докупіть.","Out of hooklengths. Replace or restock."),30,GOLD)
		elif rig.has("hook") and not Loc.tackle.has_item(rig.hook):
			_label(card,_t("Гачок втрачено. Оберіть інший або купіть новий.","Hook missing. Choose another or buy a replacement."),30,GOLD)
		var options := _box(card,true)
		_label(options,_title(rig.rod),32,MUTED).size_flags_horizontal = SIZE_EXPAND_FILL
		_button(options,_t("Перейменувати","Rename"),_rename.bind(i),false,null,30).name = "rename_%d" % i
		_rod_preview(card, rig.rod)
		var parts: Array[String] = []
		for slot in Tackle.ALL_SLOTS:
			if slot != "rod" and rig.has(slot):
				parts.append(_title(rig[slot]))
		_label(card, "  •  ".join(parts), 32, GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _rig_name(i: int) -> String:
	var title := Loc.tackle.rig_names[i]
	return title if title else _t("Комплект %d","Rig %d") % (i+1)


func _rename(i: int) -> void:
	if is_instance_valid(_dialog): return
	var body := _modal()
	_label(body,_t("Назва комплекту","Rig name"),42,CREAM,true)
	var field := LineEdit.new()
	field.name = "rig_name"
	field.max_length = 24
	field.custom_minimum_size = Vector2(750,110)
	field.add_theme_font_override("font",_normal)
	field.add_theme_font_size_override("font_size",38)
	field.placeholder_text = _t("Комплект %d","Rig %d") % (i+1)
	field.text = Loc.tackle.rig_names[i]
	body.add_child(field)
	var commit := func():
		if not is_instance_valid(_dialog): return
		Loc.tackle.rig_names[i] = field.text.strip_edges()
		Loc.save_settings()
		go_back()
		_render(true)
	field.text_submitted.connect(func(_value): commit.call())
	_button(body,_t("Зберегти","Save"),commit,true).name = "save_name"
	_button(body,_t("Скасувати","Cancel"),go_back)
	field.call_deferred("grab_focus")


func _remove(slot: String) -> void:
	Loc.tackle.remove(slot)
	Loc.save_settings()
	_render(true)


func _equip(id: String) -> void:
	if _building() and _choosing and Tackle.ITEMS[id].slot == _slot and Loc.tackle.equip(id):
		Loc.save_settings()
		_choosing = false
		_render()


func _can_restock(id: String) -> bool:
	return Tackle.pack_size(id) > 0 and id not in ["hook2", "hook_half"]


func _buy_pack(id: String) -> void:
	if _building() or is_instance_valid(_dialog) or not _can_restock(id): return
	if Loc.buy_tackle(id): _render(true)


func _can_buy_here(id: String) -> bool:
	return mode == Mode.SHOP or (_building() and id == "fork" and Loc.tackle.needs_bankstick())


func _confirm(id: String) -> void:
	if not _can_buy_here(id) or _can_restock(id): return
	_show_product(id,false)


func _show_product(id: String, inspect: bool) -> void:
	if is_instance_valid(_dialog): return
	var item: Dictionary = Tackle.ITEMS[id]
	_dialog = ColorRect.new()
	add_child(_dialog)
	_dialog.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dialog.color = Color("030a13bd")
	_dialog.modulate.a = 0.0
	_dialog.create_tween().tween_property(_dialog, "modulate:a", 1.0, 0.13)
	var center := CenterContainer.new()
	_dialog.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := _panel(center, NAVY, GOLD, 40, 38)
	panel.custom_minimum_size.x = 932
	var body := _box(panel, false, 24)
	var title := _label(body, _title(id), 48, CREAM, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if item.slot == "rod":
		_rod_preview(body, id)
		_rod_stats(body,id)
	else:
		_item_image(body, id, 290, 660 if inspect else 290)
	if item.has("ratio"):
		_stat(body,_t("Підшипники","Bearings"),item.bearings)
		_stat(body,_t("Місткість, мм / м","Capacity, mm / m"),item.capacity.replace(".",_t(",",".")))
	var detail := _label(body, _detail(id), 32, GOLD)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stat(body, _t("Ціна", "Price"), Loc.gold_text(item.price) if item.price else _t("Безкоштовно","Free"))
	if inspect:
		_button(body, _t("Закрити", "Close"), go_back).name = "cancel"
		return
	if Loc.gold >= item.price:
		_stat(body, _t("Залишиться", "Balance after purchase"), Loc.format_number(Loc.gold - item.price))
		_button(body, _t("Купити", "Buy"), _buy.bind(id), true).name = "buy"
	else:
		_label(body, _t("Бракує монет", "Not enough gold") + "  •  " + str(item.price - Loc.gold), 34, Color("ffa18a"), true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(body, _t("Скасувати", "Cancel"), go_back).name = "cancel"


func _buy(id: String) -> void:
	if not is_instance_valid(_dialog) or not _can_buy_here(id): return
	if Loc.buy_tackle(id):
		go_back()
		_render(true)


func _show_catch() -> void:
	_catch_page = 0
	_catch_list = true
	_render()


func _net_choice(row: Node,id: String) -> void:
	var active := id == Loc.tackle.active_net
	var fits: bool = Tackle.ITEMS[id].kg * 1000 >= Loc.kept_grams()
	var text := _t("Обрано","Selected") if active else _t("Обрати","Choose")
	if not fits and not active: text = _t("Замалий","Too small")
	var b := _button(row,text,func():
		if Loc.choose_keepnet(id): _render(true)
	,active,null,30)
	b.name = "select_" + id
	b.disabled = active or not fits


func _catches(list: Node) -> void:
	var summary := _box(_panel(list),false,15)
	_capacity(summary)
	for id in Tackle.ITEMS:
		if Tackle.ITEMS[id].slot == "keepnet" and id in Loc.tackle.owned:
			var option := _box(summary,true)
			_item_image(option,id,96,98)
			_label(option,_title(id),32,CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
			_net_choice(option,id)
	if "scale" not in Loc.tackle.owned:
		_label(summary,_t("Вага на око. Ваги є в магазині.","Estimated weight. Scales are sold in the shop."),30,MUTED)
	if Loc.keepnet.is_empty():
		_label(summary,_t("Садок порожній","Your keepnet is empty"),36,GOLD)
	var pages := ceili(float(Loc.keepnet.size())/CATCH_PAGE_SIZE)
	_catch_page = clampi(_catch_page,0,maxi(pages-1,0))
	if pages > 1:
		var nav := _box(summary,true,24)
		_button(nav,"‹",_pick_page.bind(-1)).disabled = _catch_page == 0
		_label(nav,"%d / %d" % [_catch_page+1,pages],34,GOLD,true)
		_button(nav,"›",_pick_page.bind(1)).disabled = _catch_page+1 == pages
	var end := Loc.keepnet.size()-_catch_page*CATCH_PAGE_SIZE
	for i in range(end-1,maxi(-1,end-CATCH_PAGE_SIZE-1),-1):
		var entry: Dictionary = Loc.keepnet[i]
		var row := _box(_panel(list),true,20)
		var portrait := _panel(row,Color("f7e7c7"),EDGE,12,8)
		_fish_image(portrait,entry.species,212,114,Loc.Economy.tint(entry.species,entry.secret))
		var info := _box(row,false,5)
		_label(info,_fish_title(entry.species,entry.secret),35,CREAM,true)
		_label(info,_weight(entry.grams),32,GOLD)
		var actions := VBoxContainer.new()
		row.add_child(actions)
		if entry.species == "bleak" and entry.grams <= 100:
			_button(actions,_t("На живця","Use as bait"),_confirm_live.bind(i),true,null,30).name = "live_%d" % i
		_button(actions,_t("Відпустити","Release"),_confirm_release.bind(i),false,null,30).name = "release_%d" % i


func _pick_page(direction: int) -> void:
	_catch_page += direction
	_render()


func _modal() -> VBoxContainer:
	_dialog = ColorRect.new()
	add_child(_dialog)
	_dialog.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dialog.color = Color("030a13bd")
	var center := CenterContainer.new()
	_dialog.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return _box(_panel(center,NAVY,GOLD,40,38),false,24)


func _confirm_release(index: int) -> void:
	if is_instance_valid(_dialog): return
	var body := _modal()
	var entry: Dictionary = Loc.keepnet[index]
	_label(body,_t("Відпустити рибу?","Release this fish?"),44,CREAM,true)
	_label(body,_fish_title(entry.species,entry.secret)+"  ·  "+_weight(entry.grams),34,GOLD)
	var actions := _box(body,true,18)
	_button(actions,_t("Скасувати","Cancel"),go_back)
	var dialog := _dialog
	_button(actions,_release_caption(entry),func():
		if dialog != _dialog: return
		go_back()
		var bonus := Loc.release_fish(index)
		_render(true)
		_level_notice(bonus)
	,true).name = "confirm_release"


func _confirm_live(index: int) -> void:
	if is_instance_valid(_dialog): return
	var body := _modal()
	_item_image(body,Tackle.LIVE,276,268)
	_label(body,_t("Забрати верховодку на живця?","Use this bleak as live bait?"),40,CREAM,true)
	_label(body,_t("Із садка зникне одна риба. Живець +1.","Removes one fish from your keepnet. Live bait +1."),30,GOLD)
	var actions := _box(body,true,18)
	_button(actions,_t("Скасувати","Cancel"),go_back)
	_button(actions,_t("На живця","Use as bait"),func():
		if is_instance_valid(_dialog) and Loc.keep_as_bait(index):
			go_back()
			_render(true)
	,true).name = "confirm_live"
