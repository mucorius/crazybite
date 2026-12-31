# XDG_DATA_HOME="$(mktemp -d)" godot --headless --resolution 540x960 --script tools/check_fish_tips.gd
# Assemble each rig shown by the journal, then check it against the real bite tables.
extends "res://tools/check_feeder_play.gd"

const Gear := preload("res://scripts/tackle.gd")
const Bed := preload("res://scripts/fishing_depth.gd")
var _verified := 0
var _pages := 0


func _run():
	loc = root.get_node("Loc")
	var Book = load("res://scripts/journal_menu.gd")
	loc.language = "uk"
	assert(loc.gold_text(21)=="21 монета" and loc.gold_text(32)=="32 монети" and loc.gold_text(112)=="112 монет")
	for language in loc.SUPPORTED_LANGS:
		loc.language = language
		for place in ["","dnipro","tisza","svitiaz"]:
			loc.journal.discoveries.clear()
			loc.journal.best_grams.clear()
			loc.secrets.clear()
			var book = Book.new()
			book.water = place
			root.add_child(book)
			await frames(5)
			for unlocked in [false,true]:
				if unlocked:
					for water in book.Catalog.WATERS:
						for id in book.Catalog.WATERS[water]:
							if not book._catchable(id): continue
							loc.journal.record(water,id)
							loc.journal.update_best(id, loc.Economy.FISH[id][1])
						loc.secrets.append(water)
					book._render()
					await frames(5)
				var first = book._page.find_child(book._ids[0] if unlocked else "unknown_0",true,false)
				assert(first and not first.disabled)
				first.pressed.emit()
				for index in book._ids.size():
					await frames(4)
					assert(index==book._index)
					var id = book._ids[index]
					assert(book._page.size.x<=book.size.x and book._page.size.y<=book.size.y)
					var scroll = book._scroll.get_v_scroll_bar()
					assert(scroll.max_value<=scroll.page+1.)
					var recorded = unlocked and id in loc.Economy.FISH and book._catchable(id)
					assert((book._page.find_child("personal_best",true,false) != null) == recorded)
					assert((book._page.find_child("trophy_star",true,false) != null) == recorded)
					if not unlocked:
						assert(loc.journal.discoveries.is_empty())
						for lbl in book._page.find_children("*","Label",true,false):
							assert(lbl.text!=book.Catalog.SPECIES[id].latin)
					for feeder in [true,false]:
						var row = book._page.find_child("feeder_hint" if feeder else "float_hint",true,false)
						var table = book.Bites.Bottom.SPECIES if feeder else book.Bites.SPECIES
						assert((row!=null)==(id in table))
						if row and place!="" and not unlocked: _check_rig(book,row,id,feeder)
					_pages += 1
					book._page.find_child("next",true,false).pressed.emit()
				assert(book._index==0)
				book.go_back()
				await frames(4)
			book.queue_free()
			await frames(3)
	print("JOURNAL PASS ",_pages," cards, ",_verified," playable recommendations")
	quit()


func _check_rig(book,row,id,feeder):
	var gear := Gear.new()
	for part in Gear.ITEMS: gear.add_item(part)
	gear.switch_method(feeder)
	var hook = row.get_child(1).text.substr(1)
	var link = ("leader" if feeder else "hook")+("_half" if hook=="2/0" else hook)
	var kit = ["feeder","reel5000","pe12",link,"lead60"] if feeder else ["bolo","reel1000","mono14","stick",link]
	for part in kit: assert(gear.equip(part))
	assert(gear.ready_to_fish())
	var name_label = row.get_child(3).text
	for bait in gear.available_baits():
		var pair = Gear.ITEMS[bait].label
		if book._t(pair[0],pair[1])==name_label:
			assert(gear.select_bait(bait))
			break
	assert(gear.bait_id!="")
	var distances = range(Bed.MIN_RANGE,mini(gear.reach_m(),Bed.max_cast(book.water))+1)
	if id=="carp": distances = [26 if feeder else 24]
	if id=="catfish": distances = [54]
	if id=="tench": distances = [12]
	for distance in distances:
		assert(distance<=gear.reach_m())
		var spot = book.Bites.Bottom.resting_point(book.water,gear,distance) if feeder else distance
		var depth = Bed.bottom(book.water,spot)
		if depth<Bed.MIN_WATER: continue
		var drops = [4] if feeder or id=="bleak" else range(Gear.MIN_DEPTH,mini(depth,Gear.MAX_DEPTH)+1)
		for dm in drops:
			gear.depth_dm=dm
			if book.Bites.chances(book.water,gear,spot,id in ["catfish","eel","bullhead"]).get(id,0.)>0.:
				_verified += 1
				return
	assert(false, "Uncatchable journal tip for "+id+" in "+book.water)
