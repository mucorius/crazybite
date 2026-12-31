# Use a fresh XDG_DATA_HOME under /tmp, as in check_feeder_play.gd.
extends "res://tools/check_feeder_play.gd"

var atlas
var out := OS.get_environment("CAPTURE_PATH")


func touch(pos: Vector2, down: bool, index := 0, canceled := false):
	var e := InputEventScreenTouch.new()
	e.position = pos
	e.index = index
	e.pressed = down
	e.canceled = canceled
	root.push_input(e,true)


func drag(pos: Vector2, index := 0):
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	root.push_input(e,true)


func snapshot(label: String):
	await RenderingServer.frame_post_draw
	if out: root.get_texture().get_image().save_png(out+"/"+label+".png")


func flick(samples: int, hz: int) -> float:
	var start = atlas.size * .5
	atlas._camera_focus_uv = Vector2(.5,.5)
	atlas._apply_camera_transform()
	touch(start,true)
	assert(atlas._pointer_down and atlas._pointer_id == 0)
	var t0 = atlas._last_pan_us
	for n in range(1,samples+1):
		atlas._move_pointer(start+Vector2(70.*n/samples,0), t0+roundi(200000.*n/samples))
	var release = start+Vector2(70,0)
	atlas._last_pan_us = Time.get_ticks_usec()
	touch(release,false)
	assert(not atlas._pointer_down and atlas._pan_vel_u < 0.)
	for i in hz: atlas._process(1./hz)
	var dist = (.5 - atlas._camera_focus_uv.x)*atlas._map_canvas.size.x
	assert(dist > 75.)
	return dist


func _run():
	loc = root.get_node("Loc")
	sound = root.get_node("Soundscape")
	sound._paused = true
	assert(not loc.show_fps and not loc._fps_label)
	loc.set_show_fps(true)
	loc.load_settings()
	assert(loc.show_fps and loc._fps_label.visible and loc._fps_label.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	loc.catches = 1
	loc.language = "uk"
	change_scene_to_file("res://scenes/game.tscn")
	await scene_changed
	await frames(32)
	atlas = current_scene
	var midpoint = atlas.size * .5
	var origin = atlas._map_canvas.position
	touch(midpoint,true)
	assert(atlas._pointer_down)
	touch(midpoint+Vector2(160,0),true,1)
	drag(midpoint+Vector2(323,0),1)
	touch(midpoint+Vector2(323,0),false,1)
	assert(atlas._map_canvas.position == origin and atlas._pointer_down)
	drag(midpoint+Vector2(4,0))
	drag(midpoint+Vector2(65,32))
	assert(atlas._map_canvas.position.distance_to(origin+Vector2(65,0)) < .01)
	touch(midpoint+Vector2(65,32),false,0,true)
	assert(not atlas._pointer_down and atlas._pan_vel_u == 0.)
	touch(midpoint,true)
	drag(midpoint+Vector2(-55,18))
	atlas._last_pan_us -= 130000
	touch(midpoint+Vector2(-55,18),false)
	assert(atlas._pan_vel_u == 0.)
	# Same gesture sampled at different input and screen frequencies.
	var expected = flick(6,30)
	for samples in [6,12,24,48]:
		for hz in [30,60,90,120]:
			assert(absf(flick(samples,hz)-expected)<.15)
	print("FLICK PASS distance ",expected," at 30..240 Hz input and 30..120 Hz display")
	touch(midpoint,true)
	drag(midpoint+Vector2(5000,0))
	assert(absf(atlas._map_canvas.position.x)<.01)
	drag(midpoint-Vector2(5000,0))
	assert(absf(atlas._map_canvas.get_rect().end.x-atlas.size.x)<.01)
	atlas.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not atlas._pointer_down and atlas._pan_vel_u == 0.)
	touch(midpoint,false)
	atlas._camera_focus_uv = Vector2(.52,.5)
	atlas._apply_camera_transform()
	for lang in loc.SUPPORTED_LANGS:
		loc.set_language(lang)
		await frames(6)
		for item in atlas._nav_items:
			var width = item.lbl.get_combined_minimum_size().x
			assert(width+2. <= item.btn.size.x,"%s: %s vs %s"%[lang,width,item.btn.size.x])
		assert(atlas._award_count.visible and atlas._award_count.text=="1")
		await snapshot("dock-"+lang)
		if lang == "uk":
			loc.set_show_fps(false)
			assert(not loc._fps_label.visible)
		await press(atlas,"nav_achievements")
		await frames(30)
		assert(atlas._sheet_visible and atlas._sheet_body.has_node("Achievements"))
		assert(atlas._sheet_body.size.x<=atlas._sheet_scroll.size.x+1)
		await snapshot("awards-"+lang)
		if lang == loc.SUPPORTED_LANGS.keys().back():
			var before = loc.pearls
			await press(atlas,"claim_first")
			assert(not atlas._award_count.visible and loc.pearls>before)
			assert(atlas._pearl_lbl.text==loc.format_number(loc.pearls))
		atlas._close_sheet()
		await frames(30)
	var pin = atlas._country_markers.ukraine.get_global_rect().get_center()
	assert(atlas._country_at(pin)=="ukraine")
	touch(pin,true)
	touch(pin,false)
	await frames(60)
	assert(atlas._zoomed_country=="ukraine")
	for item in atlas._spot_markers.values():
		assert(item.btn.is_visible_in_tree() and item.btn.size.x>30)
		assert(Rect2(Vector2.ZERO,atlas.size).has_point(item.btn.get_global_rect().get_center()))
	await snapshot("pins")
	await check_water_access()
	atlas._zoom_out_to_europe()
	await frames(52)
	assert(atlas._zoomed_country.is_empty())
	print("MAP PASS touch, cancel, edges, holds, pins, zoom, UA/EN/DE dock, badge, reward")
	await drain_audio()
	quit()


