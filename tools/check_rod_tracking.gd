# Run with a fresh XDG_DATA_HOME under /tmp, as in check_feeder_play.gd.
extends "res://tools/check_feeder_play.gd"

const RIGS := [
	["whip","mono14","stick","hook12"],
	["bolo","reel1000","mono14","stick","hook12"],
	["feeder","reel5000","pe12","leader10","cage50"],
	["wels","reel10000","pe40","leader_wels","lead150"],
]

func eye() -> Vector2:
	return rig.feeder.model.tip() if g.is_feeder() else rig._tip_eye()

func grip() -> Vector2:
	if g.is_feeder(): return rig.feeder.model.project(376.)
	return rig._model._center(.18)


func settle(sway: float, fps: int) -> float:
	rig.fight.sway=sway
	for i in fps:
		rig._update_pose(1./fps)
	return eye().x

# Keep each rendered strip facing forward through the entire bend.
func check_sections():
	var mesh=rig._model
	for i in range(130,mesh.SEGMENTS):
		var a=mesh._points[2*i]
		var b=mesh._points[2*i+1]
		var c=mesh._points[2*i+3]
		var d=mesh._points[2*i+2]
		assert((b-a).cross(c-a)>0. and (c-a).cross(d-a)>0.)


# Measure the visible curve, including the rigid tip-top, independently
# of the aim and translation of the handle.
func curve():
	return rig.feeder.model._curve if g.is_feeder() else rig._model._curve


func arc_turn() -> float:
	var frames=curve().spine
	var first=frames[0]
	var axis=Vector2(first.z,first.w)
	var last=frames[-1]
	var signed_turn=axis.angle_to(Vector2(last.z,last.w))
	var previous=0.
	var middle=0.
	var upper=0.
	for i in range(1,frames.size()):
		var frame=frames[i]
		var point=Vector2(frame.x,frame.y)
		var prev=frames[i-1]
		var segment=point-Vector2(prev.x,prev.y)
		assert(segment.length()>1. and axis.dot(segment)>0.)
		var angle=axis.angle_to(Vector2(frame.z,frame.w))*signf(signed_turn)
		assert(angle>=previous-.0002, "S bend at section %d"%i)
		assert(angle-previous<.24, "kink at section %d"%i)
		previous=angle
		if i==24: middle=angle
		if i==35: upper=angle
	assert(previous<deg_to_rad(33. if g.is_heavy() else 76.))
	if previous>.02:
		assert(middle<previous*.19)
		assert(upper<previous*(.30 if g.is_feeder() and not g.is_heavy() else .56))
	return signed_turn


func check_side(side: float):
	# A translated handle alone must not count as following the fish.
	var angle=arc_turn()
	assert(side*angle>.005, "bend away from line")
	assert(side*(rig._bob.x-eye().x)>0., "eye passed the water entry")


# Check the angle the player actually sees. A large turn in depth alone
# used to leave the whip almost straight when the fish was directly ahead.
func check_whip():
	rig.extent = Vector2(1080,2340)
	rig.water = "svitiaz"
	rig.distance_m = 7
	rig.phase = rig.Phase.FIGHTING
	rig._age = 2.
	rig._t = 1.
	var turns := []
	for sample in [[50,.20],[350,.38],[1000,.64]]:
		rig.fight = rig.Fight.new("crucian",sample[0],7.,g,4)
		rig.fight.tension = sample[1]
		settle(0.,60)
		turns.append(rad_to_deg(absf(arc_turn())))
		check_sections()
	assert(turns[0] < 12. and turns[1] > 20. and turns[2] > 44.)
	assert(turns[2] > turns[1] + 15.)
	rig.fight.slack = 1.
	settle(0.,60)
	assert(rad_to_deg(absf(arc_turn())) < 8.)
	print("WHIP PASS  50 / 350 / 1000 g, visible turns ", turns)


func check_weights(dist):
	rig.phase=rig.Phase.FIGHTING
	rig._age=2.
	var capacity=g.ITEMS[g.equipped.rod].load*1000.
	for side in [-1.,0.,1.]:
		var last_y=0.
		var last_angle=0.
		for fraction in [.02,.18,.50,1.]:
			rig.fight=rig.Fight.new("catfish" if g.is_heavy() else "bream",roundi(capacity*fraction),dist,g)
			rig.fight.tension=.78
			settle(side,30)
			arc_turn()
			var angle=curve().peak
			assert(angle>last_angle+.0001 and eye().y>last_y+1.)
			assert(eye().y<rig._bob.y)
			last_y=eye().y
			last_angle=angle
		rig.fight.slack=1.
		settle(side,30)
		assert(curve().peak<last_angle and eye().y<last_y)
		rig.fight.slack=0.
		rig.fight.tension=1.35
		for i in 60:
			rig.fight.sway=cos(i*.22)
			rig._update_pose(1./60.)
			arc_turn()
			if not g.is_feeder(): check_sections()


