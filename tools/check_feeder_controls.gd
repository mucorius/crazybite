# XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tools/check_feeder_controls.gd
# Run against the same rig and HUD as the game, without random bite timing.
extends "res://tools/check_wels_play.gd"

var measured := 0
var least_tug := INF
var least_fight := INF
var fork_min := INF
var fork_max := 0.
var right_turns := 0

func _run():
	loc=root.get_node("Loc")
	sound=root.get_node("Soundscape")
	sound._paused=true
	loc.set_debug_enabled(true)
	loc.apply_debug_values(15000,0,390,1)
	g=loc.tackle
	g.switch_method(true)
	assert(loc.buy_tackle("fork"))
	rig=load("res://scripts/float_rig.gd").new()
	root.add_child(rig)
	rig.set_process(false)
	var controls=load("res://scripts/fight_controls.gd").new()
	root.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for heavy in [false,true]:
		var pieces=["wels","reel10000","pe40","leader_wels","lead150"] if heavy else ["feeder","reel5000","pe12","leader10","cage50"]
		for id in pieces:
			assert(loc.buy_tackle(id))
			assert(g.equip(id))
		assert(g.is_heavy()==heavy)
		for hand in [false,true]:
			loc.left_handed=hand
			test_knob(controls)
		for tip in (1 if heavy else 3):
			g.tip=tip
			rig.phase=rig.Phase.HELD
			rig.fight=null
			rig.configure()
			rig.feeder.planted=true
			rig.feeder.bell=true
			rig.feeder._post=1.
			for water in ["svitiaz","dnipro","tisza"]:
				rig.water=water
				var last=mini(rig.Bed.max_cast(water),g.reach_m())
				for distance in [2,8,22,last]:
					rig.distance_m=distance
					rig.feeder.before_cast(water,distance)
					rig.feeder.settled=true
					for display in [Vector2(1080,1920),Vector2(1080,2400),Vector2(1440,1920)]:
						rig.extent=display
						rig.target=rig.Bed.feeder_project(water,distance)*display
						for fps in [30,60,120]:
							test_pose(fps)
	print("POSE PASS ",measured," cases, minimum drop at bite ",least_tug," and fight ",least_fight," logical px. Rest ",fork_min,"..",fork_max," % of height")
	print("GESTURE PASS ",right_turns," layouts. Two fingers, +/- taps, seam, centre, release, cancellation, both stops.")
	await drain_audio()
	quit()

func test_knob(c):
	var fight=rig.Fight.new("bream",1500,22.,g)
	c.start(fight)
	var p=c._brake_center
	assert((p.x>c.size.x*.5)==loc.left_handed)
	assert((p.x>c._home.x)==loc.left_handed)
	touch(c._home,true)
	drag(c._home+Vector2.UP*c.TRAVEL)
	assert(fight.pull>.99)
	touch(p+Vector2.LEFT*98,true,1)
	assert(fight.drag==7)
	# Exercise the branch cut going from 173 to -157 degrees.
	drag(p+Vector2.from_angle(deg_to_rad(173))*97.,1)
	drag(p+Vector2.from_angle(deg_to_rad(-157))*97.,1)
	assert(fight.drag==8)
	drag(p,1)
	drag(p+Vector2.RIGHT*92.,1)
	assert(fight.drag==8)
	drag(p+Vector2.LEFT*92.,1)
	assert(fight.drag==8)
	touch(p,false,1)
	assert(fight.pull>.99)
	turn_drag(c,14)
	assert(fight.drag==10)
	turn_drag(c,-1)
	assert(fight.drag==9)
	turn_drag(c,-15)
	assert(fight.drag==1)
	turn_drag(c,4)
	assert(fight.drag==5)
	for side in [1,-1]:
		var tap=p+c._fine_mark(side)
		var prev=fight.drag
		touch(tap,true,1)
		touch(tap,false,1)
		assert(fight.drag==prev+side)
	var plus=p+c._fine_mark(1)
	touch(plus,true,1)
	var cancel=InputEventScreenTouch.new()
	cancel.index=1
	cancel.position=plus
	cancel.canceled=true
	root.push_input(cancel,true)
	assert(fight.drag==5 and c._drag_id==c.NONE and fight.pull>.99)
	touch(p+Vector2.UP*96,true,1)
	c.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(fight.pull==0. and c._drag_id==c.NONE and c._pull_id==c.NONE)
	assert(c._drag_cap.visible)
	fight.reel=false
	c.start(fight)
	assert(not c._drag_cap.visible)
	turn_drag(c,2)
	assert(fight.drag==5)
	right_turns+=1

func _simulate(fps, n):
	for k in n:
		rig.feeder.pose(rig,1./fps)
	var model=rig.feeder.model
	var tip=model.tip()
	assert(tip.is_finite() and tip.x>0. and tip.x<rig.extent.x and tip.y>0. and tip.y<rig.extent.y)
	assert(tip.distance_to(model.line_path()[-1])<.001)
	return tip

func test_pose(fps):
	var f=rig.feeder
	var model=f.model
	rig.fight=null
	rig.phase=rig.Phase.AFLOAT
	rig.bites.reset()
	rig._age=f.sink_time+2.
	f._time=0.
	f.resting=true
	f._lower=1.
	var quiet=_simulate(fps,roundi(fps*.61))
	var origin=model._fork_at
	var foot=model._foot
	var height=(foot.y-origin.y)*100./rig.extent.y
	fork_min=minf(fork_min,height)
	fork_max=maxf(fork_max,height)
	assert(height>7.5 and height<12.5)
	assert((model.project(0.)+Vector2.DOWN*8.).distance_to(f._butt_ground)<.1)
	assert(absf(origin.x/rig.extent.x-.5)<.13)
	assert(absf(foot.x-origin.x)<.12*(foot.y-origin.y) and foot.x<rig.extent.x)
	for guide in model._guides: assert(absf(guide[0]-model.REST_U*model._span)>50.)
	assert(origin.distance_to(model.project(model._span*model.REST_U))<.1)
	rig.bites.species="bream"
	rig.bites.bottom_bite=true
	rig.bites.drop_back=false
	rig.bites.window=3.
	rig.bites.elapsed=1.05
	var pulled=_simulate(fps,roundi(fps*.42))
	least_tug=minf(least_tug,pulled.y-quiet.y)
	assert(pulled.y>quiet.y+9.)
	assert(pulled.distance_to(f._basket)<quiet.distance_to(f._basket))
	assert(model._spine[-1].w<0., "the tip must not double back towards the hand")
	assert(origin.distance_to(model.project(model._span*model.REST_U))<.1)
	rig.bites.drop_back=true
	var released=_simulate(fps,roundi(fps*.44))
	assert(released.y<quiet.y and f._slack>45.)
	assert(model._foot==foot and model._fork_at==origin)
	rig.phase=rig.Phase.FIGHTING
	rig.fight=rig.Fight.new("bream",1500,rig.distance_m,g)
	rig._age=.93
	f.resting=false
	rig.fight.tension=.16
	var light=_simulate(fps,roundi(fps*.64))
	rig.fight.tension=.91
	var loaded=_simulate(fps,roundi(fps*.46))
	least_fight=minf(least_fight,loaded.y-light.y)
	assert(loaded.y>light.y+25. and model._spine[-1].w<0.)
	assert(loaded.distance_to(f._basket)<light.distance_to(f._basket))
	assert(model._foot==foot and model._fork_at==origin)
	measured+=1
