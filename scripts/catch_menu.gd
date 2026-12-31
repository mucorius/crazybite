extends "res://scripts/map_menu.gd"

const Catalog := preload("res://scripts/fish_catalog.gd")
const ATLAS := preload("res://assets/journal/dnipro.png")

func _fish_image(parent: Node, id: String, w: int, h: int, tint := Color.WHITE) -> void:
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(w, h)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	var item: Dictionary = Catalog.SPECIES[id]
	var bounds: Rect2 = item.bounds
	if item.has("atlas"):
		var sprite := AtlasTexture.new()
		sprite.atlas = load("res://assets/journal/%s.png" % item.atlas)
		sprite.region = bounds
		sprite.filter_clip = true
		var picture := _image(frame, sprite, 0, 0)
		picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		picture.modulate = tint
		return
	# Shared species such as perch use the Dnipro illustration on every page.
	var atlas_index := Catalog.WATERS.dnipro.find(id)
	var points := PackedVector2Array(Catalog.CUTS[atlas_index])
	var lower := PackedVector2Array(Catalog.CUTS[atlas_index + 1])
	lower.reverse()
	points.append_array(lower)
	var art := Polygon2D.new()
	art.polygon = points
	art.uv = points
	art.texture = ATLAS
	art.modulate = tint
	art.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.add_child(art)
	var fit := func():
		var factor := minf(frame.size.x / bounds.size.x, frame.size.y / bounds.size.y)
		art.scale = Vector2.ONE * factor
		art.position = frame.size * 0.5 - bounds.get_center() * factor
	frame.resized.connect(fit)
	fit.call()


func _exact_weight(grams: int) -> String:
	if grams < 1000: return str(grams) + _t(" г"," g")
	return ("%.3f" % (grams / 1000.)).replace(".",_t(",",".")) + _t(" кг"," kg")


func _weight(grams: int) -> String:
	var g := _t(" г"," g")
	var kg := _t(" кг"," kg")
	if grams == 0: return "0" + kg
	if "scale" in Loc.tackle.owned:
		return _exact_weight(grams)
	# Both the individual and combined weight use the same coarse bands.
	if grams < 25: return _t("до 25 г","under 25 g")
	var step := 25 if grams < 100 else (100 if grams < 500 else 250)
	if grams >= 1000: step = 500 if grams < 5000 else 1000
	var low := floori(float(grams)/step)*step
	if grams < 1000: return "%d–%d" % [low,low+step] + g
	return (str(low * .001) + "–" + str((low+step)*.001)).replace(".",_t(",",".")) + kg


func _release_caption(fish) -> String:
	var gain := Loc.Economy.release_xp(fish.species, fish.grams, fish.secret)
	return _t("Відпустити", "Release") + "  +%d XP" % gain


func _level_notice(bonus: int) -> void:
	if bonus <= 0: return
	var text := _t("Рівень %d", "Level %d") % Loc.level + "   •   +" + Loc.gold_text(bonus)
	var notice := _label(self, text, 40, GOLD, true)
	notice.add_theme_constant_override("outline_size", 12)
	notice.add_theme_color_override("font_outline_color", NAVY)
	notice.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	notice.position.y = 230
	var tween := notice.create_tween()
	tween.tween_interval(2.0)
	tween.tween_property(notice, "modulate:a", 0.0, 0.3)
	tween.tween_callback(notice.queue_free)


func _capacity(parent: Node) -> void:
	var total := Loc.kept_grams()
	var limit := Loc.tackle.capacity_g()
	var heading := _box(parent,true)
	_label(heading,_t("Садок","Keepnet"),34,CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	var amount := _weight(total)
	if total >= limit and "scale" not in Loc.tackle.owned:
		amount = _t("Заповнено","Full")
	_label(heading,amount + "  /  " + str(int(limit/1000.)) + _t(" кг"," kg"),34,GOLD,true)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 22
	bar.add_theme_stylebox_override("background",UITheme.make_panel_style(Color("293e4a"),EDGE,10,0,0,0))
	bar.add_theme_stylebox_override("fill",UITheme.make_panel_style(MINT if total < limit else GOLD,EDGE,10,0,0,0))
	bar.value = total * 100. / limit
	if "scale" not in Loc.tackle.owned and total < limit:
		bar.value = clampf(roundf(bar.value/5.)*5.,2. if total > 0 else 0.,95.)
	parent.add_child(bar)


func _fish_title(id: String, secret: bool) -> String:
	var fish := Loc.Economy.variant(id,secret)
	if fish.is_empty(): fish = Catalog.SPECIES[id]
	return _t(fish.uk,fish.en)
