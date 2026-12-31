extends RefCounted

# Keys are save data. Never use translated titles or the display order as IDs.
const Economy := preload("res://scripts/economy.gd")
const AWARDS := preload("res://assets/ui/awards.png")
const GOALS := {
	"first": [1, 1, "Перший улов", "First catch", "Спіймайте першу рибу.", "Land your first fish."],
	"hat": [3, 3, "Трофейний капелюх", "Trophy hat", "Спіймайте 3 риби на Світязі за 8 м від берега або ближче.", "Land 3 fish within 8 m of shore at Lake Svitiaz."],
	"variety": [5, 3, "Знавець риб", "Fish spotter", "Відкрийте 5 різних видів риб.", "Discover 5 different fish species."],
	"travel": [3, 4, "Три водойми", "Three waters", "Спіймайте рибу на Світязі, Тисі та Дніпрі.", "Catch a fish on Svitiaz, the Tisza and the Dnipro."],
	"night": [10, 4, "Нічний рибалка", "Night angler", "Зловіть 10 риб між 20:00 і 06:00.", "Catch 10 fish between 20:00 and 06:00."],
	"first_trophy": [1, 3, "Перший трофей", "First trophy", "Спіймайте трофейну рибу будь-якого виду.", "Land a trophy of any species."],
	"trout": [1, 5, "Стрімка Тиса", "Fast water", "Спіймайте трофейну форель.", "Land a trophy brown trout."],
	"carp": [1, 5, "Міцний короп", "Carp specialist", "Спіймайте трофейного коропа.", "Land a trophy carp."],
	"catfish": [1, 8, "Велетень Дніпра", "Dnipro giant", "Спіймайте трофейного сома.", "Land a trophy wels catfish."],
	"ten_trophies": [10, 8, "Колекція трофеїв", "Trophy cabinet", "Спіймайте 10 трофейних риб.", "Land 10 trophy fish."],
	"hundred": [100, 8, "Сотий улов", "One hundred", "Спіймайте 100 риб.", "Land 100 fish."],
	"secrets": [3, 12, "Таємниці глибин", "Secrets of the deep", "Знайдіть секретну рибу на кожній водоймі.", "Discover the secret fish in each water."],
}
# Only these species have a dedicated reward. The journal tracks every species.
const TROPHY_SPECIES := ["carp","trout","catfish"]
var claimed: Array[String] = []
var species: Array[String] = []
var shore_catches := 0


static func art(hat: bool) -> AtlasTexture:
	var icon := AtlasTexture.new()
	icon.atlas = AWARDS
	var side := AWARDS.get_height()
	icon.region = Rect2(side if hat else 0, 0, side, side)
	icon.filter_clip = true
	return icon


func progress(player, key: String) -> int:
	match key:
		"first","hundred": return player.catches
		"night": return player.night_catches
		"first_trophy","ten_trophies": return player.trophies
		"hat": return shore_catches
		"variety":
			var count := 0
			for id in player.journal.SPECIES:
				if player.journal.known("",id): count += 1
			return count
		"travel": return player.journal.discoveries.size()
		"secrets": return player.secrets.size()
		_: return int(key in species)


func available(player, key: String) -> bool:
	return GOALS.has(key) and key not in claimed and progress(player,key) >= GOALS[key][0]


func ready(player) -> Array[String]:
	var result: Array[String] = []
	for key in GOALS:
		if available(player,key): result.append(key)
	return result


func add_trophy(id: String, grams: int) -> void:
	if id in Economy.FISH and id not in species and Economy.trophy(id,grams):
		species.append(id)


func landed(water: String, id: String, grams: int, distance_m: int) -> void:
	add_trophy(id,grams)
	if water == "svitiaz" and distance_m > 0 and distance_m <= 8:
		shore_catches = mini(shore_catches+1,GOALS.hat[0])


func store(cfg: ConfigFile) -> void:
	cfg.set_value("achievements","claimed",claimed)
	cfg.set_value("achievements","trophy_species",species)
	cfg.set_value("achievements","shore_catches",shore_catches)


func restore(cfg: ConfigFile, keepnet: Array) -> void:
	claimed.clear()
	species.clear()
	var rewards = cfg.get_value("achievements","claimed",[])
	var records = cfg.get_value("achievements","trophy_species",[])
	var shore = cfg.get_value("achievements","shore_catches",0)
	shore_catches = clampi(shore, 0, GOALS.hat[0]) if shore is int else 0
	if rewards is Array:
		for key in GOALS:
			if key in rewards: claimed.append(key)
	for key in Economy.FISH:
		if (records is Array and key in records) or (key in TROPHY_SPECIES and key in claimed):
			species.append(key)
	# Old saves already track totals, discoveries and secret fish. A kept
	# trophy is also evidence of the species, even before this update.
	for entry in keepnet: add_trophy(entry.species,entry.grams)
