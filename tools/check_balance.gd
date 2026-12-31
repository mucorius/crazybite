# godot --headless --script tools/check_balance.gd
# Pure gear, bite and price checks. No player saves are edited.
extends SceneTree
const Gear := preload("res://scripts/tackle.gd")
const Catalog := preload("res://scripts/fish_catalog.gd")
const Bed := preload("res://scripts/fishing_depth.gd")
const Economy := preload("res://scripts/economy.gd")


func _initialize() -> void:
	call_deferred("_run")


func _check_reels(gear: Gear) -> void:
	var fight_model = load("res://scripts/line_fight.gd")
	var cm := {"reel1000":62.5, "reel2000":69.5, "reel3000":75.5, "reel4000":82.}
	for id in cm:
		assert(gear.equip(id))
		assert(is_equal_approx(Gear.pickup_m(id)*100.,cm[id]))
		for fps in [24,60,120]:
			var fight = fight_model.new("bleak",40,18.,gear)
			fight.pull = .85
			var turns := 0.
			for i in fps*2:
				fight.advance(1./fps)
				turns += fight.handle_turns
			assert(turns > 1. and not fight.paying_out)
			assert(is_equal_approx(18.-fight.distance,turns*cm[id]*.01))
		var run = fight_model.new("carp",4000,10.,gear)
		run.pull = 1.
		run.drag = 1
		run.advance(1./60.)
		assert(run.paying_out and run.distance > 10.)
		assert(is_equal_approx(run.distance,10.+run.payout_speed/60.-run.handle_turns*Gear.pickup_m(id)))
	assert(gear.equip("whip") and not gear.equip("reel4000"))
	assert(gear.equip("bolo") and gear.equip("reel1000"))


func _check_stock() -> void:
	var g := Gear.new()
	var cfg := ConfigFile.new()
	cfg.set_value("tackle","owned",["whip","mono14","stick","hook16","hook14","worm","worm","bread"])
	cfg.set_value("tackle","equipped",{"rod":"whip","line":"mono14","float":"stick","hook":"hook16"})
	cfg.set_value("tackle","bait","worm")
	g.restore(cfg)
	assert(g.ready_to_fish() and g.quantity("hook12") == 13)
	assert(g.bait_mounted and g.quantity("worm") == 10 and g.quantity("bread") == 1)
	assert(not g.select_bait("maggot") and g.select_bait("worm") and g.quantity("worm") == 10)
	for id in ["bread","worm","bread","worm","bread"]: assert(g.select_bait(id))
	assert(g.quantity("worm") == 7 and g.quantity("bread") == 1)
	assert(g.begin_cast() and g.quantity("bread") == 1)
	assert(g.select_bait("worm") and g.quantity("bread") == 1)
	for i in 7:
		assert(g.begin_cast())
		g.discard_mounted_bait()
	assert(not g.begin_cast() and g.quantity("worm") == 0)
	cfg.set_value("tackle", "stock", g.stock.duplicate())
	g.restore(cfg)
	assert(g.quantity("worm") == 0 and g.bait_id.is_empty() and not g.bait_mounted)
	assert(g.save_rig())
	for i in 14:
		assert(g.ready_to_fish() and g.quantity("hook16") == 14-i)
		g.lose_hook()
	assert(not g.ready_to_fish() and not g.has_item("hook16"))
	assert(g.select_bait("bread") and not g.begin_cast() and g.quantity("bread") == 1)
	g.add_item("hook16")
	g.use_rig(0)
	assert(g.ready_to_fish() and g.quantity("hook16") == 14)
	for id in Gear.BAITS:
		var n := g.quantity(id)
		g.add_item(id)
		g.add_item(id)
		assert(g.quantity(id) == (1 if id == Gear.BREAD else n + 20))
	for id in Gear.hook_ids():
		var n := g.quantity(id)
		g.add_item(id)
		assert(g.quantity(id) == (n if id == "hook16" else n + Gear.ITEMS[id].pack))


func _check_packs() -> void:
	var g := Gear.new()
	for id in ["whip","mono14","stick","hook16"]:
		g.add_item(id)
		assert(g.equip(id))
	for i in 5: g.add_item("hook10")
	assert(g.quantity("hook10") == 60)
	for id in Gear.BAITS:
		for i in 4: g.add_item(id)
		if id == Gear.BREAD:
			assert(g.select_bait(id) and id not in g.stock)
			for i in 200:
				assert(g.begin_cast() and not g.bait_mounted and g.quantity(id) == 1)
			continue
		assert(g.quantity(id) == 40 and g.select_bait(id))
		var durable: bool = id in ["worm","maggot","corn"]
		for i in 5: assert(g.begin_cast())
		assert(g.bait_mounted == durable and g.quantity(id) == (40 if durable else 35))
		g.discard_mounted_bait()
		g.discard_mounted_bait()
		assert(g.quantity(id) == (39 if durable else 35))
	g.stock["worm"] = 1
	assert(g.select_bait("worm") and g.begin_cast() and g.begin_cast())
	assert(g.quantity("worm") == 1 and g.select_bait("bread") and g.quantity("worm") == 0)


