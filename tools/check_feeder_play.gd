# XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 30 --disable-vsync --resolution 540x960 --script tools/check_feeder_play.gd
# This test buys, saves and reloads gear in a disposable Linux profile.
extends SceneTree

var loc
var g
var sound
var ui
var rig

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/"):
		printerr("Please set XDG_DATA_HOME to a fresh temporary directory.")
		quit(2)
		return
	call_deferred("_run")


func frames(n):
	for i in n: await process_frame


func press(node, id):
	var b = node.find_child(id,true,false)
	assert(b is Button and not b.disabled and b.is_visible_in_tree(),id)
	b.pressed.emit()
	await frames(3)


func stir(mixer,n):
	var center = mixer.get_global_rect().get_center()
	var click = InputEventMouseButton.new()
	click.position = center+Vector2(185,0)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click,true)
	for i in n*18+2:
		var e = InputEventMouseMotion.new()
		e.position = center+Vector2(180.+26.*sin(i*.093),0).rotated(i*TAU/18.)
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(e,true)
		await frames(1)
	var release = click.duplicate()
	release.pressed = false
	root.push_input(release,true)


func shop_and_equip():
	var shop=load("res://scripts/tackle_menu.gd").new()
	root.add_child(shop)
	await frames(8)
	await press(shop,"method_2")
	for id in ["feeder","reel5000","pe12","leader10","cage50","bell","bucket","feed_bream","livebait","landing_large","lead60","worm"]:
		var attr = g.ITEMS[id]
		var balance = loc.gold
		var slot = g.ITEMS[id].slot
		var method := 3 if slot in shop.EXTRAS else 2
		if shop._method != method: await press(shop,"method_"+str(method))
		await press(shop,slot)
		await press(shop,id)
		if shop._dialog: await press(shop._dialog,"buy")
		assert(g.has_item(id) and loc.gold==balance-attr.price)
	shop.queue_free()
	change_scene_to_file("res://scenes/fishing_dnipro.tscn")
	await scene_changed
	await frames(40)
	ui=current_scene._fishing
	rig=ui.rig
	assert(not g.is_feeder())
	current_scene._open_my_tackle()
	var gear = current_scene._tackle_menu
	await frames(8)
	await press(gear,"method_2")
	assert(not g.ready_to_fish() and g.needs_bankstick() and g.assembly_plan().is_empty())
	var old_balance=loc.gold
	# Insufficient funds must not offer a purchase or get around the requirement.
	var short_by_one=g.ITEMS.fork.price-1
	assert(loc.apply_debug_values(short_by_one,0))
	await press(gear,"buy_fork")
	assert(not gear._dialog.find_child("buy",true,false))
	assert(not loc.buy_tackle("fork") and loc.gold==short_by_one and not g.ready_to_fish())
	await press(gear._dialog,"cancel")
	assert(loc.apply_debug_values(old_balance,0))
	await press(gear,"buy_fork")
	await press(gear._dialog,"cancel")
	assert(loc.gold==old_balance and g.needs_bankstick())
	gear.go_back()
	await frames(4)
	assert(not ui.visible and current_scene._tackle_btn.visible)
	current_scene._open_my_tackle()
	gear = current_scene._tackle_menu
	await frames(4)
	await press(gear,"buy_fork")
	await press(gear._dialog,"buy")
	assert(loc.gold==old_balance-g.ITEMS.fork.price and not g.needs_bankstick())
	assert(not loc.buy_tackle("fork") and loc.gold==old_balance-g.ITEMS.fork.price)
	assert(gear.find_child("buy_fork",true,false)==null)
	await press(gear,"assemble")
	assert(g.ready_to_fish() and g.equipped.terminal=="cage50")
	await press(gear,"save_rig")
	gear.go_back()
	gear.go_back()
	await frames(12)
	assert(ui.visible and rig.feeder.visible)
	await press(ui,"set_depth")
	ui._distance.value=22
	await press(ui._popup,"tip_2")
	assert(not ui._flow_note.text.contains("Глибина"))
	await press(ui._popup,"tip_1")
	ui.close_popup()
	assert(rig.distance_m==22 and g.distance_m==22)
	await press(ui,"choose_bait")
	assert(ui._popup.find_child("bait_livebait",true,false).disabled)
	await press(ui._popup,"bait_worm")
	print("OK  Shop, empty gear on shore, assembly, save, distance and tip")


func mix_and_load():
	await press(ui,"cast_action")
	await press(ui._popup,"feed_bream")
	var mixer=ui._popup.find_child("mixer",true,false)
	await frames(48)
	await stir(mixer,3)
	await frames(15)
	await press(ui._popup,"water")
	await frames(33)
	await stir(mixer,5)
	await frames(29)
	assert(g.mix_grams==1000 and not g.has_item("feed_bream"))
	await press(ui._popup,"finish_mix")
	await press(ui._popup,"pack_cage")
	await frames(25)
	assert(g.packed and g.mix_grams==1000 and not ui._popup)
	loc.load_settings()
	assert(g.rigs.size()==1 and g.is_feeder() and g.packed and g.distance_m==22)
	await press(ui,"cast_action")
	assert(g.mix_grams==980 and not g.packed and rig.phase==rig.Phase.CASTING)
	print("OK  Filled by circular pointer gestures, saved mixing state, consumed 20 g once")


