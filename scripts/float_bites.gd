extends RefCounted

const Bottom := preload("res://scripts/feeder_water.gd")
const Catalog := preload("res://scripts/fish_catalog.gd")
const Gear := preload("res://scripts/tackle.gd")
const Bed := preload("res://scripts/fishing_depth.gd")
const INTERVAL := 8.
const MISSED_BAIT_CHANCE := .30
const RELEASE_TAIL := .16
const MAX_CHANCE := 85.
# Relative game chances per interval, not survey statistics. Species without
# a float presentation use their own method tables.
const SPECIES := {
	"crucian": {"bait":{"worm":26,"maggot":18,"dough":30,"corn":19}, "hooks":["hook12","hook16","hook10"], "grams":[75,1250]},
	"bleak": {"bait":{"maggot":64,"bread":32,"dough":30}, "hooks":["hook16"], "grams":[12,65]},
	"roach": {"bait":{"worm":12,"maggot":32,"bread":30,"dough":22,"corn":11}, "hooks":["hook16","hook12"], "grams":[55,530]},
	"perch": {"bait":{"worm":32,"maggot":14}, "hooks":["hook12","hook10","hook8","hook16"], "grams":[80,950]},
	"bream": {"bait":{"worm":25,"maggot":23,"dough":14,"corn":22}, "hooks":["hook12","hook10","hook16"], "grams":[240,2200]},
	"carp": {"bait":{"worm":8,"maggot":4,"dough":18,"corn":26}, "hooks":["hook8","hook10","hook12","hook6"], "grams":[550,3500]},
	"tench": {"bait":{"worm":25,"maggot":21,"dough":9,"corn":24}, "hooks":["hook12","hook10","hook8"], "grams":[290,1900]},
	"eel": {"bait":{"worm":19}, "hooks":["hook8","hook10"], "grams":[220,1350]},
	"bullhead": {"bait":{"worm":34,"maggot":12}, "hooks":["hook10","hook12","hook8"], "grams":[55,650]},
	"trout": {"bait":{"worm":23,"maggot":14}, "hooks":["hook10","hook12","hook8","hook16"], "grams":[150,1250]},
	"grayling": {"bait":{"worm":15,"maggot":30}, "hooks":["hook16","hook12"], "grams":[100,700]},
	"chub": {"bait":{"worm":18,"maggot":13,"dough":12,"corn":9}, "hooks":["hook10","hook8","hook12","hook16"], "grams":[210,1800]},
	"barbel": {"bait":{"worm":19,"maggot":10,"dough":5,"corn":15}, "hooks":["hook8","hook10","hook12"], "grams":[400,2700]},
	"nase": {"bait":{"worm":20,"maggot":26,"dough":7}, "hooks":["hook12","hook10","hook16"], "grams":[140,900]},
}
const HOOK_FACTORS := [1., .8, .48, .32]

var rng := RandomNumberGenerator.new()
var species := ""
var elapsed := 0.
var remaining := 0.
var window := 0.
var drop_back := false
var bottom_bite := false
var bait_taken := false
const FEED_SECONDS := 90.
const WHITE_FISH := ["carp","bream","crucian","tench","roach","bleak","barbel","chub","nase"]
const FEED_RADIUS := 5
const SPOOK_SECONDS := 18.
const CLEAR_G_PER_SECOND := 6.
const FULL_AT_G := 540.
const HEAVY_FISH := ["carp","bream","tench","barbel"]
enum School { GATHERING, FEEDING, FADING, FULL, STARTLED }
const BREAD_LIMIT_G := {"bleak": 45, "roach": 220}
var _weight_curve := 1.7
var _weight_limit := 0

