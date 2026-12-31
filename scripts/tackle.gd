extends RefCounted

# Equipment and saved rigs reference inventory by stable ID.
const SLOTS := ["rod", "reel", "line", "float", "hook"]
const BREAD := "bread"
const BAITS := ["worm", "maggot", BREAD, "dough", "corn"]
const STARTER := ["whip", "mono14", "stick", "hook16"]
const STARTER_DEPTH_DM := 4
const STARTER_RANGE_M := 7
const BOTTOM_SLOTS := ["rod","reel","line","leader","terminal"]
const ALL_SLOTS := SLOTS + ["leader","terminal"]
const TIPS := [1.5, 2., 3.] # oz, tip stiffness only, not the rod test
const LIVE := "livebait"
const MINNOW_G := 25
const BAIT_PACK := 10
const MIN_DEPTH := 3  # Decimetres
const MAX_DEPTH := 40
const MIXES := ["feed_bream","feed_all","feed_carp"]
const BALLS_PER_BAG := 6
const ITEMS := {
	"feeder": {"slot":"rod", "bottom":true, "price":370, "test":100, "length_m":3.66, "reach":105,
		"load":9., "reel":true, "reels":[5000,6000],"lines":{"braid":[12,20]}, "label":["Фідер Aero 100","Aero 100 feeder"]},
	"wels": {"slot":"rod","bottom":true,"heavy":true,"price":1190,"test":300,"min_mass":150,"length_m":3.,"reach":88,
		"load":30.,"reel":true,"reels":[10000],"lines":{"braid":[40,40]},"label":["Сомове Wels 300","Wels 300 catfish"]},
	"reel5000": {"slot":"reel","bottom":true,"price":380,"size":5000,"pickup_cm":80.,"scale":1.39,
		"ratio":4.7,"drag":11,"mass":250,"bearings":"5+1","capacity":"0.35 / 175","label":["Aero XR 5000","Aero XR 5000"]},
	"reel6000": {"slot":"reel","bottom":true,"price":555,"size":6000,"pickup_cm":86.,"scale":1.55,
		"ratio":4.9,"drag":12,"mass":390,"bearings":"4","capacity":"0.28 / 150","label":["N’Zon 6000","N’Zon 6000"]},
	"reel10000":{"slot":"reel","bottom":true,"heavy":true,"price":1350,"size":10000,"pickup_cm":117.,"scale":1.96,
		"ratio":5.7,"drag":15,"mass":640,"bearings":"6","capacity":"0.37 / 300","label":["Wels Power 10000","Wels Power 10000"]},
	"pe12": {"slot":"line","bottom":true,"price":83,"diameter":12,"load":5.2,"type":"braid"},
	"pe16": {"slot":"line","bottom":true,"price":119,"diameter":16,"load":7.,"type":"braid"},
	"pe20": {"slot":"line","bottom":true,"price":162,"diameter":20,"load":9.,"type":"braid"},
	"pe40": {"slot":"line","bottom":true,"heavy":true,"price":368,"diameter":40,"load":29.,"type":"braid"},
	"leader12":{"slot":"leader","bottom":true,"pack":10,"price":10,"size":12,"diameter":12,"cm":80,"load":1.65,"target":["Плітка, карась","Roach, crucian"]},
	"leader10":{"slot":"leader","bottom":true,"pack":10,"price":13,"size":10,"diameter":14,"cm":70,"load":2.2,"target":["Лящ, окунь","Bream, perch"]},
	"leader8":{"slot":"leader","bottom":true,"pack":10,"price":16,"size":8,"diameter":16,"cm":60,"load":2.85,"target":["Лящ, лин, головень","Bream, tench, chub"]},
	"leader6":{"slot":"leader","bottom":true,"pack":8,"price":20,"size":6,"diameter":20,"cm":55,"load":3.8,"target":["Короп, марена","Carp, barbel"]},
	"leader4":{"slot":"leader","bottom":true,"pack":6,"price":23,"size":4,"diameter":23,"cm":50,"load":4.9,"target":["Короп, вугор","Carp, eel"]},
	"leader2":{"slot":"leader","bottom":true,"pack":6,"price":28,"size":2,"diameter":28,"cm":45,"load":6.2,"target":["Великий короп, сом","Large carp, wels"]},
	"leader_half":{"slot":"leader","bottom":true,"pack":4,"price":38,"size":"2/0","diameter":35,"cm":65,"load":8.4,"target":["Сом · живець","Wels · live bait"]},
	"leader_wels":{"slot":"leader","bottom":true,"heavy":true,"pack":3,"price":85,"size":"4/0","diameter":60,"cm":85,"load":23.,
		"target":["Сом · Wels 300","Catfish · Wels 300"],"label":["Силовий №4/0","Heavy #4/0"]},
	"leader_wels5":{"slot":"leader","bottom":true,"heavy":true,"pack":3,"price":99,"size":"5/0","diameter":70,"cm":90,"load":27.,
		"target":["Трофейний сом · Wels 300","Trophy wels · Wels 300"],"label":["Силовий №5/0","Heavy #5/0"]},
	"cage30":{"slot":"terminal","bottom":true,"price":18,"mass":30,"dose":15,"grip":.18,"label":["Овальна • 30 г","Oval cage · 30 g"]},
	"cage50":{"slot":"terminal","bottom":true,"price":27,"mass":50,"dose":20,"grip":.52,"label":["Прямокутна • 50 г","Box cage · 50 g"]},
	"cage75":{"slot":"terminal","bottom":true,"price":44,"mass":75,"dose":25,"grip":.98,"label":["З ґрунтозачепами • 75 г","Gripper cage · 75 g"]},
	"lead60":{"slot":"terminal","bottom":true,"price":20,"mass":60,"dose":0,"grip":.64,"label":["Ковзне грузило • 60 г","Running lead · 60 g"]},
	"lead150":{"slot":"terminal","bottom":true,"heavy":true,"price":61,"mass":150,"dose":0,"grip":1.27,"label":["Ковзне Wels • 150 г","Wels lead · 150 g"]},
	"fork":{"slot":"accessory","bottom":true,"price":32,"label":["Рогачик","Bankstick"]},
	"bell":{"slot":"accessory","bottom":true,"price":14,"label":["Дзвінок на кліпсі","Clip-on bells"]},
	"livebait":{"slot":"bait","pack":5,"price":22,"label":["Живець","Live bait"]},
	"bucket": {"slot":"accessory", "price":18, "label":["Відро","Bucket"]},
	"feed_bream": {"slot":"feed","price":12,"pack":1,"label":["Лящ","Bream"],"color":Color("ca9275")},
	"feed_all": {"slot":"feed","price":9,"pack":1,"label":["Універсал","Universal"],"color":Color("eee1ac")},
	"feed_carp": {"slot":"feed","price":16,"pack":1,"label":["Короп","Carp"],"color":Color("ffb564")},
	"chart_svitiaz": {"slot":"chart", "price":25, "water":"svitiaz"},
	"chart_dnipro": {"slot":"chart", "price":35, "water":"dnipro"},
	"chart_tisza": {"slot":"chart", "price":30, "water":"tisza"},
	"net5": {"slot":"keepnet", "price":0, "kg":5},
	"net10": {"slot":"keepnet", "price":140, "kg":10},
	"net20": {"slot":"keepnet", "price":350, "kg":20},
	"net40": {"slot":"keepnet", "price":850, "kg":40},
	"net80": {"slot":"keepnet", "price":2100, "kg":80},
	"scale": {"slot":"scale", "price":110},
	"landing_small": {"slot":"landing", "price":105},
	"landing_large": {"slot":"landing", "price":720},
	"worm": {"slot":"bait", "price":8, "sprite":8, "label":["Черв’як","Worm"]},
	"maggot": {"slot":"bait", "price":6, "sprite":9, "label":["Опариш","Maggot"]},
	"bread": {"slot":"bait", "price":0, "sprite":10, "label":["Хліб","Bread"]},
	"dough": {"slot":"bait", "price":6, "sprite":11, "label":["Тісто","Dough"]},
	"corn": {"slot":"bait", "price":12, "sprite":12, "label":["Кукурудза","Sweetcorn"]},
	"whip": {"slot":"rod", "price":0, "length_m":5, "sprite":6, "load":3.0, "reel":false, "lines":{"mono":[14,18]}},
	"bolo": {"slot":"rod", "price":280, "length_m":4, "sprite":7, "load":5.0, "reel":true, "lines":{"mono":[14,22], "braid":[8,10]}},
	# Full-spool cm/handle turn, mean of Shimano Sienna and Daiwa 23 Ninja LT.
	# Standard gearing only (1000, 2000, C3000/3000-C, 4000/4000-C).
	"reel1000": {"slot":"reel", "price":90, "size":1000, "pickup_cm":62.5, "scale":1.},
	"reel2000": {"slot":"reel", "price":225, "size":2000, "pickup_cm":69.5, "scale":1.15},
	"reel3000": {"slot":"reel", "price":420, "size":3000, "pickup_cm":75.5, "scale":1.24},
	"reel4000": {"slot":"reel", "price":720, "size":4000, "pickup_cm":82., "scale":1.31},
	# Diameters in hundredths of a millimetre.
	"mono14": {"slot":"line", "price":0, "sprite":1, "type":"mono", "diameter":14, "load":1.8},
	"mono18": {"slot":"line", "price":22, "sprite":1, "type":"mono", "diameter":18, "load":2.8},
	"mono22": {"slot":"line", "price":45, "sprite":1, "type":"mono", "diameter":22, "load":4.0},
	"braid08": {"slot":"line", "price":80, "sprite":2, "type":"braid", "diameter":8, "load":3.2},
	"braid10": {"slot":"line", "price":130, "sprite":2, "type":"braid", "diameter":10, "load":4.5},
	"stick": {"slot":"float", "price":0, "sprite":3, "weight":1.0},
	"pear": {"slot":"float", "price":23, "sprite":4, "weight":2.5},
	"hook16": {"slot":"hook", "pack":14, "price":0, "sprite":5, "size":16, "height_px":15.},
	"hook12": {"slot":"hook", "pack":13, "price":5, "sprite":5, "size":12, "height_px":19.},
	"hook10": {"slot":"hook", "pack":12, "price":7, "sprite":5, "size":10, "height_px":23.},
	"hook8": {"slot":"hook", "pack":10, "price":10, "sprite":5, "size":8, "height_px":28.},
	"hook6": {"slot":"hook", "pack":6, "price":14, "sprite":5, "size":6, "height_px":32.},
	"hook2": {"slot":"hook", "pack":8, "price":18, "sprite":5, "size":2, "height_px":40.},
	"hook_half": {"slot":"hook", "pack":6, "price":26, "sprite":5, "size":"2/0", "height_px":51.},
}

