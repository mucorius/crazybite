extends RefCounted

# Per-species balance: gold per kg, trophy threshold in grams, base XP.
# A small guaranteed payment keeps the first surface catches worthwhile.
const FISH := {
	"crucian":  [35, 1000, 11],
	"bleak":    [64, 55, 6],
	"roach":    [39, 450, 9],
	"perch":    [41, 800, 11],
	"bream":    [34, 1850, 15],
	"carp":     [48, 3000, 23],
	"tench":    [45, 1600, 17],
	"bullhead": [52, 550, 13],
	"eel":      [72, 1100, 23],
	"trout":    [56, 1050, 17],
	"grayling": [62, 600, 16],
	"chub":     [37, 1500, 14],
	"barbel":   [42, 2250, 20],
	"nase":     [38, 750, 12],
	"zander":   [54, 4500, 28],
	"pike":     [43, 5500, 28],
	"catfish":  [31, 12000, 35],
}
# A rare local colour morph, rolled once when the hook sets.
const SECRETS := {
	"dnipro": {"id":"roach","uk":"Золота плітка","en":"Golden roach","tint":Color(1.28,.92,.44)},
	"tisza": {"id":"trout","uk":"Блакитна форель","en":"Blue trout","tint":Color(.59,1.08,1.46)},
	"svitiaz": {"id":"bullhead","uk":"Бурштиновий сомик","en":"Amber bullhead","tint":Color(1.55,1.13,.53)},
}
const SECRET_CHANCE := .05
const START_GOLD := 200
const WATER_LEVELS := {"dnipro": 1, "svitiaz": 7, "tisza": 14}


static func trophy(id: String, grams: int) -> bool:
	return grams >= FISH[id][1]


static func sale_price(entry: Dictionary) -> int:
	var id: String = entry.species
	var value: float = entry.grams * FISH[id][0] / 1000.
	if trophy(id,entry.grams): value *= 1.5
	if entry.get("secret",false): value *= 3.
	return maxi(2,roundi(value))


static func catch_xp(id: String, grams: int, secret: bool, first: bool) -> int:
	var base := int(FISH[id][2]) + roundi(6. * mini(grams,FISH[id][1]) / FISH[id][1])
	if trophy(id,grams): base *= 2
	if secret: base *= 3
	return base + (15 if first else 0)


# Returning a fish pays the same on the bank or later from the keepnet.
# The one-off discovery reward is independent of what happens to the fish.
static func release_xp(id: String, grams: int, secret: bool) -> int:
	return maxi(1, roundi(catch_xp(id, grams, secret, false) * 0.1))


# Costs 60, 90, 120, ... XP. Use cumulative XP to keep overflow on multi-level catches.
static func threshold(level: int) -> int:
	return 15 * (level - 1) * (level + 2)


static func level(xp: int) -> int:
	return floori((sqrt(9. + 4.*xp/15.) - 1.) / 2.)


static func level_bonus(new_level: int) -> int:
	return 10 + 5 * new_level


static func variant(id: String, secret: bool) -> Dictionary:
	if secret:
		for fish in SECRETS.values():
			if fish.id == id: return fish
	return {}


static func tint(id: String, secret: bool) -> Color:
	return variant(id,secret).get("tint",Color.WHITE)
