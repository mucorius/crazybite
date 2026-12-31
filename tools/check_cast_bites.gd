# Deterministic cast and missed-strike checks in an isolated profile.
extends "res://tools/check_feeder_play.gd"

var out := OS.get_environment("CAPTURE_PATH")


func snapshot(label: String):
	await frames(2)
	await RenderingServer.frame_post_draw
	if out: root.get_texture().get_image().save_png(out+"/"+label+".png")


func check_spread():
	rig._cast_rng.seed = 1982
	for lake in ["svitiaz","dnipro","tisza"]:
		rig.water = lake
		for distance in [2, g.reach_m()]:
			rig.distance_m = distance
			var origin = rig.Bed.project(lake,distance)
			var mean = Vector2.ZERO
			var quadrants = [0,0,0,0]
			for i in 500:
				rig._aim_cast()
				var error = rig.target / rig.extent - origin
				mean += error
				assert((error / Vector2(.048,.015)).length() <= 1.)
				quadrants[int(error.x > 0) + 2*int(error.y > 0)] += 1
			assert(quadrants.min()>80 and (mean/500.).length()<.003)
	rig.water = ui.water
	rig.distance_m = g.distance_m
	print("GROUPING PASS ",g.equipped.rod," all waters at both range limits")


func cast(id: String):
	assert(g.select_bait(id))
	ui.refresh_gear()
	ui._act()
	assert(rig.phase==rig.Phase.CASTING)
	var aim = rig.target
	ui._layout()
	assert(rig.target==aim)
	var extent = rig.extent
	rig.extent = extent*.7
	rig.update_target()
	assert(rig.target.is_equal_approx(aim*.7))
	ui._layout()
	rig._process(rig._landing)
	assert(rig.phase==rig.Phase.AFLOAT and not rig.bites.bait_taken)
	if g.is_feeder():
		assert(rig._spread == Vector2.ZERO)
		rig._age = rig.feeder.sink_time+.1
		rig._process(.01)
		assert(rig.feeder.settled)
	else:
		assert(rig._spread != Vector2.ZERO)
		rig._process(.8)
		assert(rig._bob.distance_to(aim)<9.)
	assert(not rig.bites.bait_taken and rig.target==aim)


func retrieve():
	ui._act()
	assert(rig.phase==rig.Phase.RETRIEVING and not rig.fight)
	for i in 90:
		if rig.phase==rig.Phase.HELD: break
		rig._process(.5)
	assert(rig.phase==rig.Phase.HELD and not ui._hint.visible)
	assert(rig._spread == Vector2.ZERO)


func bite(lose: bool):
	var bites = rig.bites
	bites.species = "bream"
	bites.bottom_bite = g.is_feeder()
	bites.window = 2.45
	bites.elapsed = bites.window - bites.RELEASE_TAIL - .01
	bites.remaining = 5.
	# Pick a known next roll without assuming a specific PRNG implementation.
	for n in 128:
		bites.rng.seed = n
		if (bites.rng.randf() < bites.MISSED_BAIT_CHANCE) == lose:
			bites.rng.seed = n
			break
	assert(bites.hooked())


func miss(id: String, last := false):
	if last: g.stock[id] = 1
	var expected = g.quantity(id) - (0 if id == g.BREAD else 1)
	cast(id)
	bite(true)
	rig._process(.04)
	assert(rig.bites.bait_taken and not rig.bites.hooked())
	assert(not g.bait_mounted and g.quantity(id)==expected)
	assert(ui._hint.visible and ui._hint.text in ["Наживку з’їдено!", "Bait eaten!"])
	assert(ui._bait.icon==null)
	assert((rig.feeder._bait if g.is_feeder() else rig._shown_bait)=="")
	for i in 24:
		rig._process(1.)
		ui._process(1.)
		assert(rig.bites.species.is_empty() and not rig.bites.hooked())
		assert(g.quantity(id)==expected and ui._hint.visible)
	await snapshot("miss-"+g.equipped.rod+"-"+id)
	retrieve()
	loc.load_settings()
	assert(g.quantity(id)==expected and not g.bait_mounted)
	if last:
		assert(g.bait_id=="")
		ui._act()
		assert(rig.phase==rig.Phase.HELD and is_instance_valid(ui._popup))
		ui.close_popup()
		await frames(2)


func _run():
	loc = root.get_node("Loc")
	sound = root.get_node("Soundscape")
	sound._paused = true
	loc.language = "uk"
	g = loc.tackle
	for id in g.ITEMS: g.add_item(id)
	change_scene_to_file("res://scenes/fishing_svitiaz.tscn")
	await scene_changed
	await frames(30)
	ui = current_scene._fishing
	rig = ui.rig
	rig.set_process(false)
	check_spread()
	var before = g.quantity("worm")
	cast("worm")
	await snapshot("cast")
	retrieve()
	assert(g.bait_mounted and g.quantity("worm")==before)
	cast("worm")
	bite(false)
	rig._process(.35)
	assert(not rig.bites.bait_taken and not rig.bites.hooked())
	assert(g.bait_mounted and g.quantity("worm")==before)
	retrieve()
	await miss("worm")
	await miss("bread")
	await miss("dough",true)
	print("BAIT PASS intact on early lift or lucky miss, soft/durable bait, empty hook, last piece, reload")
	loc.language = "en"
	for id in ["bolo","reel1000","mono14","stick","hook12"]: assert(g.equip(id))
	ui.refresh_gear()
	check_spread()
	await miss("maggot")
	g.switch_method(true)
	for id in ["feeder","reel5000","pe12","leader10","lead60"]: assert(g.equip(id))
	ui.refresh_gear()
	await miss("worm")
	g.switch_method(false)
	for id in ["whip","mono14","stick","hook12"]: assert(g.equip(id))
	ui.refresh_gear()
	var stock = g.quantity("worm")
	cast("worm")
	bite(true)
	ui._act()
	assert(rig.phase==rig.Phase.FIGHTING and not rig.bites.bait_taken)
	assert(g.quantity("worm")==stock-1)
	print("BAIT PASS bolo, feeder, successful strike wins and uses a single piece")
	await drain_audio()
	quit()