# Bait and depth are chosen at the water independently of saved rigs.
var bait_id := ""
# Stock includes the portion on the hook until it is lost or removed.
var bait_mounted := false
var stock: Dictionary[String, int] = {}
# Shop minnows have one standard weight. Only the fish saved from a
# catch need extra data, grouped by weight rather than by individual ID.
var bleak_weights: Dictionary[int,int] = {}
var depth_dm := 10
var distance_m := 8
var owned: Array[String] = ["net5"]
var equipped := {}
var rigs: Array[Dictionary] = []
var rig_names: Array[String] = []
var active_net := "net5"
var mixture := ""
# Only the active method owns the bait. The other setup and its range
# stay parked so switching at the bank never overwrites a float rig.
var bottom_mode := false
var parked := {}
var parked_range := 34
var tip := 1
var mix_grams := 0
var packed := false
const BAG_G := 1000
var balls: int:
	get: return ceili(float(mix_grams) * BALLS_PER_BAG / BAG_G)


func is_feeder() -> bool:
	return bottom_mode


func is_heavy() -> bool:
	return is_feeder() and equipped.get("rod","")=="wels"


func switch_method(bottom: bool) -> void:
	if bottom_mode == bottom: return
	var old := equipped
	equipped = parked
	parked = old
	var old_range := distance_m
	distance_m = parked_range
	parked_range = old_range
	bottom_mode = bottom
	# A packed but uncast dose is still in the bucket.
	packed = false
	if not bait_fits(bait_id):
		bait_id = ""
		bait_mounted = false
	clamp_cast()


