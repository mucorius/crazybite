# XDG_DATA_HOME="$(mktemp -d)" godot --headless --resolution 540x960 --fixed-fps 30 --script tools/check_starter.gd
extends "res://tools/check_feeder_play.gd"

var TackleMenu


func _run():
	TackleMenu = load("res://scripts/tackle_menu.gd")
	loc = root.get_node("Loc")
	loc.set_process(false)
	loc.minutes = loc.DAY_START
	g = loc.tackle
	assert(g.ready_to_fish() and g.starter_ready() and g.bait_id == "bread")
	assert(g.quantity("bread") == 10 and g.quantity("maggot") == 0 and loc.can_fish_at("dnipro"))
	assert(not loc.can_fish_at("svitiaz") and not loc.can_fish_at("tisza"))
	assert(g.owned.count("stick") == 1 and g.quantity("hook16") == 14)
	assert(g.save_rig())
	loc.gold = 0
	for i in 14: g.lose_hook()
	g.stock.clear()
	loc.save_settings()
	loc.load_settings()
	assert(not g.ready_to_fish() and g.owned.count("stick") == 1 and g.quantity("bread") == 10)
	for lang in ["uk", "de", "en"]:
		loc.set_language(lang)
		var shop = TackleMenu.new()
		root.add_child(shop)
		await frames(5)
		assert(not shop.find_child("starter_kit", true, false))
		var purchased = loc.localized("Придбано", "Purchased")
		assert(shop.find_child("status_whip", true, false).text == purchased)
		await press(shop, "float")
		assert(shop.find_child("status_stick", true, false).text == purchased)
		assert(not loc.buy_tackle("whip") and not loc.buy_tackle("stick"))
		await press(shop, "method_3")
		var hooks = shop.find_child("hook16", true, false)
		assert(hooks.text == "0" and hooks.icon == shop.COIN)
		assert(shop.find_child("hook12", true, false).disabled)
		await press(shop, "hook16")
		assert(shop.find_child("hook16", true, false).disabled)
		assert(g.quantity("hook16") == 14 and not g.equipped.has("hook"))
		await press(shop, "bait")
		var bread = shop.find_child("bread", true, false)
		assert(bread.text == "0" and bread.icon == shop.COIN)
		for id in ["livebait", "worm", "maggot", "dough", "corn"]:
			assert(bread.global_position.y < shop.find_child(id, true, false).global_position.y)
		assert(not loc.buy_tackle("hook16"))
		var before = g.quantity("bread")
		await press(shop, "bread")
		assert(g.quantity("bread") == before + 10)
		await press(shop, "bread")
		shop.queue_free()
		await frames(2)
		loc.load_settings()
		assert(g.quantity("hook16") == 14 and g.quantity("bread") == before + 20 and loc.gold == 0)
		for mode in [TackleMenu.Mode.INVENTORY, TackleMenu.Mode.SHORE]:
			var menu = TackleMenu.new()
			menu.mode = mode
			root.add_child(menu)
			await frames(4)
			assert(not menu.find_child("starter_kit", true, false))
			await press(menu, "choose_hook")
			await press(menu, "hook16")
			assert(g.ready_to_fish() and g.begin_cast())
			assert(g.owned.count("stick") == 1 and g.rigs.size() == 1)
			await press(menu, "remove_hook")
			menu.queue_free()
			await frames(2)
		assert(g.equip("hook16"))
		assert(g.quantity("bread") == before + 18)
		for i in g.quantity("bread"): assert(g.begin_cast())
		assert(not g.begin_cast())
		for i in 2:
			loc.save_settings()
			loc.load_settings()
			assert(g.quantity("bread") == 0)
		assert(loc.buy_tackle("bread") and g.quantity("bread") == 10 and loc.gold == 0)
		assert(g.select_bait("bread"))
		for i in 14: g.lose_hook()
	print("SHOP PASS  no kit card, owned rod and float, free hooks and bread, three languages")
	g.equip_starter()
	check_bread(false)
	g.switch_method(true)
	for part in ["fork", "feeder", "reel5000", "pe12", "leader12", "lead60"]:
		g.add_item(part)
		if part != "fork": assert(g.equip(part))
	assert(g.ready_to_fish())
	g.distance_m = 24
	check_bread(true)
	var old = g.equipped.duplicate()
	g.add_item("worm")
	assert(g.select_bait("worm"))
	g.equip_starter()
	assert(g.starter_ready() and g.quantity("worm") == 10)
	g.switch_method(true)
	assert(g.equipped == old and g.distance_m == 24)
	g.switch_method(false)
	print("BREAD PASS  two waters, float and feeder, no other species, paid bait and parked rig preserved")
	await check_records()
	await check_release()
	check_old_profile()
	loc.request_exit()