func wait_bite(bell):
	for i in 200:
		if rig.phase==rig.Phase.AFLOAT:break
		await frames(1)
	assert(rig.phase==rig.Phase.AFLOAT)
	assert(not rig.feeder.settled)
	assert(rig.feeder.planted and rig.feeder.resting)
	await frames(3)
	if bell:
		await press(ui,"clip_bell")
		assert(rig.feeder.bell)
	var spots = rig.bites.spots.size()
	for i in 400:
		if rig.feeder.settled:break
		assert(rig.bites.spots.size()==spots and rig.bites.species=="")
		await frames(1)
	assert(rig.feeder.settled)
	var f=rig.feeder
	assert(f._ground_contact==1. and f.model.project(0.).distance_to(f._butt_ground-Vector2.DOWN*8.)<.1)
	var foot=f.model._foot
	await press(ui,"bankstick")
	await frames(19)
	assert(not f.resting and f._ground_contact==0. and f.model._foot==foot)
	await press(ui,"bankstick")
	await frames(34)
	assert(f.resting and f._ground_contact==1. and f.model._foot==foot)
	assert(rig.bites.spots.size()==spots+(1 if g.dose()>0 else 0))
	if g.dose()>0:
		assert(rig.bites.spots.back().metres==22)
	for i in 6000:
		if rig.bites.hooked():break
		await frames(1)
	assert(rig.bites.hooked() and bell==sound._bell.playing)
	assert(not sound._dip.playing)
	print("OK  Natural bite ",rig.bites.species," at ",rig._age," s, clipped bells ",bell," drop-back ",rig.bites.drop_back)


func land():
	var before=g.quantity("worm")
	await press(ui,"cast_action")
	assert(rig.phase==rig.Phase.FIGHTING and not sound._bell.playing)
	assert(not rig.feeder.resting and not rig.feeder.bell)
	assert(g.quantity("worm")==before-1)
	for i in 3600:
		if rig.phase!=rig.Phase.FIGHTING:break
		rig.fight.pull=.94
		rig.fight.drag=6
		if rig.fight.in_reach():assert(rig.fight.scoop(g))
		await frames(1)
	await frames(125)
	assert(rig.fight.state==rig.fight.State.LANDED and rig.phase==rig.Phase.HELD)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(2)
	assert(is_instance_valid(ui._popup) and ui._popup.visible and loc.keepnet.is_empty())
	await press(ui._popup,"keep_catch")
	assert(loc.kept_grams()==rig.fight.grams)
	print("OK  Strike, retrieve, keep, ",rig.fight.grams," g")


func check_live():
	var n=g.quantity("livebait")
	assert(loc.keep_fish("bleak",101))
	assert(not loc.keep_as_bait(1))
	assert(loc.keep_fish("bleak",100))
	assert(loc.keep_as_bait(2) and not loc.keep_as_bait(2))
	assert(loc.keep_fish("roach",65) and not loc.keep_as_bait(2))
	assert(not loc.keep_as_bait(-1) and g.quantity("livebait")==n+1)
	loc.load_settings()
	assert(loc.keepnet.size()==3 and g.quantity("livebait")==n+1 and g.bleak_weights.get(100)==1)
	print("OK  Live bait conversion including 100 g, species, double tap and reload")


func _run():
	loc=root.get_node("Loc")
	loc.language="uk"
	loc.set_debug_enabled(true)
	loc.apply_debug_values(15000,0,390,1)
	g=loc.tackle
	sound=root.get_node("Soundscape")
	await shop_and_equip()
	rig.bites.rng.seed=1234
	await mix_and_load()
	await wait_bite(true)
	await land()
	check_live()
	assert(g.equip("lead60"))
	ui.refresh_gear()
	assert(not ui._feed.visible)
	await press(ui,"cast_action")
	await wait_bite(false)
	assert(g.mix_grams==980)
	await frames(96)
	await press(ui,"cast_action")
	assert(not rig.feeder.speedup and ui._action.text=="МОТАТИ")
	var start=rig._return_range
	await frames(5)
	var normal=start-rig._return_range
	await press(ui,"cast_action")
	assert(rig.feeder.speedup and ui._action.text=="ШВИДКО")
	start=rig._return_range
	await frames(5)
	assert(normal>0. and absf((start-rig._return_range)/normal-4.)<.01)
	await press(ui,"cast_action")
	assert(not rig.feeder.speedup and ui._action.text=="МОТАТИ")
	await press(ui,"cast_action")
	await frames(125)
	assert(rig.phase==rig.Phase.HELD)
	g.switch_method(false)
	ui.refresh_gear()
	assert(g.ready_to_fish() and not rig.feeder.visible and rig._model.visible)
	await drain_audio()
	print("FEEDER PLAY PASS")
	quit()

# Accelerated rendering can finish before the audio thread has advanced.
# Give stopped sounds time to release their playback resources on exit.
func drain_audio():
	sound._paused=true
	sound._stop_effects()
	for player in sound._players.values():player.stop()
	await frames(5)
	OS.delay_msec(290)
	await frames(10)