func available_baits() -> Array:
	if is_heavy(): return [LIVE,"worm"]
	return BAITS + [LIVE] if is_feeder() else BAITS


func live_rig() -> bool:
	return is_feeder() and equipped.get("leader","") in ["leader_half","leader2","leader_wels","leader_wels5"]


func bait_fits(id: String) -> bool:
	return live_rig() if id == LIVE else id in available_baits()


func hook_height() -> float:
	if is_feeder():
		if not equipped.has("leader"): return 0.
		var size = ITEMS[equipped.leader].size
		if size is String: return {"2/0":51., "4/0":60., "5/0":66.}[size]
		if size == 4: return 36.
		return ITEMS["hook"+str(size)].height_px
	return ITEMS.get(equipped.get("hook",""),{}).get("height_px",0.)


func dose() -> int:
	return ITEMS.get(equipped.get("terminal",""),{}).get("dose",0)


func payload_grams() -> int:
	return ITEMS.get(equipped.get("terminal",""),{}).get("mass",0) + dose()


func save_bleak(grams: int) -> bool:
	if grams<=0 or grams>100: return false
	stock[LIVE] = quantity(LIVE)+1
	bleak_weights[grams] = bleak_weights.get(grams,0)+1
	return true


func minnow_grams() -> int:
	if quantity(LIVE)==0: return 0
	var room: int = ITEMS.get(equipped.get("rod",""),{}).get("test",0)-payload_grams()
	# Pick the largest fish the rod can cast. If none fit, show the
	# lightest available one so the player can choose a lighter lead.
	var bought := quantity(LIVE)
	var best := 0
	var lightest := 101
	for grams in bleak_weights:
		bought -= bleak_weights[grams]
		lightest = mini(lightest,grams)
		if grams<=room: best = maxi(best,grams)
	if bought>0:
		lightest = mini(lightest,MINNOW_G)
		if MINNOW_G<=room: best = maxi(best,MINNOW_G)
	return best if best else lightest


