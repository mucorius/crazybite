# XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 30 --script tools/check_navigation.gd
extends "res://tools/check_feeder_play.gd"


func back():
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(22)


func _run():
	loc = root.get_node("Loc")
	sound = root.get_node("Soundscape")
	assert(not quit_on_go_back and not auto_accept_quit)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	await frames(60)
	assert(loc.gold==200 and loc.pearls==0)
	for name in ["options","masters"]:
		current_scene._open_sheet(name)
		await frames(22)
		assert(current_scene._sheet_visible)
		await back()
		assert(not current_scene._sheet_visible and not loc._quitting)
	current_scene._on_start_pressed()
	await scene_changed
	await frames(22)
	for name in ["shop","journal","market"]:
		current_scene._open_menu(name)
		await frames(6)
		var menu = current_scene._map_menu
		if name=="journal":
			menu._open(0)
			await frames(4)
			await back()
			assert(menu._index==-1)
		await back()
		assert(current_scene._map_menu==null)
	current_scene._enter_fishing_scene("res://scenes/fishing_dnipro.tscn")
	await scene_changed
	await frames(20)
	ui = current_scene._fishing
	ui._depth_menu()
	await frames(4)
	ui._distance.value=6
	await back()
	assert(not ui._popup and loc.tackle.distance_m==6)
	current_scene._open_my_tackle()
	await frames(10)
	await back()
	assert(not current_scene._tackle_menu)
	await back()
	assert(current_scene.scene_file_path.ends_with("/game.tscn"))
	if not current_scene._zoomed_country.is_empty(): await back()
	await back()
	assert(current_scene.scene_file_path.ends_with("/main.tscn"))
	await frames(61)
	assert(loc.tackle.distance_m==6 and not loc._quitting)
	print("NAVIGATION PASS  title, options, achievements, shop, journal, market, water, tackle, saved distance")
	if "window" in OS.get_cmdline_user_args(): root.close_requested.emit()
	else: root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(loc._quitting and sound._paused)
	for player in sound._players.values(): assert(not player.playing)
	print("QUIT PASS")