class FeedSpot:
	var mix: String
	var metres: int
	var remaining := FEED_SECONDS
	var concentration := 1.
	# Age of the shoal is independent of the last cloud of fresh particles.
	var school_age := 0.
	var uneaten_g := 0.
	var alarm := 0.

	func age(delta: float) -> void:
		remaining -= delta
		school_age += maxf(0.,delta-alarm)
		alarm = maxf(0.,alarm-delta)
		uneaten_g = maxf(0.,uneaten_g-CLEAR_G_PER_SECOND*delta)

	func maturity() -> float:
		return smoothstep(8.,42.,school_age)

	func fullness() -> float:
		# Three hand-thrown balls or repeated modest cage loads are safe.
		return smoothstep(505.,680.,uneaten_g)

	func disturbance() -> float:
		return maxf(.88*smoothstep(0.,6.,alarm),.76*fullness())

	func stage() -> School:
		if alarm > 0.: return School.STARTLED
		if uneaten_g > FULL_AT_G: return School.FULL
		if remaining < 20.: return School.FADING
		return School.FEEDING if maturity() >= .5 else School.GATHERING

	# A warning counts down to recovery. For a healthy spot, display
	# how long the feed will last instead.
	func seconds_left() -> int:
		if alarm > 0.: return ceili(minf(remaining,alarm))
		if uneaten_g > FULL_AT_G:
			return ceili(minf(remaining,(uneaten_g-FULL_AT_G)/CLEAR_G_PER_SECOND))
		return ceili(remaining)

	func activity() -> float:
		return concentration*smoothstep(4.,16.,school_age)*smoothstep(0.,18.,remaining)*(1.-disturbance())

	func _init(id: String, distance: int) -> void:
		mix = id
		metres = distance

	func strength(distance: int) -> float:
		var offset := absi(distance-metres)
		if offset > FEED_RADIUS: return 0.
		# Casts use whole metres. Both endpoints still receive a small bonus.
		return concentration * (1.-.8*smoothstep(0.,FEED_RADIUS,offset)) * smoothstep(0.,25.,remaining)


var spots: Array[FeedSpot] = []


func feed(id: String, distance: int, grams := 167) -> void:
	if id not in Gear.MIXES or grams <= 0: return
	var fresh := FeedSpot.new(id,distance)
	# A compact charge beside the hook is effective in small portions.
	# Switching mix or missing the mark by a metre doesn't reset the school.
	fresh.concentration = minf(1.,sqrt(grams/75.))
	var previous: FeedSpot
	for spot in spots:
		var offset := absi(spot.metres-distance)
		if offset <= 2:
			fresh.school_age = maxf(fresh.school_age,spot.school_age)
			fresh.uneaten_g = maxf(fresh.uneaten_g,spot.uneaten_g)
			fresh.alarm = maxf(fresh.alarm,spot.alarm)
		if offset == 0 and spot.mix == id:
			fresh.concentration = minf(1.,fresh.concentration + spot.strength(distance)*.72)
			previous = spot
	fresh.uneaten_g += grams
	if previous: spots.erase(previous)
	spots.append(fresh)


func scatter(distance: int) -> void:
	for spot in spots:
		if spot.strength(distance) > 0.: spot.alarm = SPOOK_SECONDS


func age_spots(delta: float) -> void:
	for i in range(spots.size()-1,-1,-1):
		spots[i].age(delta)
		if spots[i].remaining <= 0.: spots.remove_at(i)


func active_spot(distance: int) -> FeedSpot:
	if spots.is_empty(): return null
	var best := spots.back() as FeedSpot
	for spot in spots:
		if spot.strength(distance) > best.strength(distance): best = spot
	return best


func feed_strength(distance: int) -> float:
	var spot := active_spot(distance)
	return spot.strength(distance) if spot else 0.


static func _attraction(id: String, mix: String, gap: int) -> float:
	if id not in WHITE_FISH: return 0.
	match mix:
		"feed_all": return .60
		"feed_bream": return 1.65 if id == "bream" else .36
		"feed_carp":
			# Heavier grains hold tight to the bed.
			return (2.1 if id == "carp" else .32) * (1.-smoothstep(2.,9.,gap))
	return 0.