func cast_weight() -> int:
	return payload_grams() + (minnow_grams() if bait_id==LIVE else 0)


func overloaded(id: String) -> bool:
	if not is_feeder() or not equipped.has("rod"): return false
	var weight := payload_grams() + (minnow_grams() if id==LIVE else 0)
	return weight > ITEMS[equipped.rod].test


func pack_cage() -> bool:
	if not is_feeder() or packed or dose() == 0 or mix_grams < dose() or mixture not in MIXES: return false
	packed = true
	return true


func mix_bag(id: String) -> bool:
	if id not in MIXES or not has_item("bucket") or quantity(id) < 1 or mix_grams > 0:
		return false
	stock[id] -= 1
	mixture = id
	mix_grams = BAG_G
	return true


func empty_bucket() -> void:
	mix_grams = 0
	mixture = ""
	packed = false


func take_ball() -> String:
	if mix_grams <= 0 or is_feeder(): return ""
	var id := mixture
	# Split the whole kilogram into six balls, including integer rounding.
	mix_grams -= ceili(float(mix_grams) / balls)
	if mix_grams == 0: empty_bucket()
	return id


static func pack_size(id: String) -> int:
	return BAIT_PACK if id in BAITS else ITEMS[id].get("pack", 0)


func quantity(id: String) -> int:
	return stock.get(id, 0)


func has_item(id: String) -> bool:
	return id in owned or quantity(id) > 0


func add_item(id: String) -> void:
	var pack := pack_size(id)
	if id == "hook16":
		# Refill one free pack. Keep any larger stock bought in older versions.
		stock[id] = maxi(pack, quantity(id))
	elif pack > 0:
		stock[id] = quantity(id) + pack
	elif id not in owned:
		owned.append(id)


func select_bait(id: String) -> bool:
	if not bait_fits(id) or quantity(id) == 0 or overloaded(id):
		return false
	if bait_id != id:
		discard_mounted_bait()
	bait_id = id
	bait_mounted = true
	return true


func discard_mounted_bait() -> void:
	if not bait_mounted: return
	if bait_id==LIVE:
		var grams := minnow_grams()
		if bleak_weights.has(grams):
			bleak_weights[grams] -= 1
			if bleak_weights[grams] <= 0: bleak_weights.erase(grams)
	stock[bait_id] -= 1
	# Keep the bait type for the current cast, even on the last piece.
	bait_mounted = false


