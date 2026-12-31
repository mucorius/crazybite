extends RefCounted

# A species may occur in multiple waters. Catches are local to the water.
const WATERS := {
	"dnipro": ["perch", "carp", "bream", "zander", "catfish", "roach", "bleak", "crucian"],
	"tisza": ["trout", "grayling", "chub", "barbel", "nase"],
	"svitiaz": ["perch", "bream", "pike", "tench", "eel", "roach", "bleak", "bullhead", "crucian"],
}

const SPECIES := {
	"perch": {
		"uk": "Окунь", "en": "European perch", "latin": "Perca fluviatilis",
		"mark": ["На зеленкуватих боках видно темні смуги. Нижні плавці яскраво-помаранчеві.",
			"Look for dark bars on greenish sides and bright orange lower fins."],
		"spot": ["Удень патрулює перепади глибини. Ведіть черв’яка нижче середини води. Прикормка не допоможе.",
			"Patrols drop-offs by day. Fish a worm below mid-depth. Groundbait won’t attract it."],
		"bounds": Rect2(150, 0, 720, 305)
	},
	"carp": {
		"uk": "Короп", "en": "Common carp", "latin": "Cyprinus carpio",
		"mark": ["Велика золотиста луска, довгий спинний плавець і короткі вусики біля рота.",
			"Large golden scales, a long dorsal fin and short barbels at the mouth."],
		"spot": ["Годується на рівному дні за краєм ями. На Дніпрі спробуйте 24 м з болонською вудкою або 26 м з фідером і сумішшю «Короп».",
			"Feeds on the shelf beyond a deep pool. On the Dnipro, try 24 m with a Bolognese rod or 26 m with a feeder and Carp mix."],
		"bounds": Rect2(74, 305, 896, 337)
	},
	"bream": {
		"uk": "Лящ", "en": "Common bream", "latin": "Abramis brama",
		"mark": ["Високе сплюснуте з боків тіло, невелика голова й темний роздвоєний хвіст.",
			"A deep, flat body, small head and dark forked tail."],
		"spot": ["Бере біля дна на глибоких схилах і вдень, і вночі. Спробуйте суміш «Лящ». Якщо шнур раптом провис, підсікайте.",
			"Feeds at the foot of a slope day and night. Try Bream mix. Strike if the line suddenly goes slack."],
		"bounds": Rect2(190, 607, 654, 407)
	},
	"zander": {
		"uk": "Судак", "en": "Zander", "latin": "Sander lucioperca",
		"mark": ["Видовжене тіло, гостра морда й два спинні плавці з темними цятками.",
			"An elongated body, a pointed snout and two dark-spotted dorsal fins."],
		"spot": ["Тримається біля кам’янистих уступів русла. У цій версії гри його поки що не можна спіймати.",
			"Holds near rocky ledges along the channel. This fish can’t be caught in this version yet."],
		"bounds": Rect2(48, 994, 934, 302)
	},
	"catfish": {
		"uk": "Сом", "en": "Wels catfish", "latin": "Silurus glanis",
		"mark": ["Широка пласка голова, довгі вуса й плямисте тіло без луски.",
			"A broad flat head, long whiskers and mottled skin without scales."],
		"spot": ["Уночі шукає здобич у ямах Дніпра. Спробуйте живця з ковзним грузилом за 54 м від берега. На Wels 300 ставте №4/0, для великого живця — №5/0.",
			"Hunts in deep pools at night. Try live bait on a running lead 54 m out on the Dnipro. On Wels 300, try #4/0 or #5/0 for larger live bait."],
		"bounds": Rect2(4, 1296, 1020, 240)
	},
	"trout": {
		"uk": "Форель струмкова", "en": "Brown trout", "latin": "Salmo trutta",
		"mark": ["На золотавих боках розсипані червоні й чорні цятки зі світлими обідками.",
			"Look for red and black spots with pale halos on golden flanks."],
		"spot": ["Удень полює на межі швидкої й тихої води. Пускайте черв’яка за течією на середній глибині.",
			"Hunts where fast and slow currents meet. Drift a worm at mid-depth in daylight."],
		"atlas": "tisza", "bounds": Rect2(27, 0, 970, 325)
	},
	"grayling": {
		"uk": "Харіус", "en": "European grayling", "latin": "Thymallus thymallus",
		"mark": ["Високий спинний плавець із рядами кольорових плям нагадує вітрило.",
			"The tall sail-like dorsal fin carries rows of colourful spots."],
		"spot": ["Удень підбирає корм за перекатом. Ведіть опариша на половині глибини, вище дна.",
			"Takes food carried by the current below a riffle. Drift a maggot at mid-depth by day, well clear of the bed."],
		"atlas": "tisza", "bounds": Rect2(38, 325, 958, 338)
	},
	"chub": {
		"uk": "Головень", "en": "European chub", "latin": "Squalius cephalus",
		"mark": ["Широка голова, великий рот і срібляста луска з темною облямівкою.",
			"A broad head, a large mouth and silver scales with dark edges."],
		"spot": ["Чатує на краю струменя. Удень пустіть опариша за течією впівводи або покладіть черв’яка на дно.",
			"Waits on the edge of the current. By day, drift a maggot at mid-depth or fish a worm on the bed."],
		"atlas": "tisza", "bounds": Rect2(25, 663, 985, 318)
	},
	"barbel": {
		"uk": "Марена", "en": "Common barbel", "latin": "Barbus barbus",
		"mark": ["Видовжене тіло, нижній рот і дві пари вусиків на рилі.",
			"A streamlined body with two pairs of barbels around a downward-facing mouth."],
		"spot": ["Шукає корм на дні глибоких струменів. Якщо на Тисі зносить годівницю, спробуйте важчу, на 75 г.",
			"Feeds on the bottom in deep, fast runs. If your feeder rolls on the Tisza, try the 75 g cage."],
		"atlas": "tisza", "bounds": Rect2(15, 981, 1000, 292)
	},
	"nase": {
		"uk": "Підуст", "en": "Common nase", "latin": "Chondrostoma nasus",
		"mark": ["Округле рило виступає над прямим ротом. Боки сріблясті, нижні плавці рудуваті.",
			"A rounded nose projects over a straight mouth. The flanks are silver and the lower fins orange."],
		"spot": ["Тримається мілких кам’янистих перекатів. Дайте опаришу пливти трохи вище дна.",
			"Favours shallow, stony riffles. Let a maggot drift just above the stones."],
		"atlas": "tisza", "bounds": Rect2(26, 1273, 980, 263)
	},
	"pike": {
		"uk": "Щука", "en": "Northern pike", "latin": "Esox lucius",
		"mark": ["Довга пласка морда, світлі плями на зелених боках і спинний плавець біля хвоста.",
			"A long flat snout, pale spots on green flanks and a dorsal fin close to the tail."],
		"spot": ["Полює із засідки на межі трави й відкритої води. У цій версії гри її поки що не можна спіймати.",
			"Ambushes prey along the weed line. This fish can’t be caught in this version yet."],
		"atlas": "svitiaz", "bounds": Rect2(6, 33, 1187, 350)
	},
	"tench": {
		"uk": "Лин", "en": "Tench", "latin": "Tinca tinca",
		"mark": ["Темно-оливкові боки з бронзовим відливом, дрібна луска й округлі плавці.",
			"Olive flanks with a bronze sheen, tiny scales and rounded fins."],
		"spot": ["Годується біля берега в тихій воді. На Світязі закиньте черв’яка або кукурудзу на дно за 12 м від берега.",
			"Feeds in quiet water close to shore. On Svitiaz, try a worm or sweetcorn on the bed 12 m out."],
		"atlas": "svitiaz", "bounds": Rect2(50, 417, 1104, 546)
	},
	"bullhead": {
		"uk": "Сомик коричневий", "en": "Brown bullhead", "latin": "Ameiurus nebulosus",
		"mark": ["Чотири пари вусиків, плямисті боки та майже прямий край хвоста.",
			"Four pairs of barbels, mottled sides and a nearly square tail."],
		"spot": ["Найактивніший уночі. На Світязі подайте черв’яка біля дна на мілководді перед першим схилом.",
			"Most active at night. On Svitiaz, fish a worm close to the bed on the shelf before the first drop."],
		"atlas": "bullhead", "bounds": Rect2(6, 204, 1520, 560)
	},
	"eel": {
		"uk": "Вугор", "en": "European eel", "latin": "Anguilla anguilla",
		"mark": ["Довге змієподібне тіло. Спинний і нижній плавці зливаються навколо хвоста.",
			"A long, snake-like body with a continuous fin running around the tail."],
		"spot": ["Удень клює рідко. Уночі покладіть черв’яка на дно за першим перепадом глибини. Інші наживки не бере.",
			"Rarely bites by day. At night, fish a worm on the bottom beyond the first drop. Worms are the only bait it takes."],
		"atlas": "svitiaz", "bounds": Rect2(5, 1018, 1188, 248)
	},
	"roach": {
		"uk": "Плітка", "en": "Common roach", "latin": "Rutilus rutilus",
		"mark": ["Сріблясті боки, червонуваті очі й помаранчево-червоні нижні плавці.",
			"Silvery sides, reddish eyes and orange-red lower fins."],
		"spot": ["Шукає корм на мілководді. Удень спробуйте опариша в нижній половині води або черв’яка біля дна.",
			"Feeds over shallow shelves. By day, try a maggot below mid-depth or a worm near the bottom."],
		"atlas": "roach_bleak", "bounds": Rect2(42, 84, 1178, 526)
	},
	"bleak": {
		"uk": "Верховодка", "en": "Common bleak", "latin": "Alburnus alburnus",
		"mark": ["Струнке тіло з блискучою сріблястою лускою та маленький рот, спрямований догори.",
			"A slender body with bright silver scales and a small upturned mouth."],
		"spot": ["Удень збирає корм біля поверхні. Виставте спуск 0,4 м. Рибку до 100 г можна залишити на живця.",
			"Feeds near the surface by day. Set the hook 0.4 m below the float. Fish up to 100 g can be kept as live bait."],
		"atlas": "roach_bleak", "bounds": Rect2(38, 777, 1182, 330)
	},
	"crucian": {
		"uk": "Карась золотий", "en": "Crucian carp", "latin": "Carassius carassius",
		"mark": ["Високе округле тіло, бронзова луска, опуклий спинний плавець. Вусиків немає.",
			"Deep, rounded body, bronze scales, a convex dorsal fin and no barbels."],
		"spot": ["Тримається тихого мілководдя біля берега. Покладіть тісто на рівне дно або підніміть його на 10 см.",
			"Favours still, shallow water near shore. Fish dough on a flat patch of bottom or 10 cm above it."],
		"atlas": "crucian", "bounds": Rect2(12, 27, 1513, 972)
	}
}