func check_water_access():
	assert(loc.level == 1 and loc.can_fish_at("dnipro") and not loc.can_fish_at("bad_id"))
	assert(atlas._spot_markers.dnipro.halo.visible)
	for pair in [["svitiaz", 7], ["tisza", 14]]:
		var sid = pair[0]
		var required = pair[1]
		var marker = atlas._spot_markers[sid]
		assert(not loc.can_fish_at(sid) and not marker.halo.visible)
		loc.xp = loc.Economy.threshold(required) - 1
		assert(loc.keep_fish("bleak", 20))
		assert(loc.level == required - 1 and not loc.can_fish_at(sid))
		assert(marker.btn.texture_normal == atlas.TEX_ICON_LOCK)
		marker.btn.pressed.emit()
		await frames(24)
		for lang in loc.SUPPORTED_LANGS:
			loc.set_language(lang)
			await frames(3)
			assert(loc.tr_key("water_level") % required in marker.lbl.text)
			var fish = atlas._sheet_body.get_node("fish_here")
			assert(fish.disabled and fish.text == loc.tr_key("water_unlock") % required)
			assert(not atlas._sheet_body.get_node("species").disabled)
			fish.pressed.emit()
			assert(not atlas._transitioning and atlas._sheet_visible)
		await snapshot("locked-" + sid)
		loc.release_fish(0)
		await frames(4)
		assert(loc.level == required and loc.can_fish_at(sid))
		assert(marker.halo.visible and marker.btn.texture_normal == atlas.TEX_ICON_PIN)
		assert(marker.lbl.text == loc.tr_key("spot_" + sid + "_name"))
		var unlocked = atlas._sheet_body.get_node("fish_here")
		assert(not unlocked.disabled and unlocked.text == loc.tr_key("btn_fish_here"))
		atlas._close_sheet()
		await frames(20)
		loc.load_settings()
		assert(loc.level == required and loc.can_fish_at(sid))
		await snapshot("opened-" + sid)
	print("WATER PASS  Dnipro 1, Svitiaz 7, Tisza 14, locked entry, releases, language and reload")