func begin_cast() -> bool:
	if quantity(bait_id) == 0 or not bait_fits(bait_id) or not ready_to_fish() or overloaded(bait_id):
		return false
	if dose() > 0:
		if not packed or mix_grams < dose() or mixture not in MIXES: return false
		mix_grams -= dose()
		packed = false
		if mix_grams == 0: empty_bucket()
	bait_mounted = true
	# Soft baits wash off. Others last until hooked, stolen or removed.
	if bait_id in [BREAD, "dough"]:
		discard_mounted_bait()
	return true


func starter_ready() -> bool:
	if bait_id != BREAD or depth_dm != STARTER_DEPTH_DM or distance_m != STARTER_RANGE_M: return false
	for id in STARTER:
		if equipped.get(ITEMS[id].slot) != id: return false
	return quantity("hook16") >= pack_size("hook16")


func equip_starter() -> void:
	switch_method(false)
	for id in STARTER:
		add_item(id)
		equip(id)
	# Put the previous bait away with the old rig, without charging a cast.
	bait_mounted = false
	if quantity(BREAD) == 0: add_item(BREAD)
	select_bait(BREAD)
	depth_dm = STARTER_DEPTH_DM
	distance_m = STARTER_RANGE_M


static func hook_ids() -> Array[String]:
	var ids: Array[String] = []
	for id in ITEMS:
		if ITEMS[id].slot == "hook":
			ids.append(id)
	return ids


# A fixed-line pole can reach with its blank plus a line of the same length.
# Reel tackle pays out line during the cast.
static func cast_limit(rod_id: String, depth: int) -> int:
	var rod: Dictionary = ITEMS[rod_id]
	if rod.has("reach"): return rod.reach
	var length: int = rod.length_m
	if rod.reel:
		return length * 6
	# Both sections share one fixed rig. Round down only after deducting
	# the submerged line so even an extra 10 cm costs real reach.
	var line_dm := length * 10
	var tip_reach_dm := length * 10 - 10 # one metre for the angle of the held rod
	return floori((tip_reach_dm + line_dm - depth) / 10.)


static func depth_limit(rod_id: String) -> int:
	var rod: Dictionary = ITEMS[rod_id]
	return MAX_DEPTH if rod.reel else mini(MAX_DEPTH, rod.length_m * 5)


func clamp_cast() -> void:
	depth_dm = clampi(depth_dm, MIN_DEPTH, depth_limit(equipped.get("rod","bolo")))
	distance_m = clampi(distance_m, 2, reach_m())


func reach_m() -> int:
	var reach := cast_limit(equipped.get("rod","feeder" if bottom_mode else "bolo"),depth_dm)
	if not bottom_mode or is_heavy(): return reach
	# A small light cage and thicker braid cost distance.
	var diameter: int = ITEMS.get(equipped.get("line",""),{}).get("diameter",12)
	var loss := 0
	if equipped.get("terminal","") == "cage30": loss = 25
	if equipped.get("terminal","") == "cage50": loss = 8
	return reach - loss - maxi(0,diameter-12)


func required_slots() -> Array:
	return _slots_for(equipped.get("rod",""))


func _slots_for(rod_id: String) -> Array:
	if bottom_mode: return BOTTOM_SLOTS.duplicate()
	var result := SLOTS.duplicate()
	if not ITEMS.get(rod_id, {}).get("reel", false):
		result.erase("reel")
	return result


func fits(id: String) -> bool:
	return _fits_rod(id,equipped.get("rod",""))


func _fits_rod(id: String, rod_id: String) -> bool:
	if not ITEMS.has(id) or ITEMS[id].slot not in ALL_SLOTS:
		return false
	var item: Dictionary = ITEMS[id]
	if item.get("bottom",false) != bottom_mode: return false
	if item.slot == "rod":
		return true
	if rod_id.is_empty(): return false
	var rod: Dictionary = ITEMS[rod_id]
	if item.get("heavy",false) != rod.get("heavy",false): return false
	if item.slot == "reel":
		return rod.reel and (not bottom_mode or item.size in rod.reels)
	if item.slot == "terminal":
		return item.mass >= rod.get("min_mass",0) and item.mass + item.dose <= rod.test
	if item.slot == "line":
		var limits: Array = rod.lines.get(item.type, [])
		return not limits.is_empty() and item.diameter >= limits[0] and item.diameter <= limits[1] and item.load <= rod.load
	return true


