extends "res://scripts/catch_menu.gd"

const COIN := preload("res://assets/ui/map/icon_gold.png")
const PAGE_SIZE := 16
var _page: VBoxContainer
var _confirm: ColorRect
var _rates := false
var _index := 0
var _receipt := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := _image(self,preload("res://assets/backgrounds/fish_market.png"),0,0)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_render()


func go_back() -> void:
	if is_instance_valid(_confirm):
		_confirm.hide()
		_confirm.queue_free()
		_confirm = null
	else:
		closed.emit()


func _change_page(delta: int) -> void:
	_index += delta
	_receipt = 0
	_render()


func _toggle() -> void:
	_rates = not _rates
	_change_page(0)


func _render() -> void:
	if _page:
		_page.hide()
		_page.queue_free()
	_page = VBoxContainer.new()
	add_child(_page)
	_page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page.offset_left = 36
	_page.offset_right = -36
	_page.offset_top = 64
	_page.offset_bottom = -68
	_page.add_theme_constant_override("separation",18)
	var top := _box(_page,true)
	_button(top,_t("‹  Карта","‹  Map"),go_back).name = "back"
	_box(top,false)
	var wallet := _box(_panel(top,NAVY,EDGE,22,12),true)
	_image(wallet,COIN,54,54)
	_label(wallet,Loc.format_number(Loc.gold),40,GOLD,true)
	var header := _box(_page,true,20)
	_image(header,preload("res://assets/ui/map/nav_market.png"),118,118)
	var title := _label(header,Loc.tr_key("nav_market"),64,CREAM,true)
	title.add_theme_constant_override("outline_size",7)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	_button(header,_t("Мій улов","My catch") if _rates else _t("Розцінки","Price list"),_toggle).name = "rates"
	var summary := _box(_panel(_page),false,14)
	if _rates:
		_label(summary,_t("Ціна за кілограм","Price per kilogram"),37,GOLD,true)
		_label(summary,_t("Трофей ×1,5   •   Секретна риба ×3   •   Мінімум 2", "Trophy ×1.5   •   Secret fish ×3   •   Minimum 2"),30,CREAM)
	else:
		_capacity(summary)
		if _receipt > 0:
			_label(summary,_t("Продано   +","Sold   +")+Loc.format_number(_receipt),34,MINT,true)
		var pages := ceili(float(Loc.keepnet.size())/PAGE_SIZE)
		_index = clampi(_index,0,maxi(0,pages-1))
		if pages > 1:
			var nav := _box(summary,true,24)
			_button(nav,"‹",_change_page.bind(-1)).disabled = _index == 0
			_label(nav,"%d / %d" % [_index+1,pages],34,GOLD,true)
			_button(nav,"›",_change_page.bind(1)).disabled = _index == pages-1
	var scroll := preload("res://scripts/menu_scroll.gd").new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_page.add_child(scroll)
	var list := _box(scroll,false,14)
	if _rates:
		for id in Catalog.SPECIES:
			var row := _box(_panel(list),true,20)
			var fish: Dictionary = Catalog.SPECIES[id]
			_fish_image(_panel(row,Color("f7e7c7"),EDGE,12,8),id,188,100)
			var info := _box(row,false,5)
			_label(info,_t(fish.uk,fish.en),35,CREAM,true)
			_label(info,_t("Трофей від %d г","Trophy from %d g") % Loc.Economy.FISH[id][1],28,MUTED)
			_image(row,COIN,42,42)
			_label(row,str(Loc.Economy.FISH[id][0]),40,GOLD,true)
	elif Loc.keepnet.is_empty():
		var note := _box(_panel(list,NAVY,EDGE,36,44),false,16)
		_label(note,_t("Садок порожній","Your keepnet is empty"),42,CREAM,true)
		var hint := _label(note,_t("Після вилову натисніть «У садок». Повертайтеся сюди, щоб продати улов.","Choose Keep after landing a fish. Come back here to sell your catch."),34,MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		var end := Loc.keepnet.size()-_index*PAGE_SIZE
		for i in range(end-1,maxi(-1,end-PAGE_SIZE-1),-1):
			var entry: Dictionary = Loc.keepnet[i]
			var row := _box(_panel(list),true,16)
			var portrait := _panel(row,Color("f7e7c7"),EDGE,12,8)
			_fish_image(portrait,entry.species,200,112,Loc.Economy.tint(entry.species,entry.secret))
			var info := _box(row,false,5)
			_label(info,_fish_title(entry.species,entry.secret),34,CREAM,true)
			var badge := _t("  •  Трофей","  •  Trophy") if Loc.Economy.trophy(entry.species,entry.grams) else ""
			_label(info,_weight(entry.grams)+badge,30,GOLD)
			_button(row,str(Loc.sale_total(i)),_ask.bind(i),false,COIN).name = "sell_%d" % i
		var text := _t("Продати все   +","Sell all   +")+Loc.format_number(Loc.sale_total())
		_button(_page,text,_ask.bind(-1),true,COIN,40).name = "sell_all"


func _ask(index: int) -> void:
	if is_instance_valid(_confirm): return
	var amount := Loc.sale_total(index)
	if amount <= 0: return
	_confirm = ColorRect.new()
	add_child(_confirm)
	_confirm.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_confirm.color = Color("030a13bd")
	var center := CenterContainer.new()
	_confirm.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := _panel(center,NAVY,GOLD,38,34)
	panel.custom_minimum_size.x = 860
	var body := _box(panel,false,24)
	var subject := _t("Продати весь улов?","Sell the entire catch?")
	if index >= 0:
		var entry: Dictionary = Loc.keepnet[index]
		subject = _fish_title(entry.species,entry.secret)+"  ·  "+_weight(entry.grams)
	_label(body,subject,40,CREAM,true)
	if Loc.gold + amount > Loc.MAX_BALANCE:
		_label(body,_t("Гаманець заповнений","Wallet limit reached"),35,GOLD)
		_button(body,_t("Назад","Back"),go_back)
		return
	_label(body,_t("На рахунку буде ","New balance   ")+Loc.format_number(Loc.gold+amount),35,MINT)
	var actions := _box(body,true,16)
	_button(actions,_t("Скасувати","Cancel"),go_back)
	var sell := _button(actions,_t("Продати  +","Sell  +")+Loc.format_number(amount),_sell.bind(index,amount),true,COIN)
	sell.name = "confirm_sale"


func _sell(index: int, amount: int) -> void:
	if not is_instance_valid(_confirm): return
	_receipt = amount if Loc.sell(index,amount) else 0
	go_back()
	_render()
