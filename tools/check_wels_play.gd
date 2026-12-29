# Same temporary profile and 30 fps as check_feeder_play. Real two-finger touch input.
extends "res://tools/check_feeder_play.gd"


func touch(pt,down,idx=0):
	var e=InputEventScreenTouch.new()
	e.position=pt
	e.index=idx
	e.pressed=down
	root.push_input(e,true)

func drag(pt,idx=0):
	var e=InputEventScreenDrag.new()
	e.index=idx
	e.position=pt
	root.push_input(e,true)


func turn_drag(fight, detents):
	var centre=fight._brake_center
	var contact=Vector2(0,-95.)
	touch(centre+contact,true,1)
	var steps=maxi(1,absi(detents)*6)
	for i in range(1,steps+1):
		drag(centre+contact.rotated(detents*PI/6.*i/steps),1)
	touch(centre+contact.rotated(detents*PI/6.),false,1)


func _run():
	loc=root.get_node("Loc")
	loc.set_debug_enabled(true)
	loc.apply_debug_values(15000,0,1380,1)
	loc.language="en"
	loc.left_handed=true
	g=loc.tackle
	sound=root.get_node("Soundscape")
	var shop=load("res://scripts/tackle_menu.gd").new()
	root.add_child(shop)
	await frames(9)
	await press(shop,"method_2")
	var link := "leader_wels5" if "wide" in OS.get_cmdline_user_args() else "leader_wels"
	for id in ["wels","reel10000","pe40",link,"lead150","livebait","fork","bell","landing_large"]:
		var slot = g.ITEMS[id].slot
		var method := 3 if slot in shop.EXTRAS else 2
		if shop._method != method: await press(shop,"method_"+str(method))
		await press(shop,slot)
		if id == link:
			var before=loc.gold
			await press(shop,"inspect_"+link)
			assert(shop._dialog and not shop._dialog.find_child("buy",true,false))
			await press(shop._dialog,"cancel")
			assert(loc.gold==before and not g.has_item(link))
		await press(shop,id)
		if shop._dialog:
			await press(shop._dialog,"buy")
		assert(g.has_item(id))
	shop.queue_free()
	for id in ["net40","scale","chart_dnipro"]:assert(loc.buy_tackle(id))
	assert(loc.choose_keepnet("net40"))
	g.switch_method(true)
	assert(g.assembly_plan().size()==5)
	change_scene_to_file("res://scenes/fishing_dnipro.tscn")
	await scene_changed
	await frames(40)
	ui=current_scene._fishing
	rig=ui.rig
	current_scene._open_my_tackle()
	var gear = current_scene._tackle_menu
	await frames(8)
	await press(gear,"assemble")
	assert(g.is_heavy() and g.ready_to_fish())
	await frames(8)
	await press(gear,"save_rig")
	gear.go_back()
	gear.go_back()
	await frames(12)
	await press(ui,"choose_bait")
	await press(ui._popup,"bait_livebait")
	await press(ui,"set_depth")
	ui._distance.value=54
	await frames(8)
	ui.close_popup()
	assert(not ui._feed.visible)
	await frames(18)
	rig.bites.rng.seed=1234
	await press(ui,"cast_action")
	await frames(114)
	assert(g.cast_weight()==175 and rig._landing>3.)
	assert(rig.phase==rig.Phase.AFLOAT)
	assert(rig.feeder.planted and rig.feeder.resting)
	await frames(3)
	await press(ui,"clip_bell")
	for i in 400:
		if rig.feeder.settled: break
		await frames(1)
	assert(rig.feeder.settled and rig.bites.spots.is_empty())
	await frames(23)
	for i in 3100:
		if rig.bites.hooked():break
		await frames(1)
	assert(rig.bites.hooked() and rig.bites.species=="catfish")
	await frames(15)
	await press(ui,"cast_action")
	assert(g.quantity("livebait")==4)
	assert(rig.fight.grams>=10000)
	var fight=ui._fight_ui
	touch(fight._home,true)
	turn_drag(fight,6-rig.fight.drag)
	await frames(2)
	for i in 12:
		drag(fight._home-Vector2(0,31*i))
		await frames(1)
	await frames(35)
	assert(rig.fight.pull>.90 and rig.fight.drag==6)
	for i in 3800:
		if rig.phase!=rig.Phase.FIGHTING:break
		if rig.fight.in_reach():
			touch(fight._net_center,true,1)
			touch(fight._net_center,false,1)
			touch(fight._home,false)
		await frames(1)
	await frames(24)
	await frames(90)
	assert(rig.fight.state==rig.fight.State.LANDED and rig.phase==rig.Phase.HELD)
	await press(ui._popup,"keep_catch")
	assert(loc.kept_grams()==rig.fight.grams)
	loc.load_settings()
	assert(g.rigs[0].rod=="wels" and g.ready_to_fish() and g.quantity("livebait")==4)
	assert(g.rigs[0].leader==link and g.quantity(link)==3)
	print("WELS PLAY PASS  ",link," ",rig.fight.grams," g, ",rig.fight.net_id,". Left-handed, two touch inputs.")
	await drain_audio()
	quit()
