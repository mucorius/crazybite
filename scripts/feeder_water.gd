extends RefCounted

# A distinct bottom presentation. Values are game weights per 8-second
# interval before terrain, leader, current, feeding and time of day.
const Gear := preload("res://scripts/tackle.gd")
const Bed := preload("res://scripts/fishing_depth.gd")
const Catalog := preload("res://scripts/fish_catalog.gd")
const SPECIES := {
	"roach":{"bait":{"maggot":30,"worm":14,"bread":21,"dough":22,"corn":11}, "hooks":[12,10,8], "grams":[90,720]},
	"crucian":{"bait":{"maggot":16,"worm":22,"bread":18,"dough":27,"corn":19}, "hooks":[12,10,8,6], "grams":[100,1750]},
	"perch":{"bait":{"maggot":12,"worm":28}, "hooks":[10,8,12,6], "grams":[110,1150]},
	"bream":{"bait":{"maggot":25,"worm":26,"bread":10,"dough":13,"corn":22}, "hooks":[10,8,12,6], "grams":[340,3500]},
	"carp":{"bait":{"maggot":6,"worm":11,"bread":10,"dough":18,"corn":32}, "hooks":[6,4,8,2], "grams":[750,7400]},
	"tench":{"bait":{"maggot":22,"worm":25,"dough":9,"corn":22}, "hooks":[8,10,12,6], "grams":[310,2100]},
	"eel":{"bait":{"worm":24}, "hooks":[6,8,4,10], "grams":[300,2200]},
	"bullhead":{"bait":{"worm":30,"maggot":15}, "hooks":[10,12,8], "grams":[80,750]},
	"trout":{"bait":{"worm":15,"maggot":10}, "hooks":[10,8,12], "grams":[200,1450]},
	"chub":{"bait":{"worm":22,"maggot":13,"bread":16,"dough":8,"corn":10}, "hooks":[8,10,6,12], "grams":[230,2100]},
	"barbel":{"bait":{"worm":24,"maggot":11,"dough":6,"corn":20}, "hooks":[6,8,4,10], "grams":[550,3800]},
	"nase":{"bait":{"worm":14,"maggot":19,"bread":7,"dough":6}, "hooks":[12,10,8], "grams":[180,1050]},
	"catfish":{"bait":{"livebait":36,"worm":11}, "hooks":["2/0",2,"4/0","5/0"], "grams":[2300,14500]}
}
# A larger offering on a dedicated heavy link can interest larger wels.
const TROPHY_WELS := [4200,28000]
const RANK := [1.,.84,.55,.31]


# The Tisza cast crosses a run diagonally. Use the same one-metre profile
# as the chart for both entry and eventual resting position.
static func flow(water: String, distance: int) -> float:
	var x := Bed.across(water,distance)
	match water:
		"tisza":
			var stream := smoothstep(2.,11.,x) * (1.-smoothstep(43.,52.,x))
			return .23 + .66*stream - .27*(1.-smoothstep(0.,6.,absf(x-26.)))
		"dnipro":
			return .14 + .34*smoothstep(18.,58.,Bed.bottom(water,distance)) + .07*smoothstep(60.,90.,x)
	return 0.


static func drift(water: String, gear: Gear, distance: int) -> float:
	var terminal: Dictionary = Gear.ITEMS[gear.equipped.terminal]
	var drag: float = Gear.ITEMS[gear.equipped.line].diameter / 20.
	return clampf(flow(water,distance)*(.84+.2*drag)-terminal.grip,0.,1.)


static func resting_point(water: String, gear: Gear, distance: int) -> int:
	# Projection along the cast axis only. A light cage rolls toward the
	# angler until the line checks it. Grippers hold their original mark.
	return maxi(Bed.MIN_RANGE,distance-roundi(drift(water,gear,distance)*7.))