func check_bread(bottom: bool):
	var bites = load("res://scripts/float_bites.gd").new()
	bites.rng.seed = 198
	if not g.quantity("bread"): g.add_item("bread")
	assert(g.select_bait("bread"))
	assert(bites.chances("tisza", g, 7, false).is_empty())
	for water in ["svitiaz", "dnipro"]:
		var caught := {}
		for i in 1200:
			if not g.quantity("bread"): g.add_item("bread")
			var left = g.quantity("bread")
			assert(g.begin_cast() and g.quantity("bread") == left - 1)
			bites.reset()
			bites.remaining = 0.
			bites.update(.05, water, 7)
			if bites.species.is_empty(): continue
			assert(bites.species == "roach" or (not bottom and bites.species == "bleak"))
			var grams = bites.weight()
			assert(grams > 0 and grams <= (45 if bites.species == "bleak" else 220))
			caught[bites.species] = true
		assert(caught.size() == (1 if bottom else 2))


func check_records():
	var book = load("res://scripts/journal_menu.gd").new()
	root.add_child(book)
	loc.language = "en"
	book._toggle_preview()
	book._open(book._ids.find("crucian"))
	assert(not book._page.find_child("personal_best", true, false))
	book._toggle_preview()
	assert(loc.record_catch("svitiaz", "crucian", 999, false).first)
	book._render()
	assert("999 g" in book._page.find_child("personal_best", true, false).text)
	assert(not book._page.find_child("trophy_star", true, false))
	assert(not loc.record_catch("svitiaz", "crucian", 1000, false).first)
	assert(loc.keep_fish("crucian", 1000))
	var xp = loc.xp
	assert(loc.sell(-1, loc.sale_total()) and loc.xp == xp)
	assert(loc.record_catch("dnipro", "crucian", 1015, false).first)
	loc.record_catch("svitiaz", "crucian", 200, false)
	loc.load_settings()
	book._render()
	assert("1.015 kg" in book._page.find_child("personal_best", true, false).text)
	assert(book._page.find_child("trophy_star", true, false))
	assert(not g.has_item("scale") and book._weight(1015) != book._exact_weight(1015))
	book.go_back()
	var entry = book._page.find_child("crucian",true,false)
	assert(entry.find_child("trophy_star",true,false))
	book.queue_free()
	await frames(2)
	print("RECORD PASS  preview, trophy threshold, sale, two waters, reload, exact weight in journal only")


func check_release():
	var menu = TackleMenu.new()
	menu.mode = TackleMenu.Mode.INVENTORY
	root.add_child(menu)
	loc.xp = loc.Economy.threshold(2) - 1
	var initial_gold = loc.gold
	var catches = loc.catches
	assert(loc.keep_fish("bleak", 20) and loc.keep_fish("roach", 90))
	await press(menu, "my_catch")
	await press(menu, "release_0")
	assert(loc.level == 1 and loc.keepnet.size() == 2)
	var button = menu._dialog.find_child("confirm_release",true,false)
	assert("+1 XP" in button.text)
	button.pressed.emit()
	button.pressed.emit()
	await frames(3)
	loc.load_settings()
	assert(loc.level == 2 and loc.xp == loc.Economy.threshold(2))
	assert(loc.gold == initial_gold + loc.Economy.level_bonus(2))
	assert(loc.keepnet.size() == 1 and loc.keepnet[0].species == "roach")
	assert(loc.catches == catches)
	menu.queue_free()
	await frames(2)
	print("RELEASE PASS  double tap, saved XP, level and gold without an extra catch")


func check_old_profile():
	var old := ConfigFile.new()
	old.set_value("tackle", "owned", ["whip","mono14","stick","net5"])
	old.set_value("tackle", "stock", {"bread":30,"hook16":25,"livebait":3,"maggot":7})
	old.set_value("tackle", "bleak_weights", {57:1})
	old.set_value("tackle", "bait", "maggot")
	old.set_value("tackle", "equipped", {"rod":"whip","line":"mono14","float":"stick","hook":"hook16"})
	old.set_value("player", "xp", loc.Economy.threshold(7))
	old.set_value("journal", "discoveries", {"svitiaz":["crucian","bleak"],"dnipro":["carp"]})
	old.set_value("fishing", "keepnet", [{"species":"crucian","grams":1097}])
	old.set_value("achievements", "trophy_species", ["carp"])
	assert(old.save(loc.SETTINGS_PATH) == OK)
	loc.load_settings()
	assert(loc.journal.best_grams == {"crucian":1097, "bleak":57})
	assert(g.quantity("maggot") == 7 and g.bait_id == "maggot")
	assert(loc.can_fish_at("svitiaz") and not loc.can_fish_at("tisza"))
	assert("carp" in loc.achievements.species and "bleak" in loc.achievements.species)
	g.equip_starter()
	assert(g.quantity("hook16") == 25 and g.quantity("bread") == 30)
	assert(g.quantity("maggot") == 7)
	print("LEGACY PASS  kept and live fish, previous trophy, no fabricated weights, old hooks preserved")
