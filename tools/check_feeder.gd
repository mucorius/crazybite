# godot --headless --script tools/check_feeder.gd
# Pure inventory, chart, catch and drag checks. No player saves are written.
extends SceneTree

const Gear := preload("res://scripts/tackle.gd")
const Catalog := preload("res://scripts/fish_catalog.gd")
const Water := preload("res://scripts/feeder_water.gd")
const Bed := preload("res://scripts/fishing_depth.gd")
const Fight := preload("res://scripts/line_fight.gd")
const LEADERS := ["leader12","leader10","leader8","leader6","leader4","leader2","leader_half"]
const TERMINALS := ["cage30","cage50","cage75","lead60"]


func _initialize() -> void:
	call_deferred("_run")


func _kit() -> Gear:
	var g := Gear.new()
	for id in Gear.ITEMS: g.add_item(id)
	for id in ["bolo","reel1000","mono14","stick","hook16"]: assert(g.equip(id))
	g.distance_m = 15
	g.depth_dm = 19
	assert(g.save_rig() and not g.equip("feeder") and not g.equip("reel5000"))
	g.switch_method(true)
	assert(not g.ready_to_fish() and not g.equip("leader8"))
	for id in ["feeder","reel5000","pe12","leader10","cage50"]: assert(g.equip(id))
	assert(g.ready_to_fish() and g.save_rig())
	for id in ["bolo","whip","mono14","reel1000","reel4000","hook16","stick","braid08"]:
		assert(not g.equip(id))
	g.distance_m = 54
	assert(g.cast_weight()==70 and g.dose()==20)
	return g


func _supplies() -> void:
	var g := _kit()
	assert(g.select_bait("maggot") and not g.begin_cast())
	assert(not g.pack_cage() and g.mix_bag("feed_bream") and g.mix_grams==1000)
	assert(not g.mix_bag("feed_carp"))
	assert(g.pack_cage() and not g.pack_cage())
	g.owned.erase("fork")
	var before := g.quantity("maggot")
	assert(g.needs_bankstick() and not g.ready_to_fish() and not g.begin_cast())
	assert(g.packed and g.mix_grams==1000 and g.bait_mounted and g.quantity("maggot")==before)
	g.add_item("fork")
	g.switch_method(false)
	assert(g.depth_dm==19 and g.distance_m==15 and g.ready_to_fish() and not g.packed)
	assert(not g.select_bait(Gear.LIVE))
	g.switch_method(true)
	assert(g.distance_m==54 and g.ready_to_fish() and not g.begin_cast())
	for i in 50:
		assert(g.mix_grams==1000-i*20)
		assert(g.pack_cage() and g.begin_cast() and not g.begin_cast())
	assert(g.mix_grams==0 and g.mixture=="" and not g.pack_cage())
	assert(g.mix_bag("feed_carp") and g.equip("cage75"))
	assert(g.cast_weight()==100 and g.pack_cage())
	assert(g.equip("lead60") and not g.packed)
	assert(g.begin_cast() and g.mix_grams==1000 and not g.pack_cage())
	assert(g.equip("cage30") and g.dose()==15 and g.pack_cage() and g.begin_cast())
	assert(g.mix_grams==985 and g.take_ball()=="")
	assert(g.equip("leader_half") and g.select_bait(Gear.LIVE))
	assert(g.quantity(Gear.LIVE)==5 and g.hook_height()>49.)
	assert(g.save_rig())
	for i in 4:
		assert(g.ready_to_fish())
		g.lose_hook()
	assert(not g.ready_to_fish() and g.rigs[2].leader=="leader_half")
	g.add_item("leader_half")
	g.use_rig(2)
	assert(g.ready_to_fish() and g.quantity("leader_half")==4)
	g.use_rig(0)
	assert(not g.is_feeder() and g.ready_to_fish())
	assert(g.take_ball()=="feed_carp" and g.mix_grams<985)
	g.use_rig(1)
	assert(g.is_feeder() and g.ready_to_fish())
	var old := ConfigFile.new()
	old.set_value("tackle","owned",["whip","mono14","hook16","stick","bucket"])
	old.set_value("tackle","equipped",{"rod":"whip","line":"mono14","hook":"hook16","float":"stick"})
	old.set_value("tackle","mixture","feed_all")
	for i in 7:
		old.set_value("tackle","balls",i)
		g.restore(old)
		assert(not g.is_feeder() and g.ready_to_fish() and i==g.balls)
		for j in i: assert(g.take_ball()=="feed_all")
		assert(g.mix_grams==0)
	print("OK  Inventory, rig switching, leader loss, 0.40 saves, gram accounting")


