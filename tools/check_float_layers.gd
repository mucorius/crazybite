# Render the real tackle over a still background and verify the actual pixels
# where the pole crosses a bobber. Needs a renderer, not headless mode.
extends "res://tools/check_feeder_play.gd"


func render_pose(pole: bool, bobber: bool) -> Image:
	rig._model.visible = pole
	rig._view.visible = bobber
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _run():
	loc = root.get_node("Loc")
	sound = root.get_node("Soundscape")
	sound._paused = true
	g = loc.tackle
	var water := ColorRect.new()
	water.color = Color("172837")
	root.add_child(water)
	water.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rig = load("res://scripts/float_rig.gd").new()
	root.add_child(rig)
	rig.set_process(false)
	rig.water = "svitiaz"
	rig.extent = root.get_visible_rect().size
	rig.distance_m = 6
	rig.configure()
	rig.fight = rig.Fight.new("bream",1500,6.,g)
	rig.fight.tension = .68
	rig.phase = rig.Phase.FIGHTING
	rig._age = 2.
	rig._t = 3.12
	for i in 8:
		for j in 35: rig._update_pose(1./60.)
		var u = (rig._base.y-rig._bob.y+12.)/(rig._base.y-rig._tip.y)
		var offset = rig._model._center(u).x-rig._bob.x
		rig.fight.sway = clampf(rig.fight.sway + offset / (rig.extent.x * .105),-1.,1.)
	await frames(2)
	var both := await render_pose(true,true)
	var blank := await render_pose(true,false)
	var bob := await render_pose(false,true)
	var water_only := await render_pose(false,false)
	var path := OS.get_environment("CAPTURE_PATH")
	if path:
		both.save_png(path+"/crossing.png")
		bob.save_png(path+"/crossing-bobber.png")
		blank.save_png(path+"/crossing-pole.png")
	var scale = Vector2(both.get_size())/rig.extent
	var target = Vector2i(rig._bob * scale)
	var occluded := 0
	var overlap := 0
	for x in range(target.x-10,target.x+11):
		for y in range(target.y-roundi(38*scale.y),target.y+1):
			var base = water_only.get_pixel(x,y)
			var art = blank.get_pixel(x,y)
			var buoy = bob.get_pixel(x,y)
			if abs(art.g-base.g)<.11 or abs(buoy.r-base.r)<.15: continue
			overlap += 1
			if both.get_pixel(x,y) == art: occluded += 1
	print("CROSSING ",target," pixels hidden ",occluded," of ",overlap)
	assert(overlap>=6 and occluded>=overlap*.85)
	print("OCCLUSION PASS whip covers the float in the actual frame")
	await drain_audio()
	quit()