# x is perpendicular distance from the bank, bed and gap are decimetres.
# A peak on a shelf should not repeat at every other spot of equal depth.
static func _habitat(id: String, x: float, bed: int, slope: int, night: bool) -> float:
	var edge := smoothstep(2.,9.,absf(slope))
	match id:
		"bleak":
			return .48 + .52 * smoothstep(5.,12.,bed)
		"roach":
			return 1. - .80 * smoothstep(22.,44.,bed)
		"perch":
			return .62 + .38 * maxf(edge, 1.-smoothstep(12.,25.,bed))
		"crucian":
			# Quiet bank shelves, away from the steep sides of the channel.
			return smoothstep(5.,10.,bed) * (1.-smoothstep(20.,30.,bed)) * (1.-smoothstep(11.,18.,x)) * (1.-.75*edge)
		"carp":
			# The Dnipro has a shallow bar at 10 m, a hole at 17 m and
			# a feeding shelf just beyond its far lip. Bank visits are rare.
			if bed < 15: return 0.
			var shelf := smoothstep(17.,22.,x) * (1.-smoothstep(37.,46.,bed))
			return .012 + .08*smoothstep(9.,14.,x) + .80*shelf
		"bream":
			var depth := smoothstep(12.,32.,bed)
			return depth * (.54 + .46*edge)
		"tench":
			return smoothstep(5.,11.,bed) * (1.-smoothstep(22.,33.,bed))
		"bullhead":
			# Shallow inshore shelf at Svitiaz, up to its first drop.
			return (.64+.36*smoothstep(6.,12.,bed)) * (1.-smoothstep(18.,22.,x))
		"eel":
			return smoothstep(8. if night else 18., 23. if night else 35., bed)
		"chub":
			return .95 if x < 7. or edge > .2 else .53
		"trout":
			return (.46+.54*edge) * smoothstep(6.,14.,bed)
		"grayling":
			# Deeper run downstream of the Tisza riffle at x=11.
			return (.35+.65*smoothstep(10.,15.,x)) * smoothstep(6.,15.,bed)
		"barbel":
			return smoothstep(9.,20.,bed) * (.28+.72*smoothstep(8.,15.,x))
		"nase":
			return 1.-.86*smoothstep(12.,22.,bed)
	return 0.


# Relative position separates surface swimmers from drifters even on a
# shallow bar. Bottom feeders instead respond to clearance in decimetres.
static func _layer(id: String, depth: int, gap: int) -> float:
	var level := float(depth) / (depth + gap)
	var off_bed := smoothstep(0.,3.,gap)
	match id:
		"bleak":
			return (1.-smoothstep(5.,12.,depth)) * (1.-smoothstep(.45,.84,level))
		"roach":
			return smoothstep(.16,.55,level) * (.8+.2*smoothstep(3.,7.,depth))
		"crucian":
			return (1.-smoothstep(1.,6.,gap)) * smoothstep(.46,.82,level)
		"bream":
			return (1.-smoothstep(1.,7.,gap)) * smoothstep(.55,.88,level)
		"carp":
			return 1.-smoothstep(0.,4.,gap)
		"tench":
			return (1.-smoothstep(1.,5.,gap)) * smoothstep(.5,.8,level)
		"eel":
			return 1.-smoothstep(0.,3.,gap)
		"bullhead":
			return 1.-smoothstep(1.,5.,gap)
		"barbel":
			return 1.-smoothstep(1.,4.,gap)
		"perch":
			return smoothstep(.19,.62,level) * (1.-.32*smoothstep(.86,1.,level))
		"chub":
			return (.36+.64*smoothstep(.1,.55,level)) * (1.-.48*smoothstep(.78,1.,level))
		"trout":
			return (.46+.54*smoothstep(.14,.55,level)) * (1.-.92*smoothstep(.76,1.,level))
		"grayling":
			return off_bed * (.18+.82*smoothstep(.13,.43,level)) * (1.-smoothstep(.58,.93,level))
		"nase":
			return off_bed * smoothstep(.28,.64,level) * (1.-smoothstep(.76,1.,level))
	return 0.


