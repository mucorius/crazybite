extends "res://scripts/catch_menu.gd"

signal controls_changed

const Gear := preload("res://scripts/tackle.gd")
const Art := preload("res://scripts/tackle_art.gd")
const Rig := preload("res://scripts/float_rig.gd")

const Bites := preload("res://scripts/float_bites.gd")
const Bottom := preload("res://scripts/feeder_water.gd")
const Bed := preload("res://scripts/fishing_depth.gd")

var water: String
var rig := Rig.new()
var _action: Button
var _bait: Button
var _depth: Button
var _feed: Button
var _stand: Button
var _bell: Button
var _tip_buttons: Array[Button] = []
var _flow_note: Label
var _tip_note: Label
var _life := preload("res://scripts/surface_life.gd").new()
var _clouds := preload("res://scripts/feed_clouds.gd").new()
var _throw := preload("res://scripts/feed_throw.gd").new()
var _feed_status: Label
var _fed_metres := -1
var _fed_seconds := -1
var _fed_stage := -1
var _readout := -1
var _retrieval_speedup := false
var _popup: ColorRect
var _popup_dismissible := true
var _range_label: Label
var _distance_readout: Label
var _depth_readout: Label
var _distance: HSlider
var _depth_control: HSlider
var _cast_changed := false
var _fight_ui := preload("res://scripts/fight_controls.gd").new()
var _hint := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_life)
	add_child(_clouds)
	add_child(rig)
	add_child(_throw)
	_throw.landed.connect(rig.bites.feed)
	_feed = _pill("groundbait",_feed_pressed,30)
	_feed.add_theme_constant_override("icon_max_width",86)
	_stand = _pill("bankstick",_stand_action,29)
	_bell = _pill("clip_bell",_bell_action,29)
	_stand.icon = Art.bottom_art("fork")
	_bell.icon = Art.bottom_art("bell")
	for button in [_stand,_bell]:
		button.add_theme_constant_override("icon_max_width",68)
		button.size = Vector2(328,111)
	_life.obstacles.assign([_feed,_stand,_bell])
	_feed_status = _label(self,"",30,Color.WHITE,true)
	_feed_status.size.x = 320.
	_feed_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_life.obstacles.append(_feed_status)
	var backdrop := UITheme.make_panel_style(Color("122431c4"),Color("eac89266"),28,2,9,7)
	backdrop.shadow_size = 5
	_feed_status.add_theme_stylebox_override("normal",backdrop)
	_feed_status.add_theme_constant_override("line_spacing",0)
	_action = _button(self,"",_act,false,null,48)
	_action.name = "cast_action"
	_action.size = Vector2(462,144)
	for state in ["normal","hover","pressed","disabled"]:
		_action.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	_action.add_theme_constant_override("shadow_offset_y",4)
	_action.add_theme_color_override("font_shadow_color", Color("572307ae"))
	_action.add_theme_color_override("font_outline_color", Color("76340960"))
	_action.add_theme_constant_override("outline_size",4)
	var face := ColorRect.new()
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.show_behind_parent = true
	_action.add_child(face)
	face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/cast_button.gdshader")
	face.material = mat
	_action.button_down.connect(func(): face.color = Color("d9c8b7"))
	_action.button_up.connect(func(): face.color = Color.WHITE)
	_bait = _pill("choose_bait",_bait_menu,34)
	_bait.size = Vector2(428,126)
	_bait.clip_text = true
	_bait.add_theme_constant_override("icon_max_width",96)
	_depth = _pill("set_depth",_depth_menu,37)
	_depth.size = Vector2(224,166)
	_depth.add_theme_constant_override("line_spacing",12)
	_depth.draw.connect(_ruler)
	_life.obstacles.append(_depth)
	add_child(_fight_ui)
	_fight_ui.request_net.connect(_offer_net)
	_fight_ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fight_ui.hide()
	_hint.add_theme_font_override("font",_bold)
	_hint.add_theme_font_size_override("font_size",34)
	_hint.add_theme_constant_override("outline_size",10)
	_hint.add_theme_color_override("font_outline_color",Color("0a1622d0"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hint)
	rig.phase_changed.connect(_refresh)
	rig.finished.connect(_result)
	resized.connect(_layout)
	Loc.settings_changed.connect(_layout)
	refresh_gear()


func _pill(id: String, action: Callable, px: int) -> Button:
	var btn := _button(self,"",action,false,null,px)
	btn.name = id
	for state in ["normal","hover","pressed","disabled"]:
		var bg := Color("172733e8") if state in ["normal","disabled"] else Color("304252ed")
		var style := UITheme.make_panel_style(bg,Color("d4b882cb"),64,3,20,8)
		style.shadow_color = Color("04091273")
		style.shadow_size = 12
		style.shadow_offset = Vector2(0,6)
		btn.add_theme_stylebox_override(state,style)
	return btn


func _ruler() -> void:
	var ink := Color("e6c286")
	for i in (1 if Loc.tackle.is_feeder() else 2):
		_depth.draw_set_transform(Vector2(51.,54.+i*59.),-PI*.5 if i else 0.)
		_depth.draw_line(Vector2(-20.,0.),Vector2(20.,0.),ink,3.,true)
		for side in [-1,1]:
			var end := Vector2(20.*side,0.)
			_depth.draw_polyline(PackedVector2Array([end+Vector2(-9*side,-9),end,end+Vector2(-9*side,9)]),ink,3.,true)
	_depth.draw_set_transform(Vector2.ZERO)


func _limit(depth: int) -> int:
	if Loc.tackle.is_feeder(): return mini(Loc.tackle.reach_m(),Bed.max_cast(water))
	return mini(Gear.cast_limit(Loc.tackle.equipped.rod,depth),Bed.max_cast(water))


func _metres(n: int) -> String:
	return str(n) + _t(" м"," m")


func _within_limits(distance: int, depth: int) -> bool:
	return (depth >= Gear.MIN_DEPTH and depth <= Gear.depth_limit(Loc.tackle.equipped.rod)
		and distance >= Bed.MIN_RANGE and distance <= _limit(depth))


func _layout() -> void:
	rig.water = water
	# On scene entry the parent anchors can still be unresolved. Keep
	# the last valid projection until resized supplies a real viewport.
	if size.x<=0. or size.y<=0.: return
	rig.extent = size
	rig.update_target()
	var pad := maxf(54.,size.y*.031)
	var right := size.x - 42.
	_action.position = Vector2(42. if Loc.left_handed else right - _action.size.x, size.y-pad-_action.size.y)
	_bait.position = Vector2(right - _bait.size.x if Loc.left_handed else 42., size.y-pad-135.)
	_hint.size = Vector2(size.x,68)
	_hint.position = Vector2(0.,size.y-pad-238.)
	_depth.position = Vector2(28.,size.y*.50-83.)
	_feed.size = Vector2(330,112)
	_feed.position = Vector2(size.x-358. if Loc.left_handed else 28.,size.y*.50+111.)
	_feed_status.position = _feed.position + Vector2(5,120)
	_stand.position = Vector2(28.,size.y*.634)
	_bell.position = _stand.position+Vector2(0.,126.)
	if Loc.tackle.is_feeder():
		# Keep the rear grip and its ground contact clear of the status.
		_hint.size.x = size.x*.49
		_hint.position.x = 10.
		_hint.position.y = size.y-pad-246.
		_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_depth.size.x = 267.
		_depth.position = Vector2(28.,size.y*.395)
		_feed.position = Vector2(28.,size.y*.395+189.)
		_feed_status.position = Vector2(34.,size.y*.395+315.)
	else:
		_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		_hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_depth.size.x = 224.


func refresh_gear() -> void:
	visible = Loc.tackle.ready_to_fish()
	if visible:
		Loc.tackle.clamp_cast()
		rig.distance_m = mini(Loc.tackle.distance_m,_limit(Loc.tackle.depth_dm))
		_layout()
		rig.configure()
	_refresh()


func can_edit() -> bool:
	return rig.phase == Rig.Phase.HELD and not is_instance_valid(_popup)


func _depth_text(value: int) -> String:
	return ("%.1f" % (value*.1)).replace(".",_t(",",".")) + _t(" м"," m")


func _bait_name(id: String) -> String:
	var label: Array = Gear.ITEMS[id].label
	if id == Gear.BREAD: return _t(label[0],label[1]) + "  ∞"
	return _t(label[0],label[1]) + " ×" + str(Loc.tackle.quantity(id))


func _stand_action() -> void:
	if not Loc.tackle.is_feeder() or rig.phase != Rig.Phase.AFLOAT: return
	rig.feeder.toggle_rest()
	_refresh()


func _bell_action() -> void:
	if not Loc.tackle.is_feeder() or rig.phase != Rig.Phase.AFLOAT: return
	rig.feeder.toggle_bell()
	_refresh()


func _bait_icon(id: String) -> Texture2D:
	if id==Gear.LIVE: return Art.bottom_art("bleak")
	return Art.sprite(Gear.ITEMS[id].sprite)


func _tip_name(index: int) -> String:
	return ["1"+_t(",",".")+"5 oz","2 oz","3 oz"][index]


func _refresh_bottom() -> void:
	var g := Loc.tackle
	var waiting := rig.phase == Rig.Phase.AFLOAT
	_feed_status.position.x = size.x - 358. if waiting else 34.
	var spec := (_t("%d г","%d g") % g.cast_weight()) if g.is_heavy() else _tip_name(g.tip)
	_depth.text = "    " + _metres(rig.distance_m) + "\n" + spec
	_depth.queue_redraw()
	_stand.visible = waiting and g.has_item("fork")
	_bell.visible = waiting and g.has_item("bell")
	if waiting:
		_stand.text = _t("Взяти в руки","Lift rod") if rig.feeder.resting else _t("На рогачик","Rest rod")
		_bell.text = _t("Зняти дзвінок","Unclip bell") if rig.feeder.bell else _t("Причепити","Clip bell")
		_bell.modulate = MINT if rig.feeder.bell else CREAM
		_stand.modulate = MINT if rig.feeder.resting else CREAM
	_feed.visible = can_edit() and g.dose()>0
	if _feed.visible:
		_feed.icon = Art.bottom_art(g.equipped.terminal) if g.mix_grams else Art.feed("bucket")
		_feed.text = _t("Прикормка","Groundbait")
		if g.mix_grams>0:
			_feed.text = (_t("Набито","Packed") if g.packed else _t("Набити","Pack")) + _t(" %d г"," %d g") % g.dose()
		_feed.modulate = MINT if g.packed else CREAM
	if waiting: _action.text = _t("ВИМОТАТИ","RETRIEVE")
	if rig.phase == Rig.Phase.RETRIEVING and not rig.fight:
		_action.disabled = false
		_action.modulate = Color.WHITE


func _refresh() -> void:
	_fed_metres = -1
	_readout = -1
	var fighting := rig.phase == Rig.Phase.FIGHTING
	var lifting := rig.phase == Rig.Phase.RETRIEVING and rig.fight != null
	_action.visible = not fighting and not lifting
	_bait.visible = not fighting and not lifting
	if fighting and not is_instance_valid(_popup):
		_fight_ui.start(rig.fight)
	else:
		_fight_ui.release()
		_fight_ui.hide()
	_hint.visible = false
	_depth.text = "     " + _metres(rig.distance_m) + "\n     " + _depth_text(Loc.tackle.depth_dm)
	_depth.visible = can_edit()
	_feed.visible = can_edit() or (rig.phase == Rig.Phase.AFLOAT and Loc.tackle.balls > 0)
	_feed_status.visible = false
	_feed.icon = Art.feed("ball" if Loc.tackle.balls > 0 else "bucket")
	_feed.text = _t("Прикормка","Groundbait")
	if Loc.tackle.balls > 0:
		_feed.text = (_t("Кинути","Throw") if rig.phase == Rig.Phase.AFLOAT else _t("Готово","Ready")) + " ×" + str(Loc.tackle.balls)
	_bait.disabled = not can_edit()
	var id := Loc.tackle.bait_id
	_bait.text = _bait_name(id) if id else _t("＋ Наживка","+ Bait")
	var font_px := 34
	while font_px > 22 and _bold.get_string_size(_bait.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x > 278:
		font_px -= 2
	_bait.add_theme_font_size_override("font_size",font_px)
	_bait.icon = _bait_icon(id) if id else null
	_action.disabled = rig.phase in [Rig.Phase.CASTING,Rig.Phase.RETRIEVING]
	_action.modulate = Color("dfd6c6") if _action.disabled else Color.WHITE
	var afloat := rig.phase in [Rig.Phase.AFLOAT,Rig.Phase.RETRIEVING]
	_action.text = _t("ПІДСІКТИ!","STRIKE!") if afloat else _t("ЗАКИНУТИ","CAST")
	if rig.phase == Rig.Phase.RETRIEVING and rig._bolo and not rig.fight:
		_action.text = _t("ПІДМОТКА", "REELING")
	_stand.hide()
	_bell.hide()
	_feed.modulate = Color.WHITE
	if Loc.tackle.is_feeder(): _refresh_bottom()
	else: _depth.queue_redraw()
	if rig.bites.bait_taken and rig.phase in [Rig.Phase.AFLOAT, Rig.Phase.RETRIEVING]:
		_bait.text = _t("Порожній гачок","Bare hook")
		_bait.icon = null
	if rig.phase == Rig.Phase.AFLOAT and rig.bites.bait_taken:
		_hint.text = _t("Наживку з’їдено!", "Bait eaten!")
		_hint.modulate = GOLD
		_hint.show()
		_action.text = _t("ВИМОТАТИ","RETRIEVE") if rig._bolo else _t("ВИЙНЯТИ","LIFT")
	controls_changed.emit()


func _school_text(stage: int) -> String:
	match stage:
		Bites.School.FEEDING: return _t("Зграя годується","School feeding")
		Bites.School.FADING: return _t("Час підгодувати","Top up soon")
		Bites.School.FULL: return _t("Забагато корму","Overfed")
		Bites.School.STARTLED: return _t("Риба злякалася","School scattered")
	return _t("Риба підходить","Fish gathering")


func _process(delta: float) -> void:
	if not visible: return
	_feed.disabled = _throw.is_processing()
	var quiet := rig.phase not in [Rig.Phase.HELD,Rig.Phase.AFLOAT] or not rig.bites.species.is_empty() \
		or _feed.disabled or is_instance_valid(_popup)
	_life.refresh(delta,water,size,rig._bob,quiet)
	_clouds.refresh(rig.bites.spots,water,size,delta,not quiet)
	var point := rig.distance_m
	if Loc.tackle.is_feeder() and rig.phase == Rig.Phase.AFLOAT: point = rig.feeder.bottom_distance
	var spot := rig.bites.active_spot(point)
	_feed_status.visible = (can_edit() or rig.phase == Rig.Phase.AFLOAT) and spot != null
	if _feed_status.visible:
		var seconds := spot.seconds_left()
		var stage := spot.stage()
		if _fed_metres != spot.metres or _fed_seconds != seconds or _fed_stage != stage:
			_fed_stage = stage
			_fed_metres = spot.metres
			_fed_seconds = seconds
			var near := maxi(Bed.MIN_RANGE,spot.metres-rig.bites.FEED_RADIUS)
			var far := mini(Bed.max_cast(water),spot.metres+rig.bites.FEED_RADIUS)
			var window := "%d–%s" % [near,_metres(far)]
			_feed_status.text = _school_text(stage)+"\n"+window+" · "+str(seconds)+_t(" с"," s")
		var warning := stage in [Bites.School.STARTLED,Bites.School.FULL]
		var tint := Color("ffa986") if warning else (GOLD if spot.strength(point)>0. else CREAM)
		if _feed_status.get_theme_color("font_color") != tint:
			_feed_status.add_theme_color_override("font_color",tint)
	if rig.phase == Rig.Phase.AFLOAT and rig.bites.bait_taken: return
	if Loc.tackle.is_feeder():
		_bottom_readout()
		return
	if rig.phase != Rig.Phase.AFLOAT: return
	var take := rig.bites.hooked()
	_hint.visible = take or (rig.unlikely and rig._age > 4.)
	if _hint.visible and _readout != int(take):
		_readout = int(take)
		_hint.text = _t("Клює! Підсікайте!", "Bite! Strike now!") if take else _float_hint()
		_hint.modulate = GOLD if take else CREAM


func _shallow_hint() -> String:
	return _t("Надто мілко. Змініть дальність", "Too shallow here. Change the cast distance")


func _bread_hint() -> String:
	return _t("На хліб ловіть на Світязі або Дніпрі", "Try bread on Lake Svitiaz or the Dnipro")


func _float_hint() -> String:
	if Loc.tackle.bait_id == Gear.BREAD and water == "tisza": return _bread_hint()
	if Loc.tackle.equipped.hook in ["hook2","hook_half"]:
		return _t("Для поплавця оберіть гачок №6–16", "Use a size 6–16 hook for float fishing")
	if Loc.tackle.bait_id == "corn" and Loc.tackle.equipped.hook == "hook16":
		return _t("Для кукурудзи потрібен гачок №6, 8, 10 або 12", "Use hook 6, 8, 10 or 12 for sweetcorn")
	if Bed.bottom(water,rig.distance_m)<Bed.MIN_WATER: return _shallow_hint()
	if Bed.slack_fraction(Loc.tackle.depth_dm,Bed.bottom(water,rig.distance_m))>=1.:
		return _t("Поплавок ліг. Зменште спуск", "Float lying flat. Shorten the drop")
	return _t("Змініть гачок, наживку або спуск", "Try another hook, bait or drop")


func _bottom_hint() -> String:
	if Loc.tackle.bait_id == Gear.BREAD and water == "tisza": return _bread_hint()
	if Loc.tackle.is_heavy() or Loc.tackle.bait_id==Gear.LIVE:
		if water!="dnipro": return _t("Сом водиться на Дніпрі", "Try the Dnipro for wels")
		return _t("Шукайте сома в глибоких ямах","Look for wels in deep pools")
	if Bed.bottom(water,rig.feeder.bottom_distance)<Bed.MIN_WATER:
		return _shallow_hint()
	return _t("Змініть точку, повідець або наживку","Try a different spot, hooklength or bait")


enum Readout { SINKING, PULL, SLACK, UNLIKELY, ON_BED }
func _bottom_readout() -> void:
	var f := rig.feeder
	if rig.phase == Rig.Phase.RETRIEVING and not rig.fight:
		var metres := ceili(rig._return_range)
		if _readout == metres and _retrieval_speedup == f.speedup: return
		_readout = metres
		_retrieval_speedup = f.speedup
		_action.text = _t("ШВИДКО","FAST") if f.speedup else _t("МОТАТИ","REEL")
		_hint.visible = true
		_hint.text = _metres(metres)
		_hint.modulate = CREAM
		return
	if rig.phase != Rig.Phase.AFLOAT: return
	var take := f.settled and rig.bites.hooked()
	var status := Readout.ON_BED
	if not f.settled: status = Readout.SINKING
	elif take: status = Readout.SLACK if rig.bites.drop_back else Readout.PULL
	elif rig.unlikely: status = Readout.UNLIKELY
	if _readout == status: return
	_readout = status
	_action.text = _t("ПІДСІКТИ!","STRIKE!") if take else _t("ВИМОТАТИ","RETRIEVE")
	_hint.visible = true
	_hint.modulate = GOLD if take else CREAM
	match status:
		Readout.SINKING: _hint.text = _t("Снасть опускається…","Rig sinking…")
		Readout.PULL: _hint.text = _t("Клює! Підсікайте!","Bite! Strike now!")
		Readout.SLACK: _hint.text = _t("Шнур провис! Підсікайте!", "Drop-back! Strike!")
		Readout.UNLIKELY: _hint.text = _bottom_hint()
		Readout.ON_BED:
			var drifted := f.bottom_distance != rig.distance_m
			var caption := _t("Після зносу","Drifted to") if drifted else _t("На дні","On the bed")
			_hint.text = caption + "  ·  " + _metres(f.bottom_distance)


func _result() -> void:
	var f := rig.fight
	var message: String
	var title: String
	match f.state:
		f.State.LANDED:
			var reward := Loc.record_catch(water,f.species,f.grams,f.secret,rig.distance_m)
			var trophy := Loc.Economy.trophy(f.species,f.grams)
			var card := _open(_fish_title(f.species,f.secret),false)
			var picture := _panel(card,Color("f7e7c7"),EDGE,30,22)
			_fish_image(picture,f.species,0,256,Loc.Economy.tint(f.species,f.secret))
			if Loc.visual_effects_enabled:
				preload("res://scripts/catch_glow.gd").new().attach(picture,reward.first or f.secret or trophy)
			Soundscape.landed()
			var badges := PackedStringArray()
			if f.secret: badges.append(_t("Секретна риба","Secret fish"))
			if trophy: badges.append(_t("Трофей","Trophy"))
			badges.append("+%d XP" % reward.gained)
			_label(card,"  •  ".join(badges),35,MINT,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if reward.leveled:
				var up := _t("Рівень %d","Level %d") % Loc.level + "   •   +" + Loc.gold_text(reward.bonus)
				_label(card,up,37,GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var caption := _t("Вага","Weight") if "scale" in Loc.tackle.owned else _t("На око","Estimated")
			_label(card,caption+"   "+_weight(f.grams),44,GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if reward.first:
				_label(card,_t("Новий вид у щоденнику!", "New journal entry!"),32,MINT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if "scale" not in Loc.tackle.owned:
				_label(card,_t("Ваги для точного зважування є в магазині.", "Get scales in the shop for an exact weight."),30,MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if not reward.unlocked.is_empty():
				var award := _box(_panel(card,Color("193b38"),EDGE,16,10),true,14)
				var hat: bool = "hat" in reward.unlocked
				_image(award,Loc.achievements.art(true) if hat else preload("res://assets/ui/icon_masters.png"),94,94)
				var note := _t("Нове досягнення! Заберіть перлини в головному меню.", "Achievement unlocked! Claim pearls in the main menu.")
				if hat:
					note = _t("На гачку ще й трофейний капелюх! Перлини чекають у досягненнях.", "You also hooked a trophy hat! Claim your pearls in Achievements.")
				var caption_award := _label(award,note,30,GOLD,true)
				caption_award.name = "award_notice"
				caption_award.size_flags_horizontal = SIZE_EXPAND_FILL
				caption_award.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				caption_award.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_capacity(card)
			if f.species=="bleak" and f.grams<=100 and not Loc.tackle.is_feeder():
				_button(card,_t("На живця  +1","Use as live bait  +1"),_live_catch,false,Art.bottom_art("bleak")).name = "live_catch"
			var room := Loc.kept_grams()+f.grams <= Loc.tackle.capacity_g()
			if not room:
				var full := _label(card,_t("Бракує місця. Для наступного закиду оберіть більший садок.", "Not enough space. Choose a larger keepnet before the next cast."),32,GOLD)
				full.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var actions := _box(card,true,18)
			_button(actions,_release_caption(f),_release_catch.bind(_popup),not room).name = "release_catch"
			if room:
				var keep := _button(actions,_t("У садок","Keep"),_keep_catch,true)
				keep.name = "keep_catch"
				keep.size_flags_horizontal = SIZE_EXPAND_FILL
			return
		f.State.BROKEN:
			title = _t("Волосінь обірвалася", "Line snapped")
			message = _t("Гачок втрачено. Оберіть запасний або візьміть гачки №16 за 0 монет у магазині в розділі «Спорядження → Гачки».", "Hook lost. Choose a spare or get size 16 hooks for 0 gold in the shop under Gear → Hooks.")
			if Loc.tackle.is_feeder():
				var n := Loc.tackle.quantity(Loc.tackle.equipped.get("leader",""))
				message = _t("Повідець із гачком втрачено. Оберіть інший у «Моїх снастях».","Hooklength lost. Select another one in My tackle.")
				if n>0: message = _t("Замінено повідець із гачком. Залишилося %d шт.","New hooklength fitted. %d left.") % n
			elif Loc.tackle.equipped.has("hook"):
				message = _t("Запасний гачок встановлено. Залишилося %d шт.", "Spare hook fitted. %d left.") % Loc.tackle.quantity(Loc.tackle.equipped.hook)
		_:
			title = _t("Риба зійшла", "Fish escaped")
			message = _t("Підтягуйте рибу під час пауз між ривками.", "Pull between runs.")
	var body := _open(title)
	if f.lost_to_slack:
		_image(body,preload("res://assets/ui/map/slack_line.svg"),0,190)
		var reason := _label(body,_t("Слабкий натяг волосіні", "Too much slack in the line"),40,GOLD,true)
		reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if f.loose_drag:
			message = _t("Трохи затягніть фрикціон і підмотуйте між ривками.", "Tighten the drag a little and reel between runs.")
		elif f.reel:
			message = _t("Підмотуйте, щойно риба перестане тягнути.", "Reel in as soon as the fish stops pulling.")
		else:
			message = _t("Злегка підтягуйте рибу між ривками.", "Keep a gentle pull between runs.")
	var note := _label(body,message,36,CREAM if f.lost_to_slack else GOLD)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(body,_t("Далі","Continue"),close_popup,true).name = "continue_fishing"


func _release_catch(card: ColorRect) -> void:
	if card != _popup or not rig.fight or rig.fight.state != rig.fight.State.LANDED: return
	var f := rig.fight
	if close_popup():
		_level_notice(Loc.release_catch(f.species, f.grams, f.secret))


func _live_catch() -> void:
	if not is_instance_valid(_popup) or not rig.fight: return
	if rig.fight.species!="bleak" or rig.fight.grams>100 or Loc.tackle.is_feeder(): return
	if not Loc.tackle.save_bleak(rig.fight.grams): return
	Loc.save_settings()
	close_popup()


func _keep_catch() -> void:
	if not is_instance_valid(_popup): return
	if Loc.keep_fish(rig.fight.species,rig.fight.grams,rig.fight.secret):
		close_popup()


func _act() -> void:
	if is_instance_valid(_popup):
		return
	if rig.phase == Rig.Phase.HELD and not _within_limits(rig.distance_m,Loc.tackle.depth_dm):
		_depth_menu()
	elif rig.phase == Rig.Phase.HELD and (Loc.tackle.quantity(Loc.tackle.bait_id) == 0 or not Loc.tackle.bait_fits(Loc.tackle.bait_id) or Loc.tackle.overloaded(Loc.tackle.bait_id)):
		_bait_menu()
	elif rig.phase == Rig.Phase.HELD and Loc.tackle.dose()>0 and not Loc.tackle.packed:
		_feed_pressed()
	elif rig.phase == Rig.Phase.RETRIEVING and Loc.tackle.is_feeder() and not rig.fight:
		rig.feeder.speedup = not rig.feeder.speedup
		_bottom_readout()
	else:
		rig.act()


func _open(title: String, dismissible := true) -> VBoxContainer:
	_popup_dismissible = dismissible
	_popup = ColorRect.new()
	_popup.color = Color("040f1b85")
	add_child(_popup)
	_popup.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_popup.gui_input.connect(func(event: InputEvent):
		if dismissible and event is InputEventMouseButton and event.pressed:
			close_popup()
	)
	var center := CenterContainer.new()
	_popup.add_child(center)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := _panel(center,NAVY,EDGE,40,36)
	panel.mouse_filter = MOUSE_FILTER_STOP
	panel.custom_minimum_size.x = 836
	var body := _box(panel,false,26)
	var heading := _box(body,true,16)
	_label(heading,title,46,CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	if dismissible: _button(heading,"×",close_popup,false,null,42).name = "cancel"
	_refresh()
	return body


func handle_back() -> bool:
	# A catch awaits an explicit choice. Back must never release the fish.
	if not is_instance_valid(_popup): return false
	if _popup_dismissible: close_popup()
	return true


func close_popup() -> bool:
	if not is_instance_valid(_popup):
		return false
	if _cast_changed:
		Loc.save_settings()
		_cast_changed = false
	_popup.hide()
	_popup.queue_free()
	_popup = null
	if rig.fight: rig.fight.choosing_net = false
	visible = Loc.tackle.ready_to_fish()
	_refresh()
	return true


func _bait_menu() -> void:
	if not can_edit():
		return
	var body := _open(_t("Наживка","Bait"))
	var count := 0
	for id in Loc.tackle.available_baits():
		if Loc.tackle.quantity(id) == 0:
			continue
		count += 1
		var b := _button(body,_bait_name(id),_choose_bait.bind(id),Loc.tackle.bait_id == id,_bait_icon(id),40)
		b.name = "bait_" + id
		b.custom_minimum_size.y = 128
		if not Loc.tackle.bait_fits(id):
			b.disabled = true
			b.modulate.a = .7
			b.text += _t(" • №2 або 2/0"," • #2 or 2/0")
			b.add_theme_font_size_override("font_size",32)
		elif Loc.tackle.overloaded(id):
			b.disabled = true
			b.modulate.a = .75
			b.text += _t(" • понад тест"," • over test")
			b.add_theme_font_size_override("font_size",32)
		elif id==Gear.LIVE and Loc.tackle.has_item("scale"):
			b.text += _t(" • %d г"," • %d g") % Loc.tackle.minnow_grams()
			b.add_theme_font_size_override("font_size",35)
		b.add_theme_constant_override("icon_max_width",118)
	if Loc.tackle.live_rig() and Loc.tackle.overloaded(Gear.LIVE):
		var message := _t("З живцем вага перевищує тест. Оберіть легший монтаж або сомове вудилище.","A minnow would overload this rod. Use a lighter rig or the Wels rod.")
		_label(body,message,31,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if count > 1 and Loc.tackle.bait_mounted and Loc.tackle.bait_id != Gear.BREAD:
		var warning := _t("Знята з гачка наживка зникне.", "Changing bait discards the piece on the hook.")
		_label(body,warning,31,GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Gear.BREAD in Loc.tackle.available_baits():
		var tip := _t("Хліб безкоштовний. На нього ловляться дрібна плітка й верховодка.", "Bread is free. Use it for small roach and bleak.")
		if Loc.tackle.is_feeder(): tip = _t("На хліб із фідером ловиться дрібна плітка.", "Try free bread for small roach with a feeder.")
		if water == "tisza": tip = _bread_hint()
		var label := _label(body, tip, 32, MINT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif count < Loc.tackle.available_baits().size():
		var msg := _t("Купуйте наживки в магазині на карті.", "Buy bait in the shop on the map.")
		_label(body,msg,32,GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _choose_bait(id: String) -> void:
	if rig.phase != Rig.Phase.HELD or not Loc.tackle.select_bait(id):
		return
	Loc.save_settings()
	rig.configure()
	close_popup()


func _depth_menu() -> void:
	if not can_edit():
		return
	var body := _open(_t("Закидання","Cast setup"))
	_range_label = _label(body,"",32,GOLD)
	_distance = _setting(body,_t("Дальність закидання","Casting distance"),Bed.MIN_RANGE,_limit(Loc.tackle.depth_dm),rig.distance_m,true)
	if Loc.tackle.is_feeder():
		_bottom_setup(body)
		return
	_depth_control = _setting(body,_t("Спуск від поплавця","Hook drop"),Gear.MIN_DEPTH,Gear.depth_limit(Loc.tackle.equipped.rod),Loc.tackle.depth_dm,false)
	_distance.value_changed.connect(_change_cast)
	_depth_control.value_changed.connect(_change_cast)
	_change_cast()


# Change both controls as a single operation. Only a valid pair ever reaches
# the rig. The game state changes live, with one disk write on dismissal.
func _change_cast(_value := 0.) -> void:
	if Loc.tackle.is_feeder():
		_change_bottom()
		return
	var rod: String = Loc.tackle.equipped.rod
	var depth := roundi(_depth_control.value)
	var metres := mini(roundi(_distance.value), _limit(depth))
	_distance.set_block_signals(true)
	_distance.max_value = _limit(depth)
	_distance.set_value_no_signal(metres)
	_distance.set_block_signals(false)
	_distance_readout.text = _metres(metres)
	_depth_readout.text = _depth_text(depth)
	var caption := _t("Махова 5 м  •  спуск до 2,5 м  •  закид до ", "5 m whip  •  drop ≤ 2.5 m  •  cast up to ") if rod == "whip" else _t("Болонська • до ", "Bolognese • up to ")
	_range_label.text = caption + _metres(_limit(depth))
	if Loc.tackle.distance_m != metres or Loc.tackle.depth_dm != depth:
		_cast_changed = true
	Loc.tackle.distance_m = metres
	Loc.tackle.depth_dm = depth
	rig.distance_m = metres
	_layout()


func _setting(parent: Node, title: String, low: int, high: int, current: int, is_range: bool) -> HSlider:
	var box := _box(parent,false,4)
	var line := _box(box,true)
	_label(line,title,35,CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	var readout := _label(line,"",40,GOLD,true)
	var row := _box(box,true,24)
	var slider := HSlider.new()
	slider.name = "distance" if is_range else "depth"
	_button(row,"−",func(): slider.value -= 1,false,null,52).name = "closer" if is_range else "shallower"
	slider.min_value = low
	slider.max_value = high
	slider.step = 1
	slider.custom_minimum_size = Vector2(470,104)
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.add_theme_stylebox_override("slider",UITheme.make_panel_style(Color("405661"),EDGE,10,0,0,8))
	for key in ["grabber_area","grabber_area_highlight"]:
		slider.add_theme_stylebox_override(key,UITheme.make_panel_style(GOLD,GOLD,10,0,0,8))
	var knob := GradientTexture2D.new()
	knob.width = 62
	knob.height = 62
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(.5,.5)
	knob.fill_to = Vector2(.5,0)
	knob.gradient = Gradient.new()
	knob.gradient.offsets = PackedFloat32Array([0.,.77,.82,.94,1.])
	knob.gradient.colors = PackedColorArray([CREAM,GOLD,EDGE,CREAM,Color.TRANSPARENT])
	for state in ["grabber","grabber_highlight"]:
		slider.add_theme_icon_override(state,knob)
	if is_range: _distance_readout = readout
	else: _depth_readout = readout
	slider.value = current
	row.add_child(slider)
	_button(row,"+",func(): slider.value += 1,false,null,52).name = "farther" if is_range else "deeper"
	return slider


func _offer_net() -> void:
	var f := rig.fight
	f.choosing_net = true
	var id := f.required_net()
	var body := _open(_t("Потрібен підсак","Landing net needed"))
	_image(body,Art.accessory(id),280,280)
	var info := _t("Малий підсак для риби до 10 кг","Small net for fish under 10 kg")
	if id == "landing_large":
		info = _t("Для такої риби потрібен великий підсак.","This fish needs a large landing net.")
	_label(body,info,33,GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var price: int = Gear.ITEMS[id].price
	if Loc.gold >= price:
		var action := _t("Купити й підхопити","Buy and land") + "  ·  " + str(price)
		_button(body,action,_buy_net.bind(id),true,preload("res://assets/ui/map/icon_gold.png")).name = "buy_and_land"
	else:
		_label(body,_t("Бракує монет","Not enough gold"),34,GOLD)
	_button(body,_t("Відпустити","Release"),_let_go)


func _buy_net(id: String) -> void:
	if not rig.fight.choosing_net or not Loc.buy_tackle(id): return
	rig.fight.scoop(Loc.tackle)
	close_popup()


func _let_go() -> void:
	rig.fight.state = rig.fight.State.ESCAPED
	close_popup()

func _feed_pressed() -> void:
	var gear := Loc.tackle
	if is_instance_valid(_popup) or _throw.is_processing(): return
	if gear.is_feeder() and (not can_edit() or gear.dose()==0): return
	if rig.phase == Rig.Phase.AFLOAT:
		var before := gear.mix_grams
		var id := gear.take_ball()
		if id.is_empty(): return
		_throw.cast(id,rig.distance_m,Vector2(size.x*(.84 if Loc.left_handed else .16),size.y+60),rig.target,before-gear.mix_grams)
		Loc.save_settings()
		_refresh()
		return
	if not can_edit(): return
	var body := _open(_t("Прикормка","Groundbait"))
	if gear.is_feeder() and gear.mix_grams>0:
		_pack_panel(body)
		return
	if gear.balls > 0:
		var item: Dictionary = Gear.ITEMS[gear.mixture]
		_image(body,Art.feed("ball"),0,210).modulate = item.color
		_label(body,_t(item.label[0],item.label[1])+"  ×"+str(gear.balls),40,GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label(body,_t("Закиньте снасть і натисніть «Кинути».","Cast your rig, then tap Throw."),32,CREAM)
		_label(body,_t("Спершу підходить дрібнота. Дайте зграї час і підгодовуйте потроху. Зайвий корм послаблює клювання.",
			"Small fish arrive first. Give the school time and top up a little at a time. Too much feed slows the bite."),32,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	_image(body,Art.feed("bucket"),0,185)
	var available := false
	for id in Gear.MIXES:
		if gear.quantity(id) < 1: continue
		available = true
		var row := _box(body,true,16)
		_image(row,Art.feed(id),118,178)
		var label: Array = Gear.ITEMS[id].label
		var txt := _t(label[0],label[1]) + " ×" + str(gear.quantity(id))
		_label(row,txt,36,GOLD,true).size_flags_horizontal = SIZE_EXPAND_FILL
		var start := _button(row,_t("Замішати","Mix"),_mix.bind(id),true,null,32)
		start.name = id
		start.disabled = not gear.has_item("bucket")
	if not available or not gear.has_item("bucket"):
		var message := _t("Магазин → Спорядження", "Shop → Gear")
		if not gear.has_item("bucket"):
			message += _t("\nВідро — у розділі «Аксесуари».", "\nFind the bucket under Accessories.")
		if not available:
			message += _t("\nСуміші — у розділі «Прикормка».", "\nFind mixes under Groundbait.")
		_label(body,message,34,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif gear.is_feeder():
		_label(body,_t("Порція %d г • вистачить на %d закидів","%d g per cast • %d full casts") % [gear.dose(),floori(float(Gear.BAG_G)/gear.dose())],32,MUTED)
	else:
		_label(body,_t("З однієї пачки вийде %d куль.","One bag makes %d balls.") % Gear.BALLS_PER_BAG,32,MUTED)


func _mix(id: String) -> void:
	if not is_instance_valid(_popup) or not Loc.tackle.has_item("bucket") or Loc.tackle.quantity(id) <= 0 or Loc.tackle.balls > 0: return
	close_popup()
	var label: Array = Gear.ITEMS[id].label
	var body := _open(_t(label[0],label[1])+"  ·  "+_t("Замішування","Mixing"))
	var mixer := preload("res://scripts/feed_mixer.gd").new()
	mixer.name = "mixer"
	body.add_child(mixer)
	mixer.setup(id)
	var hint := _label(body,_t("Перемішуйте пальцем по колу","Stir in circles with your finger"),34,CREAM,true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := ProgressBar.new()
	bar.max_value = 1.
	bar.step = .001
	bar.show_percentage = false
	bar.custom_minimum_size.y = 25
	bar.add_theme_stylebox_override("background",UITheme.make_panel_style(Color("293e4a"),EDGE,12,0,0,0))
	bar.add_theme_stylebox_override("fill",UITheme.make_panel_style(GOLD,GOLD,12,0,0,0))
	body.add_child(bar)
	var water_button := _button(body,_t("Додати води","Add water"),Callable(),true)
	water_button.name = "water"
	water_button.disabled = true
	water_button.modulate.a = .42
	var done := _button(body,_t("Готово","Done"),_finish_mix,true)
	done.name = "finish_mix"
	done.hide()
	mixer.progress_changed.connect(func(value): bar.value = value)
	mixer.needs_water.connect(func():
		hint.text = _t("Час зволожити суміш","Time to wet the mix")
		water_button.disabled = false
		water_button.modulate.a = 1.
	)
	water_button.pressed.connect(func():
		mixer.add_water()
		hint.text = _t("Ще трохи перемішайте по колу","Keep stirring in circles")
		water_button.disabled = true
		water_button.modulate.a = .42
	)
	mixer.finished.connect(func():
		if not is_instance_valid(_popup) or not _popup.is_ancestor_of(mixer): return
		if not Loc.tackle.mix_bag(id): return
		Loc.save_settings()
		hint.text = _t("Прикормка готова!  •  %d куль","Groundbait ready!  •  %d balls") % Loc.tackle.balls
		if Loc.tackle.is_feeder():
			hint.text = _t("Готово • 1 000 г","Ready • 1,000 g")
			done.text = _t("До годівниці","Fill the feeder")
		hint.add_theme_color_override("font_color",MINT)
		water_button.hide()
		done.show()
	)


func _bottom_setup(body: Node) -> void:
	var g := Loc.tackle
	_distance.value_changed.connect(_change_cast)
	_flow_note = _label(body,"",30,MINT)
	_flow_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if g.is_heavy():
		var portrait := _box(body,true,16)
		_image(portrait,Art.bottom_art("lead150"),144,144)
		_label(portrait,_t("Сомова снасть • Wels 300","Catfish rig • Wels 300"),36,CREAM,true)
		var help := _t("Поставте живця або черв’яка. Шукайте ями на Дніпрі після заходу сонця. Для великого сома потрібен великий підсак.","Use a minnow or worm. Try the deep holes of the Dnipro after dusk. Bring a large landing net for big wels.")
		_label(body,help,31,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_change_bottom()
		return
	var head := _box(body,true,16)
	_image(head,Art.bottom_art("tips"),100,100)
	_label(head,_t("Вершинка","Quivertip"),36,CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	var row := _box(body,true,16)
	_tip_buttons.clear()
	for i in Gear.TIPS.size():
		var b := _button(row,_tip_name(i),_select_tip.bind(i),false,null,33)
		b.name = "tip_"+str(i)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		_tip_buttons.append(b)
	_tip_note = _label(body,"",31,MUTED)
	_tip_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_select_tip(g.tip)
	_change_bottom()


func _select_tip(index: int) -> void:
	var g := Loc.tackle
	if index!=g.tip:
		_cast_changed = true
		g.tip = index
		rig.feeder.model.configure(g)
	for i in _tip_buttons.size():
		var b := _tip_buttons[i]
		var accent: Color = rig.feeder.model.TIP_COLORS[i]
		for state in ["normal","hover","pressed"]:
			var style := b.get_theme_stylebox(state) as StyleBoxFlat
			style.bg_color = Color("35494c") if index==i else NAVY
			style.border_color = accent if index==i else EDGE
			style.set_border_width_all(4 if index==i else 2)
		b.text = ("✓  " if index==i else "")+_tip_name(i)
	_tip_note.text = [
		_t("М’яка для тихої води. Видно найменші дотики.","Soft for calm water. Shows the lightest taps."),
		_t("Середня для озер і помірної течії.","Medium for lakes and gentle current."),
		_t("Жорстка для сильної течії. Менше тремтить у струмені.","Stiff for fast rivers. Less flutter in the current.")
	][index]


func _change_bottom() -> void:
	var g := Loc.tackle
	var metres := roundi(_distance.value)
	if g.distance_m!=metres: _cast_changed = true
	g.distance_m = metres
	rig.distance_m = metres
	_distance_readout.text = _metres(metres)
	_range_label.text = _t("Закид %d / %d г  •  до ","Cast %d / %d g  •  up to ") % [g.cast_weight(),Gear.ITEMS[g.equipped.rod].test] + _metres(_limit(0))
	_range_label.modulate = Color("ff9473") if g.overloaded(g.bait_id) else Color.WHITE
	var final_m := Bottom.resting_point(water,g,metres)
	var note := _t("Снасть залишиться на місці","The rig should stay in place")
	if final_m!=metres:
		note = _t("Течія може змістити снасть до ","Current may move the rig to ")+_metres(final_m)
	elif water=="svitiaz":
		note = _t("Тиха вода • без знесення","Still water • no drift")
	if g.has_item("chart_"+water):
		var bed := Bed.bottom(water,final_m)
		if bed < Bed.MIN_WATER: note = _shallow_hint()
		note += _t("\nГлибина в точці лову  ","\nDepth at fishing spot  ")+_depth_text(bed)
	_flow_note.text = note
	_layout()


func _finish_mix() -> void:
	close_popup()
	if Loc.tackle.is_feeder(): _feed_pressed()


func _pack_panel(body: Node) -> void:
	var g := Loc.tackle
	var dose := g.dose()
	var row := _box(body,true,12)
	var preview := preload("res://scripts/cage_preview.gd").new()
	row.add_child(preview)
	var info := _box(row,false,12)
	var label: Array = Gear.ITEMS[g.mixture].label
	_label(info,_t(label[0],label[1]),42,CREAM,true)
	var grams := _label(info,"",34,GOLD)
	var count := _label(info,"",30,MUTED)
	var refresh := func():
		var left := g.mix_grams - (dose if g.packed else 0)
		grams.text = _t("У відрі  %d г","Bucket  %d g") % left
		count.text = _t("Повних порцій  %d","Full portions left  %d") % floori(float(left)/dose)
	refresh.call()
	var mass: int = Gear.ITEMS[g.equipped.terminal].mass
	var txt := _t("Годівниця %d г + корм %d г = %d г","Cage %d g + feed %d g = %d g") % [mass,dose,g.payload_grams()]
	_label(body,txt,32,CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if g.mix_grams < dose:
		_label(body,_t("Замало корму. Залишок можна кинути кулею під час ловлі на поплавок.","Not enough mix. Use the rest as a small ball on a float rig."),31,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_button(body,_t("Висипати залишок %d г","Discard remaining %d g") % g.mix_grams,func():
			g.empty_bucket()
			Loc.save_settings()
			close_popup()
			_feed_pressed()
		).name = "empty_bucket"
		return
	var charge := _button(body,"",Callable(),true)
	charge.name = "pack_cage"
	var done := _t("Набито • до закиду","Packed • back to rod")
	charge.text = done if g.packed else _t("Набити %d г","Pack %d g") % dose
	charge.pressed.connect(func():
		if g.packed:
			close_popup()
		elif g.pack_cage():
			Loc.save_settings()
			refresh.call()
			charge.text = done
			charge.icon = null
			charge.disabled = true
			var tween := charge.create_tween()
			tween.tween_interval(.53)
			tween.tween_callback(close_popup)
	)
