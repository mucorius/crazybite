# Isolated groundbait and catch-distribution tests.
extends SceneTree

const Gear := preload("res://scripts/tackle.gd")
const Bed := preload("res://scripts/fishing_depth.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var model = load("res://scripts/float_bites.gd")
	var gear = root.get_node("Loc").tackle
	for item in Gear.ITEMS: gear.add_item(item)
	for id in ["bolo","reel1000","mono14","stick","hook12"]: assert(gear.equip(id))
	assert(gear.select_bait("worm"))
	gear.depth_dm = Bed.bottom("dnipro",22)
	for method in ["float","bottom"]:
		if method=="bottom":
			gear.switch_method(true)
			for id in ["feeder","reel5000","pe12","leader10","cage50"]: assert(gear.equip(id))
			assert(gear.select_bait("worm"))
		var session = model.new()
		var base = model.chances("dnipro",gear,22,false)
		var grams = gear.dose() if method=="bottom" else 167
		session.feed("feed_bream",22,grams)
		var first = model.chances("dnipro",gear,22,false,session.spots)
		var fresh = session._size_curve("bream",22,0)
		assert(first.roach>base.roach and first.bream>base.bream)
		assert(session.active_spot(22).stage()==model.School.GATHERING)
		session.age_spots(44.)
		var settled = model.chances("dnipro",gear,22,false,session.spots)
		assert(session.active_spot(22).stage()==model.School.FEEDING)
		assert(settled.bream>first.bream and settled.roach<first.roach)
		assert(settled.perch==base.perch and session._size_curve("perch",22,0)==1.7)
		var mature = session._size_curve("bream",22,0)
		assert(mature<1.7 and fresh>1.7)
		session.age_spots(28.)
		assert(session.active_spot(22).stage()==model.School.FADING)
		session.feed("feed_bream",22,grams)
		assert(session.spots.size()==1 and session.active_spot(22).remaining==90.)
		assert(session.active_spot(22).stage()==model.School.FEEDING)
		# A real bite uses the bottom location and freezes its weight curve.
		session.rng.seed = 2144
		for i in 200:
			session.reset()
			session.update(8., "dnipro",22)
			if session.species=="bream": break
		assert(session.species=="bream" and session.bottom_bite==(method=="bottom"))
		var curve = session._weight_curve
		assert(curve==session._size_curve("bream",22,0))
		session.scatter(22)
		assert(session._weight_curve==curve)
		var bounds = model.Bottom.SPECIES.bream.grams if method=="bottom" else model.SPECIES.bream.grams
		var rng := RandomNumberGenerator.new()
		rng.state = session.rng.state
		var avg_new := 0.
		var avg_late := 0.
		for i in 4000:
			var sample = session.weight()
			assert(sample>=bounds[0] and sample<=bounds[1])
			avg_new += lerpf(bounds[0],bounds[1],pow(rng.randf(),fresh))
			avg_late += sample
		assert(avg_late>1.23*avg_new)
		print(method," 4000 bream, mean fresh/held g ",roundi(avg_new/4000.),"/",roundi(avg_late/4000.))
		session.feed("feed_all",23,grams)
		assert(session.active_spot(23).stage()==model.School.STARTLED)
		assert(session.active_spot(23).seconds_left()==18)
		var scared = model.chances("dnipro",gear,22,false,session.spots)
		assert(scared.bream<base.bream and scared.perch==base.perch)
		session.age_spots(model.SPOOK_SECONDS)
		assert(model.chances("dnipro",gear,22,false,session.spots).bream>=settled.bream)
		session.reset()
		assert(session._weight_curve==1.7)
		for i in 6:
			session.feed("feed_all" if i%2 else "feed_bream",22+i%2,167)
			session.age_spots(2.4)
		var too_much = model.chances("dnipro",gear,22,false,session.spots)
		assert(too_much.bream<base.bream and too_much.perch==base.perch)
		assert(session.active_spot(22).stage()==model.School.FULL)
		assert(session.active_spot(22).seconds_left()<90)
		session.feed("feed_bream",12)
		session.scatter(22)
		assert(session.active_spot(12).stage()==model.School.GATHERING)
		session.age_spots(90.)
		assert(session.spots.is_empty() and model.chances("dnipro",gear,22,false,session.spots)==base)
		if method=="bottom":
			for i in 35:
				session.feed("feed_bream",22,gear.dose())
				session.age_spots(12.)
			assert(session.active_spot(22).stage()==model.School.FEEDING)
	# At the cap a scatter still works. It never gives the spare odds to predators.
	var test = model.new()
	test.feed("feed_bream",22)
	test.scatter(22)
	var odds = model._apply_feed({"perch":50.,"bream":50.},test.spots,22,0)
	assert(odds.perch==42.5 and odds.bream<10.)
	print("FEEDING PASS  maturity, weight, top-ups, recovery, predators, both presentations")
	quit()