func _check_slack(gear: Gear) -> void:
	var model = load("res://scripts/line_fight.gd")
	for fps in [24,60,120]:
		var dt := 1./float(fps)
		var loose = model.new("carp",2500,15.,gear)
		loose.drag = 1
		loose.pull = .7
		for i in 3*fps: loose.advance(dt)
		assert(loose.state == model.State.ACTIVE and loose.loose_drag and loose.slack >= model.SLACK_WARNING)
		for i in 3*fps: loose.advance(dt)
		assert(loose.state == model.State.ESCAPED and loose.lost_to_slack)
		var running = model.new("carp",2500,15.,gear)
		for i in 3*fps: running.advance(dt)
		assert(running.state == model.State.ACTIVE and running.slack < model.SLACK_WARNING)
		for rod in ["whip","bolo"]:
			assert(gear.equip(rod))
			if rod=="bolo": assert(gear.equip("reel1000"))
			var f = model.new("bleak",40,6.,gear)
			for i in 2*fps: f.advance(dt)
			assert(f.state == model.State.ACTIVE and f.slack >= model.SLACK_WARNING)
			f.choosing_net = true
			var before: float = f.slack
			for i in 5*fps: f.advance(dt)
			assert(f.slack == before)
			f.choosing_net = false
			f.pull = .3
			f.advance(dt)
			assert(f.slack > .3 and f.slack < before)
			for i in 2*fps: f.advance(dt)
			assert(f.slack == 0. and f.state == model.State.ACTIVE)
			f.pull = 0.
			for i in 5*fps: f.advance(dt)
			assert(f.lost_to_slack and f.state == model.State.ESCAPED)



func _check_journal_and_feed(bites) -> void:
	var g := Gear.new()
	for id in ["whip","mono14","stick","hook16"]:
		g.add_item(id)
		assert(g.equip(id))
	g.add_item("maggot")
	assert(g.select_bait("maggot"))
	g.depth_dm = 4
	for water in Catalog.WATERS:
		assert(not bites.chances(water,g,7,false).is_empty())
		assert(Gear.ITEMS["chart_"+water].water == water)
		for id in Catalog.WATERS[water]:
			assert(ResourceLoader.exists("res://assets/landing/%s.res" % id))
	assert(Bed.bottom("dnipro",17)==49 and Bed.bottom("tisza",22)==22 and Bed.bottom("svitiaz",7)==9)
	g.add_item("net20")
	g.add_item("net10")
	assert(g.capacity_g()==5000)
	g.add_item("feed_carp")
	assert(not g.mix_bag("feed_carp"))
	g.add_item("bucket")
	assert(g.mix_bag("feed_carp") and g.quantity("feed_carp")==0)
	g.add_item("feed_all")
	assert(not g.mix_bag("feed_all") and g.quantity("feed_all")==1)
	for i in Gear.BALLS_PER_BAG: assert(g.take_ball()=="feed_carp")
	assert(g.take_ball()=="" and g.mixture=="")
	var cfg := ConfigFile.new()
	cfg.set_value("tackle","owned",g.owned.duplicate())
	g.restore(cfg)
	assert(g.capacity_g()==20000)
	cfg.set_value("tackle","active_net","net10")
	g.restore(cfg)
	assert(g.capacity_g()==10000)
	var session = bites.new()
	session.feed("feed_bream",9)
	assert(session.feed_strength(9)==1. and session.feed_strength(12)<1.)
	for offset in range(1,6):
		assert(session.feed_strength(9-offset)>0. and session.feed_strength(9+offset)>0.)
	assert(session.feed_strength(3)==0. and session.feed_strength(15)==0.)
	session.age_spots(45.)
	session.feed("feed_carp",19)
	session.feed("feed_carp",19)
	assert(session.spots.size()==2 and session.feed_strength(9)==1.)
	session.age_spots(45.)
	assert(session.spots.size()==1 and session.feed_strength(19)==1.)
	session.age_spots(45.)
	assert(session.spots.is_empty())
	assert(session.feed_strength(9)==0.)
	for item in Gear.ITEMS: g.add_item(item)
	for id in ["bolo","reel1000","mono14","stick","hook12"]: assert(g.equip(id))
	assert(g.select_bait("worm"))
	g.depth_dm = Bed.bottom("dnipro",22)
	var base: Dictionary = bites.chances("dnipro",g,22,false)
	var bream_spot = bites.new()
	bream_spot.feed("feed_bream",22)
	var bream: Dictionary = bites.chances("dnipro",g,22,false,bream_spot.spots)
	var carp_spot = bites.new()
	carp_spot.feed("feed_carp",22)
	var carp: Dictionary = bites.chances("dnipro",g,22,false,carp_spot.spots)
	var all_spot = bites.new()
	all_spot.feed("feed_all",22)
	var all: Dictionary = bites.chances("dnipro",g,22,false,all_spot.spots)
	assert(bream.bream>all.bream and bream.roach>base.roach and carp.carp>all.carp)
	assert(all.roach>base.roach and is_equal_approx(all.perch,base.perch))
	session.feed("feed_bream",17)
	var edge: Dictionary = bites.chances("dnipro",g,22,false,session.spots)
	assert(edge.bream>base.bream and edge.bream<bream.bream)
	assert(is_equal_approx(edge.perch,base.perch))
	session.feed("feed_bream",22)
	assert(bites.chances("dnipro",g,22,false,session.spots)==bream)
	for extra in [1,2,3]:
		g.depth_dm += 1
		var slack: Dictionary = bites.chances("dnipro",g,22,false,session.spots)
		if extra==3: assert(slack.is_empty())
		else: assert(slack.bream>0. and slack.bream<bream.bream)
	g.depth_dm = 4
	assert("carp" not in bites.chances("dnipro",g,22,false,carp_spot.spots))
	print("Checked charts, starter gear, single keepnet and groundbait")


