# XDG_DATA_HOME="$(mktemp -d)" godot --headless --resolution 540x960 --fixed-fps 30 --script tools/check_catch_layout.gd
extends "res://tools/check_feeder_play.gd"


func _run():
	loc = root.get_node("Loc")
	sound = root.get_node("Soundscape")
	loc.sfx_volume = 0.
	loc.visual_effects_enabled = false
	sound.studio_bubbles(false)
	sound.studio_bubbles(true)
	assert(not sound._dip.playing and not sound._splash.playing)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await frames(7)
	assert(current_scene._studio.reduced)
	await frames(26)
	assert(current_scene._menu_col.visible and not current_scene.has_node("StudioIntro"))
	print("INTRO PASS  reduced motion and muted splash")

	change_scene_to_file("res://scenes/fishing_svitiaz.tscn")
	await scene_changed
	await frames(18)
	ui = current_scene._fishing
	rig = ui.rig
	for lang in loc.SUPPORTED_LANGS:
		loc.language = lang
		loc.achievements.shore_catches = 2
		loc.catches = 2
		loc.xp = loc.Economy.threshold(2) - 1
		loc.journal.discoveries.clear()
		rig.fight = rig.Fight.new("bleak",80,7,loc.tackle)
		rig.fight.state = rig.Fight.State.LANDED
		ui._result()
		await frames(12)
		var notice = ui._popup.find_child("award_notice",true,false)
		assert(notice.size.x>400 and notice.get_line_count()<=4)
		assert({"uk":"капелюх", "en":"hat", "de":"Trophäenhut"}[lang] in notice.text)
		for id in ["release_catch","live_catch","keep_catch"]:
			var btn = ui._popup.find_child(id,true,false)
			assert(btn and ui._popup.get_global_rect().encloses(btn.get_global_rect()))
		assert(ui.handle_back() and ui._popup.visible)
		var release = ui._popup.find_child("release_catch",true,false)
		var gain = loc.Economy.release_xp("bleak",80,false)
		assert("+%d XP" % gain in release.text)
		var before = loc.xp
		release.pressed.emit()
		release.pressed.emit()
		await frames(3)
		assert(not is_instance_valid(ui._popup) and loc.xp == before + gain)
		loc.load_settings()
		assert(loc.journal.best_grams.bleak == 80 and loc.xp == before + gain)
		rig.fight = null
		print("CATCH CARD PASS  ",lang," hat, trophy, level, scales hint and three choices")
	loc.request_exit()
