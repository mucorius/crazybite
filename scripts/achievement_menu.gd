extends "res://scripts/catch_menu.gd"

const Pearl := preload("res://assets/ui/map/icon_pearl.png")
const ICONS := {
	"first": preload("res://assets/ui/map/icon_pin.png"),
	"travel": preload("res://assets/ui/map/compass_rose.png"),
	"night": preload("res://assets/ui/map/icon_moon.png"),
	"variety": preload("res://assets/ui/map/nav_journal.png"),
	"secrets": preload("res://assets/ui/map/icon_pearl.png"),
	"hundred": preload("res://assets/ui/map/nav_tackle.png"),
}
var _rows: BoxContainer
var _awards := Loc.achievements
var _balance: Label
var _collected: Label


func _ready() -> void:
	name = "Achievements"
	mouse_filter = MOUSE_FILTER_PASS
	_rows = _box(self,false,20)
	_rows.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_rows.minimum_size_changed.connect(_fit)
	_summary()
	# Put earned rewards within reach without making the list jump on claim.
	var ready := _awards.ready(Loc)
	for key in ready: _goal(key)
	for key in _awards.GOALS:
		if key not in ready and key not in _awards.claimed: _goal(key)
	for key in _awards.claimed: _goal(key)
	_fit()


func _fit() -> void:
	custom_minimum_size.y = _rows.get_combined_minimum_size().y


func _meter(parent: Node, fraction: float, color: Color) -> void:
	var track := ProgressBar.new()
	track.show_percentage = false
	track.custom_minimum_size.y = 14
	track.size_flags_horizontal = SIZE_EXPAND_FILL
	track.mouse_filter = MOUSE_FILTER_IGNORE
	for key in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(7)
		style.bg_color = Color("091419") if key=="background" else color
		track.add_theme_stylebox_override(key,style)
	track.value = 100. * fraction
	parent.add_child(track)


func _summary() -> void:
	var box := _box(_panel(_rows,Color("173533"),Color("b19c67"),30,24),false,12)
	var top := _box(box,true,16)
	var level := _t("Рівень %d","Level %d") % Loc.level
	_label(top, level,42,CREAM,true).size_flags_horizontal = SIZE_EXPAND_FILL
	var purse := _box(_panel(top,Color("11282b"),Color("728478"),20,8),true)
	_image(purse,Pearl,55,55)
	_balance = _label(purse,Loc.format_number(Loc.pearls),36,CREAM,true)
	var start := Loc.Economy.threshold(Loc.level)
	var need := Loc.Economy.threshold(Loc.level+1)-start
	var xp := Loc.xp - start
	_meter(box,float(xp)/need,MINT)
	var line := _box(box,true)
	_label(line,"%d / %d XP" % [xp,need],29,MINT,true).size_flags_horizontal = SIZE_EXPAND_FILL
	_label(line,_t("Далі  +","Next level  +")+Loc.gold_text(Loc.Economy.level_bonus(Loc.level+1)),29,GOLD)
	_collected = _label(_rows,"",31,GOLD,true)
	_refresh_totals()


func _refresh_totals() -> void:
	_balance.text = Loc.format_number(Loc.pearls)
	_collected.text = _t("Нагород отримано   %d / %d","Rewards claimed   %d / %d") % [_awards.claimed.size(),_awards.GOALS.size()]


func _goal(key: String) -> void:
	var spec: Array = _awards.GOALS[key]
	var target: int = spec[0]
	var value := mini(_awards.progress(Loc,key),target)
	var n := 0 if Loc.language=="uk" else 1
	var ready := _awards.available(Loc,key)
	var done := key in _awards.claimed
	var frame := _panel(_rows,Color("302416") if ready else NAVY, GOLD if ready else Color("51616a"),22,22)
	frame.name = "goal_" + key
	var row := _box(frame,true,23)
	var icon := _panel(row,Color("182f3a"), Color("45606b"),6,6)
	icon.custom_minimum_size = Vector2(148,148)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	if key in _awards.TROPHY_SPECIES:
		icon.get_theme_stylebox("panel").bg_color = Color("ecdcb9")
		_fish_image(icon,key,136,132)
	elif key=="hat":
		_image(icon,_awards.art(true),136,132)
	else:
		_image(icon,ICONS.get(key,preload("res://assets/ui/icon_masters.png")),119,119)
	var content := _box(row,false,10)
	var line := _box(content,true,14)
	var caption := _label(line,spec[2+n],36,CREAM,true)
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_image(line,Pearl,44,44)
	_label(line,"+%d" % spec[1],32,GOLD,true)
	var detail: String = spec[4+n]
	if key in _awards.TROPHY_SPECIES:
		var kg := str(Loc.Economy.FISH[key][1]*.001).replace(".",_t(",","."))
		detail = detail.trim_suffix(".") + _t(" від %s кг."," of at least %s kg.") % kg
	_label(content,detail,30,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var foot := _box(content,true,18)
	_meter(foot,float(value)/target,MINT if value==target else Color("efad46"))
	_label(foot,"%d / %d" % [value,target],29,MINT if value==target else GOLD,true)
	if done:
		_claimed(foot)
	elif ready:
		var claim := _button(content,_t("Забрати нагороду","Claim reward"),_claim.bind(key,frame,foot),true,null,32)
		claim.name = "claim_"+key
		claim.custom_minimum_size.y = 92


func _claimed(foot: Node) -> void:
	_label(foot,_t("Отримано","Claimed"),28,MINT,true)


func _claim(key: String, frame: PanelContainer, foot: Control) -> void:
	if key in _awards.claimed: return
	var button := frame.find_child("claim_"+key,true,false) as Button
	if not Loc.claim_achievement(key):
		button.text = _t("Не збережено. Спробуйте ще","Couldn’t save. Retry")
		return
	button.disabled = true
	button.hide()
	frame.get_theme_stylebox("panel").border_color = Color("557b6e")
	frame.get_theme_stylebox("panel").bg_color = NAVY
	_claimed(foot)
	_refresh_totals()
	Soundscape.landed()