func _physical() -> void:
	var g := _kit()
	var seconds := Water.sink_seconds("dnipro",g,8)
	assert(Water.sink_seconds("dnipro",g,90)>seconds)
	assert(g.equip("cage30") and Water.resting_point("tisza",g,54)<54)
	assert(Water.resting_point("svitiaz",g,54)==54)
	assert(g.equip("cage75") and Water.resting_point("tisza",g,54)==54)
	assert(Water.tip_scale("svitiaz",32,0)>Water.tip_scale("svitiaz",32,2))
	assert(Water.tip_scale("tisza",56,2)>Water.tip_scale("tisza",56,0))
	for id in ["reel5000","reel6000"]:
		assert(g.equip(id))
		var cm := 80. if id=="reel5000" else 86.
		for fps in [24,60,120]:
			var fight := Fight.new("bream",360,54.,g)
			fight.pull = .91
			var turns := 0.
			for i in fps*2:
				fight.advance(1./fps)
				turns += fight.handle_turns
			assert(turns>1. and not fight.paying_out)
			assert(is_equal_approx(54.-fight.distance,turns*cm*.01))
	assert(g.equip("leader12"))
	var small := Fight.new("bream",3500,20.,g)
	small.pull = 1.
	small.drag = 10
	for i in 120: small.advance(1./60.)
	assert(small.state==Fight.State.BROKEN)
	assert(g.equip("leader_half") and g.equip("pe20"))
	var cat := Fight.new("catfish",12800,90.,g)
	cat.drag = 6
	cat.pull = .9
	for i in 5700:
		if cat.in_reach(): break
		cat.advance(1./60.)
	assert(cat.in_reach() and cat.scoop(g) and cat.net_id=="landing_large")
	print("OK  Flow, tip, depth, pickup, drag, weak link and net")


func _odds(bites) -> void:
	var g := _kit()
	var spots = bites.new()
	var count := 0
	var reachable := {}
	var eligible := {}
	for water in Catalog.WATERS:
		for id in Catalog.WATERS[water]:
			if id in Water.SPECIES: eligible[id] = true
		for leader in LEADERS:
			assert(g.equip(leader) and g.hook_height()>0.)
			for terminal in TERMINALS:
				assert(g.equip(terminal))
				for bait in g.available_baits():
					g.bait_id = bait
					for m in range(2,mini(g.reach_m(),Bed.max_cast(water))+1):
						for night in [false,true]:
							var dry: Dictionary = bites.chances(water,g,m,night)
							if bait==Gear.LIVE:
								if not g.live_rig() or water!="dnipro": assert(dry.is_empty())
								for id in dry: assert(id=="catfish")
							for id in dry:
								assert(id in Catalog.WATERS[water] and dry[id]>0.)
								reachable[id] = true
							for mix in Gear.MIXES:
								spots.spots.clear()
								spots.feed(mix,m,25)
								var fed: Dictionary = bites.chances(water,g,m,night,spots.spots)
								assert(fed.size()==dry.size())
								var total := 0.
								for id in fed:
									total += fed[id]
									if id not in bites.WHITE_FISH: assert(fed[id]==dry[id])
									else: assert(fed[id]>=dry[id])
								assert(total<=85.00001)
								count += 1
	for id in eligible: assert(reachable.has(id))
	g.bait_id = "livebait"
	assert(g.equip("leader_half") and g.equip("lead60"))
	var day: Dictionary = bites.chances("dnipro",g,54,false)
	var dark: Dictionary = bites.chances("dnipro",g,54,true)
	assert(day.catfish>0. and dark.catfish>day.catfish and bites.chances("dnipro",g,10,true).is_empty())
	var fed = bites.new()
	fed.feed("feed_bream",21,20)
	var first: float = fed.feed_strength(21)
	fed.feed("feed_bream",21,20)
	assert(fed.feed_strength(21)>first and fed.feed_strength(26)>0. and fed.feed_strength(27)==0.)
	fed.age_spots(90.)
	assert(fed.spots.is_empty())
	print("OK  ",count," feeder comparisons, ",eligible.size()," reachable species. Perch is invariant.")