func equip(id: String) -> bool:
	if not has_item(id) or not fits(id):
		return false
	var slot: String = ITEMS[id].slot
	if slot in ["terminal","rod"] and id != equipped.get(slot): packed = false
	equipped[slot] = id
	if slot == "rod":
		for other in equipped.keys():
			if not fits(equipped[other]):
				equipped.erase(other)
	if not bait_fits(bait_id):
		bait_id = ""
		bait_mounted = false
	clamp_cast()
	return true


func remove(slot: String) -> void:
	if slot in ["rod","terminal"]: packed = false
	if slot == "rod":
		equipped.clear()
	else:
		equipped.erase(slot)


func needs_bankstick() -> bool:
	# Both bottom rods share one permanent bankstick, separate from rig slots.
	return bottom_mode and not has_item("fork")


func ready_to_fish() -> bool:
	if needs_bankstick(): return false
	for slot in required_slots():
		var id: String = equipped.get(slot, "")
		if not has_item(id) or not fits(id) or ITEMS[id].slot != slot:
			return false
	return true


# Plan a single compatible outfit. A partly built rod keeps its selected
# parts, and an empty slot is never filled with gear from a different set.
func assembly_plan() -> Dictionary:
	if needs_bankstick(): return {}
	for rod_id in ITEMS:
		if ITEMS[rod_id].slot!="rod" or not has_item(rod_id) or not fits(rod_id): continue
		if equipped.has("rod") and equipped.rod!=rod_id: continue
		var plan := {"rod":rod_id}
		var slots := _slots_for(rod_id)
		for slot in slots:
			if slot=="rod": continue
			if equipped.has(slot) and has_item(equipped[slot]) and _fits_rod(equipped[slot],rod_id):
				plan[slot] = equipped[slot]
				continue
			for id in ITEMS:
				if ITEMS[id].slot==slot and has_item(id) and _fits_rod(id,rod_id):
					plan[slot] = id
					break
		if plan.size()==slots.size(): return plan
	return {}


func save_rig() -> bool:
	if not ready_to_fish() or equipped in rigs:
		return false
	rigs.append(equipped.duplicate())
	rig_names.append("")
	return true


# Preserve purchased gear, active setups and saved rigs from older builds.
func _current_id(id: Variant) -> String:
	if not id is String:
		return ""
	return "hook12" if id == "hook14" else id


func _load_slots(value: Variant, template := false) -> void:
	equipped.clear()
	if value is Dictionary:
		# Restore the rod first so compatibility checks also apply to old saves.
		for slot in ALL_SLOTS:
			var id := _current_id(value.get(slot))
			if ITEMS.has(id) and ITEMS[id].slot == slot:
				# A rig is a recipe. Losing its hook must not delete the recipe.
				if template and slot in ["hook","leader"] and fits(id):
					equipped[slot] = id
				else:
					equip(id)


