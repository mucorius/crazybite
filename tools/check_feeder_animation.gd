# XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tools/check_feeder_animation.gd
# Travel from splash to rest, bite, line release and loaded retrieve.
extends "res://tools/check_feeder_play.gd"

var cases := 0
var pulls := 0
var heights := Vector2(1.,0.)
var min_clearance := 1.
var largest_step := 0.
var max_turn := 0.
var frames_checked := 0

func _run():
	loc=root.get_node("Loc")
	sound=root.get_node("Soundscape")
	sound._paused=true
	g=loc.tackle
	for id in g.ITEMS:g.add_item(id)
	g.switch_method(true)
	rig=load("res://scripts/float_rig.gd").new()
	root.add_child(rig)
	rig.set_process(false)
	for heavy in [false,true]:
		var pieces=["wels","reel10000","pe40","leader_wels","lead150"] if heavy else ["feeder","reel5000","pe12","leader10","cage50"]
		for id in pieces: assert(g.equip(id))
		for tip in (1 if heavy else 3):
			g.tip=tip
			rig.phase=rig.Phase.HELD
			rig.fight=null
			rig.configure()
			if heavy: check_wels_eyes(rig.feeder.model)
			rig.feeder.planted=true
			rig.feeder.bell=true
			for water in ["svitiaz","dnipro","tisza"]:
				rig.water=water
				var last=mini(rig.Bed.max_cast(water),g.reach_m())
				var prev=1.
				for step in range(1,10*last):
					var pt=rig.Bed.feeder_project(water,step*.1)
					assert(pt.y<=prev+.00001 and pt.y<.795)
					assert(pt.x>.332 or pt.y<.629)
					if water=="dnipro":
						assert(pt.x>.50 and pt.x<.56)
						assert(rig.Bed.project(water,maxf(2.,step*.1)).x>.50)
					prev=pt.y
				for distance in [2,5,8,14,22,32,55,last]:
					rig.distance_m=distance
					rig.feeder.before_cast(water,distance)
					rig.feeder.settled=true
					for display in [Vector2(1080,1920),Vector2(1080,2400),Vector2(1440,1920)]:
						rig.extent=display
						rig.target=rig.Bed.feeder_project(water,distance)*display
						check_rest()
						check_pull()
	print("REST PASS ",cases," placements and ",frames_checked," frames, min tip clearance ",min_clearance," maximum handle step ",largest_step," height ",heights)
	print("TENSION PASS ",pulls," loads, peak turn in degrees ",rad_to_deg(max_turn))
	await drain_audio()
	quit()

func advance_pose(dt):
	rig.feeder.pose(rig,dt)
	var m=rig.feeder.model
	assert(m._frame.has_point(m.tip()))
	assert(m._frame.has_point(m.project(0.)))
	assert(m._frame.has_point(m._foot))
	assert(m._frame.has_point(m.project(363.,108.)))
	assert(m.tip().distance_to(m.line_path()[-1])<.01)
	frames_checked+=1

func check_rest():
	var f=rig.feeder
	rig.fight=null
	rig.bites.reset()
	rig.phase=rig.Phase.AFLOAT
	rig._age=0.
	f._time=0.
	f._lower=0.
	f._post=1.
	f._body=.035
	f._flex=0.
	f._body_speed=0.
	f._velocity=0.
	f.resting=true
	advance_pose(0.)
	var fork=f.model._fork_at
	var foot=f.model._foot
	var post=(foot.y-fork.y)/rig.extent.y
	heights=Vector2(minf(heights.x,post),maxf(heights.y,post))
	var prev=f._rear
	var seated=false
	for i in 45:
		rig._age+=1./30.
		advance_pose(1./30.)
		assert(f.model._fork_at==fork and f.model._foot==foot)
		assert(f._rear.y>=prev.y-.02 and f._rear.y+8.<=f._butt_ground.y+.02)
		if f._lower>=.70:
			assert(f.model.project(f.model._span*f.model.REST_U).distance_to(fork)<.12)
			if f._ground_contact<.99:seated=true
		largest_step=maxf(largest_step,absf(f._rear.y-prev.y)/rig.extent.y)
		prev=f._rear
	assert(seated and f._ground_contact==1. and largest_step<.014)
	var hand=f._rear
	rig._age=f.sink_time+2.
	for i in 8:advance_pose(.125)
	var unloaded=f.model.tip()
	rig.bites.species="bream"
	rig.bites.bottom_bite=true
	rig.bites.drop_back=false
	rig.bites.window=3.
	for i in range(90):
		rig.bites.elapsed=i/30.
		advance_pose(1./30.)
		var t=f.model.tip()
		assert(f._rear.distance_to(hand)<.05)
		assert(f.model.project(f.model._span*f.model.REST_U).distance_to(fork)<.1)
		min_clearance=minf(min_clearance,(f._basket.y-t.y)/rig.extent.y)
		assert(min_clearance>.008)
		if i>=24 and i<=70:
			assert(t.y>unloaded.y+10. and t.distance_to(f._basket)<unloaded.distance_to(f._basket))
			check_arc(f.model)
	rig.bites.elapsed=1.05
	rig.bites.drop_back=true
	for i in 16:advance_pose(1./30.)
	assert(f.model.tip().y<unloaded.y and f._slack>45.)
	cases+=1