# Relative activity at night, except for the two nocturnal species below.
const NIGHT := {"bleak":.08,"roach":.58,"crucian":.74,"carp":.95,"bream":1.,
	"tench":.82,"perch":.17,"chub":.56,"trout":.47,"grayling":.15,"nase":.72,"barbel":1.}


static func chances(water: String, gear: Gear, distance: int, night: bool, feeds: Array[FeedSpot] = []) -> Dictionary:
	var result := {}
	if water not in Catalog.WATERS or not gear.ready_to_fish(): return result
	if distance < Bed.MIN_RANGE or distance > mini(gear.reach_m(),Bed.max_cast(water)): return result
	if gear.is_feeder():
		result = Bottom.base_chances(water,gear,distance,night)
		return _apply_feed(result,feeds,distance,0)
	if gear.depth_dm < Gear.MIN_DEPTH or gear.depth_dm > Gear.depth_limit(gear.equipped.rod): return result
	if gear.bait_id == "corn" and gear.equipped.hook == "hook16": return result
	var bottom := Bed.bottom(water, distance)
	var slack := Bed.slack_fraction(gear.depth_dm,bottom)
	if slack >= 1. or bottom < Bed.MIN_WATER: return result
	var depth := mini(gear.depth_dm,bottom)
	var gap := bottom - depth
	var x := Bed.across(water,distance)
	var slope := Bed.bottom(water,distance+1) - Bed.bottom(water,distance-1)
	for id in Catalog.WATERS[water]:
		if not SPECIES.has(id): continue
		var fish: Dictionary = SPECIES[id]
		var rank: int = fish.hooks.find(gear.equipped.hook)
		if rank < 0: continue
		var p: float = fish.bait.get(gear.bait_id,0) * HOOK_FACTORS[rank]
		if p <= 0.: continue
		p *= _habitat(id,x,bottom,slope,night)
		p *= _layer(id,depth,gap)
		if id == "carp" and gear.equipped.rod == "whip": p *= .45
		if id == "bullhead":
			if not night: p *= .30
		elif id == "eel":
			if not night: p *= .12
		elif night:
			p *= NIGHT[id]
		if id == "bleak":
			if gear.equipped.float != "stick": p *= .7
			if gear.equipped.line != "mono14": p *= .8
		if p > 0.: result[id] = p
	_apply_feed(result,feeds,distance,gap)
	for id in result: result[id] *= 1.-slack
	return result


static func _apply_feed(result: Dictionary, feeds: Array[FeedSpot], distance: int, gap: int) -> Dictionary:
	# Cap unfed odds first. Only the extra chance may use the remaining
	# headroom, so perch, wels and other non-targets never change at the cap.
	var total := 0.
	for id in result: total += result[id]
	if total >= MAX_CHANCE:
		for id in result: result[id] *= MAX_CHANCE / total
		total = MAX_CHANCE
	if feeds.is_empty(): return result
	var disturbance := 0.
	for spot in feeds:
		var proximity := 1.-smoothstep(2.,FEED_RADIUS+1.,absf(spot.metres-distance))
		disturbance = maxf(disturbance,spot.disturbance()*proximity)
	var extra := {}
	var added := 0.
	for id in result:
		if id not in WHITE_FISH: continue
		var bonus := 0.
		for spot in feeds:
			var arriving := spot.maturity()
			var school := lerpf(1.38,.80,arriving)
			if id in HEAVY_FISH: school = lerpf(.46,1.42,arriving)
			bonus = maxf(bonus,spot.strength(distance)*_attraction(id,spot.mix,gap)*school)
		if bonus <= 0.: continue
		# Scattering and excess food can reduce even the baseline bite
		# rate. Perch, wels and other non-targets keep their exact odds.
		total -= result[id]*disturbance
		result[id] *= 1.-disturbance
		extra[id] = bonus * result[id]*(1.-disturbance)
		added += extra[id]
	if added > 0.:
		var factor := minf(1.,(MAX_CHANCE-total)/added)
		for id in extra: result[id] += extra[id] * factor
	return result