func restore(cfg: ConfigFile) -> void:
	owned.assign(["net5"])
	for id in STARTER:
		if pack_size(id) == 0: add_item(id)
	stock.clear()
	var legacy := not cfg.has_section_key("tackle", "stock")
	var amounts = cfg.get_value("tackle", "stock", {})
	if amounts is Dictionary:
		for id in ITEMS:
			var n = amounts.get(id, 0)
			if pack_size(id) > 0 and n is int and n > 0:
				stock[id] = n
	bleak_weights.clear()
	var left := quantity(LIVE)
	var weights = cfg.get_value("tackle","bleak_weights",{})
	if weights is Dictionary:
		for grams in weights:
			var count = weights[grams]
			if grams is int and grams>0 and grams<=100 and count is int and count>0 and left>0:
				bleak_weights[grams] = mini(left,count)
				left -= bleak_weights[grams]
	equipped.clear()
	var inventory = cfg.get_value("tackle", "owned", [])
	if inventory is Array:
		for entry in inventory:
			var id := _current_id(entry)
			if ITEMS.has(id) and not has_item(id) and (legacy or pack_size(id) == 0):
				add_item(id)
	# Unlimited bread had no stock entry. Keep an empty pack empty on subsequent loads.
	if not stock.has(BREAD):
		stock[BREAD] = 0 if amounts is Dictionary and amounts.has(BREAD) else BAIT_PACK
	active_net = "net5"
	var selected = cfg.get_value("tackle","active_net","")
	for id in owned:
		if ITEMS[id].slot == "keepnet" and ITEMS[id].kg > ITEMS[active_net].kg:
			active_net = id
	if selected is String and selected in owned and ITEMS[selected].slot == "keepnet":
		active_net = selected
	var mix = cfg.get_value("tackle","mixture","")
	var n_balls = cfg.get_value("tackle","balls",0)
	var grams = cfg.get_value("tackle","mix_grams",floori(n_balls*float(BAG_G)/BALLS_PER_BAG) if n_balls is int else 0)
	mix_grams = clampi(grams,0,BAG_G) if grams is int and mix in MIXES and has_item("bucket") else 0
	mixture = mix if mix_grams else ""
	var oz = cfg.get_value("tackle","tip",1)
	tip = clampi(oz,0,TIPS.size()-1) if oz is int else 1
	rigs.clear()
	rig_names.clear()
	var names = cfg.get_value("tackle","rig_names",[])
	var saved = cfg.get_value("tackle", "rigs", [])
	if saved is Array:
		for i in saved.size():
			if not saved[i] is Dictionary: continue
			bottom_mode = ITEMS.get(saved[i].get("rod",""),{}).get("bottom",false)
			_load_slots(saved[i], true)
			if equipped.has("leader" if bottom_mode else "hook") and equipped.size() == required_slots().size() and equipped not in rigs:
				rigs.append(equipped.duplicate())
				var title = names[i] if names is Array and i < names.size() else ""
				rig_names.append(title.strip_edges().left(24) if title is String else "")
	bottom_mode = not (cfg.get_value("tackle","bottom",false) == true)
	_load_slots(cfg.get_value("tackle","parked",{}))
	parked = equipped.duplicate()
	var other_range = cfg.get_value("tackle","parked_range",8 if not bottom_mode else 34)
	parked_range = other_range if other_range is int else 8
	bottom_mode = not bottom_mode
	_load_slots(cfg.get_value("tackle", "equipped", {}))
	packed = dose() > 0 and mix_grams >= dose() and cfg.get_value("tackle","packed",false) == true
	var bait = cfg.get_value("tackle", "bait", "")
	bait_id = bait if bait is String and bait_fits(bait) and quantity(bait) > 0 else ""
	bait_mounted = not bait_id.is_empty() and cfg.get_value("tackle", "bait_mounted", true) == true
	var depth = cfg.get_value("tackle", "depth_dm", 10)
	depth_dm = clampi(depth, MIN_DEPTH, MAX_DEPTH) if depth is int else 10
	var distance = cfg.get_value("tackle", "distance_m", 8)
	distance_m = distance if distance is int else 8
	clamp_cast()

func use_rig(index: int) -> void:
	switch_method(ITEMS[rigs[index].rod].get("bottom",false))
	packed = false
	_load_slots(rigs[index])
	clamp_cast()


func lose_hook() -> void:
	var slot := "leader" if bottom_mode else "hook"
	var id: String = equipped.get(slot, "")
	if quantity(id) == 0: return
	stock[id] -= 1
	if stock[id] == 0:
		equipped.erase(slot)


func capacity_g() -> int:
	return ITEMS[active_net].kg * 1000


# At the same handle cadence, more line wraps around a wider spool.
const HANDLE_RPS := 3.4
# The baked reel animation has five bail rotations per crank.
const BAIL_TURNS := 5.

static func pickup_m(reel_id: String) -> float:
	return ITEMS[reel_id].pickup_cm * .01


static func spool_circumference(reel_id: String) -> float:
	return pickup_m(reel_id) / ITEMS[reel_id].get("ratio",BAIL_TURNS)


static func retrieve_speed(reel_id: String) -> float:
	return pickup_m(reel_id) * HANDLE_RPS

const LARGE_NET_G := 10000

func landing_net(grams: int) -> String:
	if "landing_large" in owned: return "landing_large"
	if grams < LARGE_NET_G and "landing_small" in owned: return "landing_small"
	return ""
