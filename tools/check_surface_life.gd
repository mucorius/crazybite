# Real mobile renderer, disposable profile (see check_feeder_play.gd).
extends "res://tools/check_feeder_play.gd"


func snap(label: String):
	await frames(2)
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("CAPTURE_PATH")
	var image := root.get_texture().get_image()
	if dir: image.save_png(dir+"/"+label+".png")
	return image


func signs(water: String):
	var life = ui._life
	var state = rig.bites.rng.state
	life._rng.seed = 2526
	life.hide()
	life._wait = 0.
	for i in 200:
		life.refresh(.1,water,ui.size,rig._bob,false)
		if life.visible:
			var p = life._at/ui.size
			assert(p.y>.53 and p.y<.75 and absf(p.x-rig._bob.x/ui.size.x)>.17)
			assert(life._wait>=21.)
			life.refresh(3.,water,ui.size,rig._bob,false)
			assert(not life.visible)
		life._wait = 0.
	life.refresh(.1,water,ui.size,rig._bob,false)
	assert(life.visible and state==rig.bites.rng.state)
	life._kind = life.Sign.CHASE
	life._time = .47
	life.queue_redraw()
	var screen = await snap(water+"-chase")
	var center = (rig._lens.position+rig._lens.size*.5)/ui.size
	var pixel = screen.get_pixelv(Vector2i((center+Vector2(-.058,.01))*Vector2(screen.get_size())))
	assert(pixel.v>.10,"Black water in the magnifier")
	rig.bites.species="roach"
	ui._process(.01)
	assert(not life.visible)
	rig.bites.species=""
	for mode in ["rain","off"]:
		loc.visual_effects_enabled = mode!="off"
		loc.rain_intensity = 1. if mode=="rain" else 0.
		life._wait=0.
		ui._process(.1)
		assert(not life.visible)
	loc.visual_effects_enabled=true
	print("WATER PASS  ",water," surface area, quiet period, rain, no FX and lens")


func run_fish(id: String, grams: int, state: int, label: String):
	rig.fight = rig.Fight.new(id,grams,8.,g,1)
	var f = rig.fight
	var trout = id=="trout"
	if trout: f.runs._jump_at = 1.15
	else:
		f.distance = 5.
		f._strength = .71
	rig._change(rig.Phase.FIGHTING)
	for i in (85 if trout else 36):
		f.pull=.28
		rig._process(1./60.)
	assert(rig._catch.visible and rig._catch._revealing)
	if g.is_feeder(): assert(not rig.feeder._landing)
	await snap(label)
	assert(rig._catch._canvas.modulate.a>.85)
	if state==f.State.SCOOPING:
		f.distance=1.4
		assert(f.scoop(g))
	else: f.state = state
	rig._process(1./60.)
	assert(rig.phase==rig.Phase.RETRIEVING)
	if state==f.State.SCOOPING:
		assert(rig._catch.visible and not rig._catch._revealing)
		assert(rig._catch._hook.visible and rig._catch._net.visible)
		assert(rig._catch._flank.get_shader_parameter("waterline")==-4000.)
		assert(rig.bites.active_spot(8).alarm==0.)
		rig._process(.85)
		await snap(label+"-net")
	else:
		assert(not rig._catch.visible)
		var alarm = rig.bites.active_spot(8).alarm
		assert((alarm>0.)==(grams>=1000))
	print("FIGHT PASS  ",label," state ",state)


func _run():
	loc = root.get_node("Loc")
	sound = root.get_node("Soundscape")
	sound._paused = true
	loc.studio_intro_played=true
	loc.debug_enabled=true
	loc.debug_weather=loc.Weather.Mode.CLEAR
	loc._game_ms = 389*loc.MS_PER_GAME_MINUTE
	loc._last_tick_ms=-1
	loc._refresh_clock()
	loc.float_lens_enabled=true
	g=loc.tackle
	for id in g.ITEMS: g.add_item(id)
	for id in ["bolo","reel3000","mono18","stick","hook10"]: assert(g.equip(id))
	assert(g.select_bait("worm") and g.mix_bag("feed_bream"))
	for water in ["tisza","svitiaz","dnipro","tisza"]:
		loc.language="en" if water!="dnipro" else "uk"
		loc.left_handed=water=="dnipro"
		g.distance_m=8
		g.depth_dm=10 if water=="svitiaz" else 13
		change_scene_to_file("res://scenes/fishing_"+water+".tscn")
		await scene_changed
		await frames(28)
		ui=current_scene._fishing
		rig=ui.rig
		rig.set_process(false)
		ui.set_process(false)
		rig.distance_m=8
		rig.update_target()
		rig.bites.reset()
		rig._change(rig.Phase.AFLOAT)
		rig._age=2.
		if g.is_feeder():
			rig.feeder.bottom_distance=8
			rig.feeder.settled=true
		rig._update_pose(.016)
		ui._process(.1)
		if not g.is_feeder(): await signs(water)
		else: sound._paused=true
		var b = rig.bites
		b.feed("feed_bream",8,20 if g.is_feeder() else 167)
		var rig_type = "feeder" if g.is_feeder() else "float"
		for mark in ["new","mature","fade","full","scared"]:
			match mark:
				"mature": b.age_spots(43.55)
				"fade": b.age_spots(31.)
				"full":
					for i in 5: b.feed("feed_bream",8)
				"scared": b.scatter(8)
			ui._process(.2)
			assert(ui._feed_status.visible and ui._feed_status.get_combined_minimum_size().x<=320.)
			assert(Rect2(Vector2.ZERO,ui.size).encloses(ui._feed_status.get_rect()))
			if water=="dnipro" or mark=="mature":
				await snap(water+"-"+rig_type+"-"+mark)
		b.spots.clear()
		b.feed("feed_bream",8)
		if g.is_feeder():
			await run_fish("trout",1120,rig.Fight.State.BROKEN,"feeder-leap")
		elif water=="svitiaz":
			await run_fish("bream",1680,rig.Fight.State.SCOOPING,"roll")
		elif water=="dnipro":
			await run_fish("bream",1180,rig.Fight.State.ESCAPED,"scattered")
			g.switch_method(true)
			for id in ["feeder","reel5000","pe12","leader10","cage50"]: assert(g.equip(id))
		else:
			await run_fish("trout",940,rig.Fight.State.ESCAPED,"float-leap")
	await drain_audio()
	quit()