func _run() -> void:
	_check_stock()
	_check_packs()
	var bites = load("res://scripts/float_bites.gd")
	_check_journal_and_feed(bites)
	var gear := Gear.new()
	for item in Gear.ITEMS: gear.add_item(item)
	for id in ["bolo","reel1000","mono14","stick","hook16"]: assert(gear.equip(id))
	_check_reels(gear)
	_check_slack(gear)
	assert(Gear.cast_limit("whip",20)==7 and Gear.cast_limit("whip",21)==6)
	assert(Gear.depth_limit("whip")==25 and Gear.cast_limit("bolo",40)==24)
	gear.depth_dm = 39
	gear.distance_m = 24
	gear.equip("whip")
	assert(gear.distance_m==6 and gear.depth_dm==25)
	assert(is_equal_approx(Bed.across("tisza",24),sqrt(288.)))
	for level in 100:
		var threshold := Economy.threshold(level+2)
		assert(Economy.level(threshold-1)==level+1 and Economy.level(threshold)==level+2)
	for id in Catalog.SPECIES:
		assert(Economy.FISH.has(id))
		if id not in bites.SPECIES: continue
		var grams: int = Economy.FISH[id][1]
		assert(grams <= bites.SPECIES[id].grams[1] and grams > bites.SPECIES[id].grams[0])
		assert(Economy.trophy(id,grams) and not Economy.trophy(id,grams-1))
		assert(Economy.catch_xp(id,grams,true,false) > Economy.catch_xp(id,grams,false,false))
		assert(Economy.sale_price({"species":id,"grams":grams}) > Economy.sale_price({"species":id,"grams":grams-1}))
	var cases := 0
	for water in Catalog.WATERS:
		var seen := {}
		for rod in ["whip","bolo"]:
			gear.equip(rod)
			if rod=="bolo": gear.equip("reel1000")
			for hook in Gear.hook_ids():
				assert(gear.equip(hook))
				for bait in Gear.BAITS:
					gear.bait_id = bait
					for m in range(2,26):
						for depth in range(3,41):
							gear.depth_dm = depth
							for night in [false,true]:
								var odds: Dictionary = bites.chances(water,gear,m,night)
								cases += 1
								var total := 0.
								for id in odds:
									assert(id in Catalog.WATERS[water] and id not in ["catfish","pike","zander"])
									assert(m<=gear.reach_m() and depth<=Gear.depth_limit(rod))
									assert(depth<Bed.bottom(water,m)+3 and odds[id]>0.)
									var gap := Bed.bottom(water,m) - depth
									if id in ["nase","grayling","bleak"]: assert(gap > 0)
									if id in ["bream","carp","eel","tench","crucian","barbel"]: assert(gap <= 6)
									if id=="carp" and m<=9: assert(odds[id]<.4)
									if id=="bullhead": assert(water=="svitiaz" and Bed.bottom(water,m)-depth<=4)
									total += odds[id]
									seen[id] = true
								assert(total<=85.001)
		for id in Catalog.WATERS[water]:
			assert(seen.has(id)==bites.SPECIES.has(id))
		print(water,"  ",seen.keys())
	print("Checked ",cases," combinations")
	quit()
