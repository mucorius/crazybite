# Run with godot --headless --script tools/check_fish_runs.gd
extends SceneTree

const Fight := preload("res://scripts/line_fight.gd")
const Runs := preload("res://scripts/fish_runs.gd")
const Gear := preload("res://scripts/tackle.gd")
const Bottom := preload("res://scripts/feeder_water.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var g := Gear.new()
	for id in Gear.ITEMS: g.add_item(id)
	for id in ["bolo","reel1000","mono14","stick","hook16"]: assert(g.equip(id))
	var bites = load("res://scripts/float_bites.gd")
	var leaps := 0
	var count := 0
	for id in Runs.RHYTHM:
		assert(id in bites.SPECIES or id in Bottom.SPECIES)
		for fish in 24:
			var ref := Fight.new(id,540,24.,g,fish)
			var slow := Fight.new(id,540,24.,g,fish)
			var fast := Fight.new(id,540,24.,g,fish)
			var probe := Fight.new(id,540,24.,g,fish+1)
			var difference := 0.
			for fight in [ref,slow,fast,probe]: fight.pull = .48
			for i in 72:
				for step in 5: ref.advance(1./60.)
				for step in 2: slow.advance(1./24.)
				for step in 10: fast.advance(1./120.)
				for step in 5: probe.advance(1./60.)
				difference += absf(ref.sway-probe.sway)+absf(ref.tension-probe.tension)
				assert(absf(ref.sway) <= 1. and ref.tension >= 0.)
				assert(ref.state==Fight.State.ACTIVE and ref.hooked_at==24)
				if id == "catfish": assert(ref.runs.purchase <= 1.)
				if id == "tench" and i>0: assert(ref.sway*ref.runs._side > 0.)
				if ref.runs.surface_time>=0.: assert(id=="trout")
			if ref.runs.surface_time>=0.: leaps += 1
			assert(difference>.1)
			for other in [slow, fast]:
				assert(absf(other.distance-ref.distance)<.055)
				assert(absf(other.tension-ref.tension)<.065)
				assert(absf(other.sway-ref.sway)<.15)
			count += 1
	for id in bites.SPECIES: assert(Runs.RHYTHM.has(id))
	for id in Bottom.SPECIES: assert(Runs.RHYTHM.has(id))
	assert(leaps>0 and leaps<24)
	for fish in 40:
		var sprint := Runs.new("carp",24.,fish)
		var bream := Runs.new("bream",10.,fish)
		for i in 120:
			sprint.advance(1./60.,2.8,.22)
			bream.advance(1./60.,4.,.37)
			if i==36:
				assert(sprint.pressure>.68 and sprint._last_run)
				assert(sprint.surface_time>0. and sprint.surface_side==sprint._heading)
				assert(bream.pressure<.34 and bream.surface_time>0.)
		assert(not sprint._last_run)
		sprint.advance(.015,9.,.22)
		sprint.advance(.015,3.,.22)
		assert(not sprint._last_run and sprint.surface_time>Runs.CARP_TIME)
		var hold := Fight.new("carp",2500,15.,g,fish)
		var hard := Fight.new("carp",2500,15.,g,fish)
		hard.pull = 1.
		for i in 180:
			hold.advance(1./60.)
			hard.advance(1./60.)
		assert(hold.state==Fight.State.ACTIVE and hold.distance>15.)
		assert(hard.state==Fight.State.BROKEN)
	print("RUNS PASS  ",count," individual fights at 24/60/120 FPS. Trout leaps ",leaps,"/24. Reserve, fatigue and brake verified.")
	quit()