var discoveries := {}
# One personal best per species across all waters, in whole grams.
var best_grams: Dictionary[String, int] = {}


func known(water: String, id: String) -> bool:
	if not water.is_empty():
		return id in discoveries.get(water, [])
	# A retained catch in a legacy profile may have no location attached.
	if id in best_grams: return true
	for ids in discoveries.values():
		if id in ids:
			return true
	return false


func update_best(id: String, grams: int) -> void:
	if id in SPECIES and grams > best_grams.get(id, 0):
		best_grams[id] = grams


func record(water: String, id: String) -> bool:
	if id not in WATERS.get(water, []) or known(water, id):
		return false
	if not discoveries.has(water):
		discoveries[water] = []
	discoveries[water].append(id)
	return true


func restore(cfg: ConfigFile) -> void:
	best_grams.clear()
	var records = cfg.get_value("journal", "best_grams", {})
	if records is Dictionary:
		for id in SPECIES:
			var grams = records.get(id)
			if grams is int: update_best(id, grams)
	discoveries.clear()
	var saved = cfg.get_value("journal", "discoveries", {})
	if saved is Dictionary:
		for water in WATERS:
			var ids = saved.get(water, [])
			if ids is Array:
				for id in ids:
					if id is String:
						record(water, id)


# Shared sprite boundaries follow the gaps between neighbouring fins.
const CUTS := [
	[Vector2(0, 0), Vector2(1024, 0)],
	[Vector2(0, 312), Vector2(434, 312), Vector2(460, 288), Vector2(1024, 296)],
	[Vector2(0, 650), Vector2(528, 645), Vector2(548, 631), Vector2(566, 601),
		Vector2(623, 601), Vector2(654, 638), Vector2(1024, 638)],
	[Vector2(0, 980), Vector2(415, 980), Vector2(480, 1014), Vector2(598, 1020), Vector2(1024, 1015)],
	[Vector2(0, 1296), Vector2(1024, 1296)],
	[Vector2(0, 1536), Vector2(1024, 1536)]
]