func check_quivers():
	var original=g.tip
	var turns=[]
	rig.water="dnipro"
	rig.extent=Vector2(1080,1920)
	rig.distance_m=21
	for index in 3:
		g.tip=index
		rig.phase=rig.Phase.HELD
		rig.fight=null
		rig.configure()
		rig.feeder.before_cast(rig.water,21)
		rig.phase=rig.Phase.FIGHTING
		rig._age=2.
		rig.fight=rig.Fight.new("bream",1500,21,g)
		rig.fight.tension=.78
		settle(0.,60)
		arc_turn()
		turns.append(rad_to_deg(curve().peak))
	assert(turns[0]>turns[1]+3. and turns[1]>turns[2]+3.)
	print("QUIVER PASS 1.5 / 2 / 3 oz, bend angles ",turns)
	g.tip=original


func _run():
	loc=root.get_node("Loc")
	sound=root.get_node("Soundscape")
	sound._paused=true
	g=loc.tackle
	for id in g.ITEMS: g.add_item(id)
	rig=load("res://scripts/float_rig.gd").new()
	root.add_child(rig)
	assert(rig._view.get_index() < rig._model.get_index())
	assert(rig._model.get_index() < rig._lens.get_index())
	rig.set_process(false)
	var cases=0
	for kit in RIGS:
		g.switch_method(kit[0] in ["feeder","wels"])
		for id in kit: assert(g.equip(id))
		if kit[0]=="feeder": check_quivers()
		rig.phase=rig.Phase.HELD
		rig.fight=null
		rig.configure()
		if kit[0] == "whip": check_whip()
		if not g.is_feeder():
			var fractions=rig._model._fractions
			for i in fractions.size()-1: assert(fractions[i]<fractions[i+1])
		for water in ["svitiaz","dnipro","tisza"]:
			rig.water=water
			for dist in [2,mini(g.reach_m(),rig.Bed.max_cast(water))]:
				rig.distance_m=dist
				if g.is_feeder(): rig.feeder.before_cast(water,dist)
				for display in [Vector2(1080,1920),Vector2(1080,2400),Vector2(1440,1920)]:
					rig.extent=display
					check_weights(dist)
					var reference=0.
					for fps in [30,60,120]:
						rig.phase=rig.Phase.FIGHTING
						rig._age=2.
						rig.fight=rig.Fight.new("bream",1500,dist,g)
						rig.fight.tension=.78
						var left=settle(-1.,fps)
						check_side(-1.)
						if not g.is_feeder(): check_sections()
						var left_entry=rig._bob.x
						var left_grip=grip()
						var middle=settle(0.,fps)
						if kit[0] == "whip":
							# At half the pole rating, a taut line should make a
							# pronounced arc while the grip remains straight.
							assert(curve().peak > deg_to_rad(42.))
							var shaft = rig._model._center(.32) - rig._base
							assert(absf(shaft.angle_to(curve()._axis)) < .001)
							assert(rig._base.x-middle > .055*display.x and rig._base.x-middle < .15*display.x)
						var right=settle(1.,fps)
						check_side(1.)
						if not g.is_feeder(): check_sections()
						var travel=grip().x-left_grip.x
						assert(travel>.01*display.x and travel<(right-left)*.45)
						assert(left<middle and middle<right)
						assert(right-left>.095*display.x and right-left<rig._bob.x-left_entry)
						rig.fight.sway=-1.
						rig._update_pose(1./fps)
						assert(eye().x>middle and eye().x<right)
						if fps==30: reference=right-left
						else: assert(absf(right-left-reference)<.5)
						rig.fight.slack=1.
						var loose_left=settle(-1.,fps)
						var loose_right=settle(1.,fps)
						assert(absf(loose_right-loose_left)<(right-left)*.45)
						rig.fight.slack=0.
						settle(1.,fps)
						rig.fight.state=rig.Fight.State.BROKEN
						rig.phase=rig.Phase.RETRIEVING
						for i in roundi(.3*fps):
							rig._age=float(i)/fps
							rig._update_pose(1./fps)
						assert(absf(rig.fight._side_deflection)<.001 and eye().is_finite())
						cases+=1
	print("TRACKING PASS ",cases," cases on whip, bolo, feeder and Wels at 30/60/120 fps")
	await drain_audio()
	quit()