func _heavy() -> void:
	var g := _kit()
	assert(g.equip("leader_half") and g.equip("lead60") and g.live_rig())
	for id in ["pe40","leader_wels","leader_wels5","lead150","reel10000"]: assert(not g.fits(id))
	g.stock.erase(Gear.LIVE)
	assert(not g.save_bleak(0) and not g.save_bleak(101))
	assert(g.save_bleak(100) and not g.select_bait(Gear.LIVE))
	assert(g.save_bleak(41) and not g.select_bait(Gear.LIVE))
	assert(g.save_bleak(40) and g.select_bait(Gear.LIVE))
	assert(g.cast_weight()==100 and not g.overloaded(Gear.LIVE))
	assert(g.begin_cast())
	g.discard_mounted_bait()
	assert(g.quantity(Gear.LIVE)==2 and g.minnow_grams()==41 and not g.begin_cast())
	assert(g.equip("cage75") and g.mix_bag("feed_all") and g.pack_cage())
	assert(not g.begin_cast() and g.mix_grams==1000 and g.packed)
	assert(g.equip("wels") and not g.packed and g.equipped.size()==1)
	for id in ["pe20","leader_half","lead60","cage75","reel6000"]: assert(not g.fits(id))
	var plan := g.assembly_plan()
	assert(plan.size()==5 and plan.reel=="reel10000" and plan.terminal=="lead150")
	for slot in Gear.BOTTOM_SLOTS: assert(g.equip(plan[slot]))
	assert(g.is_heavy() and g.ready_to_fish() and g.save_rig())
	assert(g.select_bait(Gear.LIVE) and g.minnow_grams()==100 and g.cast_weight()==250)
	g.owned.erase("fork")
	assert(g.needs_bankstick() and not g.begin_cast() and g.quantity(Gear.LIVE)==2)
	g.add_item("fork")
	assert(g.reach_m()==88 and g.begin_cast() and g.mix_grams==1000)
	assert(is_equal_approx(Gear.pickup_m("reel10000"),1.17))
	g.discard_mounted_bait()
	assert(g.minnow_grams()==41 and g.quantity(Gear.LIVE)==1)
	assert(not g.select_bait("maggot") and not g.select_bait("corn"))
	assert(g.select_bait("worm"))
	var wels := Fight.new("catfish",28000,88.,g)
	wels.drag=6
	wels.pull=.95
	for i in 5500:
		if wels.in_reach(): break
		wels.advance(1./60.)
	assert(wels.in_reach() and wels.scoop(g) and wels.net_id=="landing_large")
	g.use_rig(1)
	assert(not g.is_heavy() and g.ready_to_fish())
	g.use_rig(2)
	assert(g.is_heavy() and g.ready_to_fish())
	g.lose_hook()
	assert(g.quantity("leader_wels")==2)
	var parts := Gear.new()
	for id in ["wels","pe20","reel10000","leader_half","lead150","fork"]: parts.add_item(id)
	parts.switch_method(true)
	assert(parts.assembly_plan().is_empty())
	print("OK  Load limit including bait, Wels compatibility, 28 kg landing and rig switching")


func _wels_links() -> void:
	var g := _kit()
	assert(g.equip("leader_half") and Gear.ITEMS[g.equipped.leader].size=="2/0")
	var medium := g.hook_height()
	for part in ["wels","pe40","leader_wels","lead150","reel10000"]: assert(g.equip(part))
	assert(Gear.ITEMS[g.equipped.leader].size=="4/0" and g.hook_height()>medium)
	var large := g.hook_height()
	for bait in [25,80]:
		if bait==80: assert(g.save_bleak(80))
		assert(g.equip("leader_wels") and g.select_bait(Gear.LIVE))
		var standard: float = Water.base_chances("dnipro",g,54,true).catfish
		assert(g.equip("leader_wels5") and g.select_bait(Gear.LIVE))
		assert(g.live_rig() and g.hook_height()>large and g.cast_weight()==150+bait)
		var wide: float = Water.base_chances("dnipro",g,54,true).catfish
		assert(wide>0. and (wide>standard)==(bait==80))
	assert(g.save_rig() and g.begin_cast())
	g.lose_hook()
	assert(g.quantity("leader_wels")==3 and g.quantity("leader_wels5")==2)
	assert(g.equip("leader_wels"))
	g.use_rig(2)
	assert(g.equipped.leader=="leader_wels5" and g.ready_to_fish())
	print("WELS LINKS PASS 2/0, 4/0, 5/0, live bait, spares and stored rigs")


func _run() -> void:
	_supplies()
	_physical()
	_heavy()
	_wels_links()
	_odds(load("res://scripts/float_bites.gd"))
	print("FEEDER PASS")
	quit()