func check_pull():
	var f=rig.feeder
	rig.phase=rig.Phase.FIGHTING
	rig.fight=rig.Fight.new("bream",1500,rig.distance_m,g)
	rig._age=2.
	f.pick_up()
	for sway in [-1.,0.,1.]:
		rig.fight.sway=sway
		var prev=Vector2.ZERO
		for tension in [.08,.32,.55,.72,.90,1.08]:
			rig.fight.tension=tension
			for i in 6:advance_pose(.125)
			var pt=f.model.tip()
			if prev!=Vector2.ZERO:
				assert(pt.y>prev.y and pt.distance_to(f._basket)<prev.distance_to(f._basket))
			if tension>=.90:
				check_arc(f.model)
				assert(pt.y<f._basket.y)
				assert(absf(f.model._roll+PI*.75)<.28)
			prev=pt
			pulls+=1

# The whole blank may rotate with the hand. Its own bend must be
# monotone, with no reverse kink or sudden fold at the last guide.
func check_arc(model):
	var start=model._spine[0]
	var axis=Vector2(start.z,start.w)
	var last=0.
	var top=model._spine[-1]
	var side=signf(axis.angle_to(Vector2(top.z,top.w)))
	for point in model._spine:
		var turn=side*axis.angle_to(Vector2(point.z,point.w))
		assert(turn>=last-.0001 and turn-last<.22)
		last=turn
	assert(model._curve.peak>.01 and last<deg_to_rad(33. if g.is_heavy() else 75.))
	max_turn=maxf(max_turn,last)

# Measure opposite sides of both inner lips in the exported mesh, so the
# check also catches stale guide metadata after rebaking the rod.
func check_wels_eyes(model):
	var eyes: Array = model._guides
	assert(eyes.size()==7 and eyes[-1][0]==model._span)
	assert(eyes[-1][0]-eyes[-2][0]>=350.)
	var mesh: Array = model._blank.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = mesh[Mesh.ARRAY_TEX_UV]
	var centers := []
	for eye in eyes:
		var low := Vector3.INF
		var high := -Vector3.INF
		for i in vertices.size():
			var v := vertices[i]
			if absf(absf(v.x-eye[0])-3.)>.01: continue
			if absf(Vector2(v.y-eye[1],v.z).length()-(eye[2]-3.5))>.01: continue
			assert(uvs[i].y==(5. if eye==eyes[-1] else 0.))
			low=low.min(v)
			high=high.max(v)
		assert(low.is_finite() and high.is_finite())
		var center := (low+high)*.5
		assert(center.distance_to(Vector3(eye[0],eye[1],0))<.01)
		assert(center.y>0. and absf(center.y+center.x/60.-70.)<.01)
		centers.append(center)
	for angle in [0.,.64,1.42,2.25]:
		model.pose(Vector2(1080,1920),Vector2(700,1600),Vector2(530,465),angle,.18,-2.11)
		var path=model.line_path()
		for i in centers.size():
			var c: Vector3 = centers[i]
			assert(model.project(c.x,c.y,c.z).distance_to(path[i+1])<.01)
		assert(model.tip().distance_to(path[-1])<.01)
	print("WELS EYES PASS 7 bores, 4 bends, line through tip")