static func sink_seconds(water: String, gear: Gear, distance: int) -> float:
	var depth := Bed.bottom(water,distance)*.1
	var speed := 2.45 if gear.dose()==0 else 1.33 + .008*gear.cast_weight()
	return .52 + depth / speed + drift(water,gear,distance)*1.5


static func tip_scale(water: String, distance: int, tip: int) -> float:
	# A softer glass tip registers fine touches but loses contrast in fast water.
	var flow_load := flow(water,distance)
	var stiffness: float = Gear.TIPS[tip]
	return clampf(2.15/stiffness - smoothstep(.3,.85,flow_load)*maxf(0.,2.55-stiffness),.46,1.35)


static func _habitat(id: String, x: float, dm: int, edge: float, night: bool) -> float:
	var shelf := smoothstep(7.,15.,dm) * (1.-smoothstep(25.,42.,dm))
	match id:
		"catfish":
			# There are reachable holes at 17, 50–60 and 80–102 metres.
			return smoothstep(34.,61.,dm)*(.72+.28*edge)*(1. if night else .23)
		"carp":
			return smoothstep(10.,23.,x)*smoothstep(16.,28.,dm)*(1.-.91*smoothstep(42.,78.,dm))*(1.-.35*edge)
		"bream":
			return smoothstep(12.,32.,dm)*(.62+.38*edge)*(1.-.68*smoothstep(68.,120.,dm))
		"perch":
			return (.56+.44*edge)*(1.-.88*smoothstep(40.,87.,dm))*(.17 if night else 1.)
		"roach":
			return (.22+.78*shelf)*(1.-smoothstep(45.,80.,dm))*(.52 if night else 1.)
		"crucian":
			return shelf*(1.-smoothstep(8.,23.,x))*(1.-.6*edge)*(.8 if night else 1.)
		"tench": return shelf*(1.-smoothstep(12.,32.,x))
		"eel": return smoothstep(11.,37.,dm)*(.11 if not night else 1.)
		"bullhead": return (1.-smoothstep(15.,25.,x))*(1. if night else .26)
		"barbel": return smoothstep(10.,22.,dm)*(.63+.37*edge)
		"chub": return (.58+.42*edge)*(.51 if night else 1.)
		"trout": return (.36+.45*edge)*smoothstep(7.,17.,dm)*(.45 if night else 1.)
		"nase": return (1.-smoothstep(13.,25.,dm))*(.73 if night else 1.)
	return 0.


static func base_chances(water: String, gear: Gear, distance: int, night: bool) -> Dictionary:
	var result := {}
	if not gear.bait_fits(gear.bait_id): return result
	var dm := Bed.bottom(water,distance)
	if dm < Bed.MIN_WATER: return result
	var x := Bed.across(water,distance)
	var slope := absi(Bed.bottom(water,distance+2)-Bed.bottom(water,distance-2))
	var edge := smoothstep(2.,16.,slope)
	var link: Dictionary = Gear.ITEMS[gear.equipped.leader]
	var stable := 1.-.67*drift(water,gear,distance)
	for id in Catalog.WATERS[water]:
		if not SPECIES.has(id): continue
		var fish: Dictionary = SPECIES[id]
		var rank: int = fish.hooks.find(link.size)
		if rank < 0: continue
		var weight: float = fish.bait.get(gear.bait_id,0)
		if weight == 0.: continue
		# Wels hooklengths belong to another rod, not ranks 3 and 4 of Aero.
		# A wider gape suits larger live bait. With worms favour the smaller hook.
		var fit: float = 1. if gear.is_heavy() else RANK[rank]
		if gear.is_heavy() and link.size == "5/0":
			fit = lerpf(.90,1.14,smoothstep(25.,70.,gear.minnow_grams())) if gear.bait_id==Gear.LIVE else .74
		weight *= fit * _habitat(id,x,dm,edge,night) * stable
		if id == "catfish" and gear.dose()==0: weight *= 1.17
		if gear.is_heavy():
			weight *= .72+.28*smoothstep(42.,84.,dm)
		if weight > 0.: result[id] = weight
	return result