func _size_curve(id: String, distance: int, gap: int) -> float:
	# A fresh cloud mostly draws small fish. Snapshot the distribution on
	# the take so topping up during the strike window cannot change the fish.
	var best := 0.
	var curve := 1.7
	for spot in spots:
		var power := spot.strength(distance)*_attraction(id,spot.mix,gap)
		if power <= best: continue
		best = power
		var amount := spot.strength(distance)*(1.-spot.disturbance())
		curve = lerpf(1.7,lerpf(2.55,1.12,spot.maturity()),amount)
	return curve


func reset() -> void:
	_weight_curve = 1.7
	_weight_limit = 0
	bait_taken = false
	species = ""
	remaining = rng.randf_range(4., INTERVAL)
	elapsed = 0.


func update(delta: float, water: String, distance: int) -> void:
	if bait_taken: return
	if not species.is_empty():
		var end := window - RELEASE_TAIL
		var before := elapsed
		elapsed += delta
		# Roll once when the strike opportunity closes, including on a slow frame.
		if before < end and elapsed >= end and rng.randf() < MISSED_BAIT_CHANCE:
			species = ""
			bait_taken = true
			return
		if elapsed >= window: species = ""
	remaining -= delta
	if remaining > 0.: return
	remaining += INTERVAL
	var odds := chances(water, Loc.tackle, distance, Loc.is_night(),spots)
	var roll := rng.randf() * 100.
	for id in odds:
		roll -= odds[id]
		if roll < 0.:
			species = id
			elapsed = 0.
			bottom_bite = Loc.tackle.is_feeder()
			var gap := 0 if bottom_bite else maxi(0,Bed.bottom(water,distance)-Loc.tackle.depth_dm)
			_weight_curve = _size_curve(id,distance,gap)
			_weight_limit = BREAD_LIMIT_G[id] if Loc.tackle.bait_id == Gear.BREAD else 0
			drop_back = bottom_bite and rng.randf() < (.42 if id in ["bream","roach"] else .15)
			window = (3.15 if id=="catfish" else 2.75) if bottom_bite else (1.75 if id == "bleak" else 2.45)
			break


func hooked() -> bool:
	return not species.is_empty() and elapsed >= (.48 if bottom_bite else .22) and elapsed < window - RELEASE_TAIL


func dip() -> float:
	if species.is_empty(): return 0.
	var tug := smoothstep(.20,.49,elapsed) * smoothstep(0.,.32,window-elapsed)
	return .28 * sin(PI * clampf(elapsed/.23,0.,1.)) + tug * (.89+.10*sin(15.*elapsed))


func tip_tug() -> float:
	if species.is_empty(): return 0.
	# Two small knocks followed by either a sustained pull or a slack line.
	var knocks := .29*sin(elapsed*31.)*smoothstep(0.,.08,elapsed)*(1.-smoothstep(.31,.53,elapsed))
	var hold := smoothstep(.36,.73,elapsed)*smoothstep(0.,.38,window-elapsed)
	var pull := .89+.11*sin(13.*elapsed)+.08*sin(21.*elapsed)
	return knocks + hold * (-.68 if drop_back else pull)


func weight(heavy := false) -> int:
	var bounds: Array = Bottom.SPECIES[species].grams if bottom_bite else SPECIES[species].grams
	if bottom_bite and heavy and species=="catfish": bounds = Bottom.TROPHY_WELS
	var upper: int = _weight_limit if _weight_limit else bounds[1]
	return roundi(lerpf(bounds[0],upper,pow(rng.randf(),_weight_curve)))
