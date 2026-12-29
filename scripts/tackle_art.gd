extends RefCounted

const KIT := preload("res://assets/tackle/kit.png")
const WHIP := preload("res://assets/tackle/whip.png")
const RODS := preload("res://assets/tackle/rods.png")
const MAGGOT := preload("res://assets/tackle/maggot.png")
const CORN := preload("res://assets/tackle/corn.png")
const BAIT := preload("res://assets/tackle/bait.png")


static func sprite(index: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.filter_clip = true
	if index == 12:
		tex.atlas = CORN
		tex.region = Rect2(Vector2.ZERO,CORN.get_size())
	elif index == 9:
		tex.atlas = MAGGOT
		tex.region = Rect2(Vector2.ZERO,MAGGOT.get_size())
	elif index >= 8:
		tex.atlas = BAIT
		var cell := BAIT.get_size() * 0.5
		tex.region = Rect2(Vector2(index % 2, floori((index - 8) / 2.0)) * cell, cell)
	elif index >= 6:
		tex.atlas = WHIP if index == 6 else RODS
		tex.region = Rect2(0, 265, 2172, 252) if index == 6 else Rect2(0, 516, 1774, 228)
	else:
		tex.atlas = KIT
		tex.region = Rect2(index % 3 * 512, floori(index / 3.0) * 512, 512, 512)
		if index in [1, 2]:
			tex.region = Rect2(index * 512, 56, 512, 400)
	return tex


# The baked sheet has one row per hook, and one column per bait.
# Dimensions are design pixels with the eye at local (0, 0).
const RIG_SHEET := preload("res://assets/tackle/iso/hooks.png")
const Gear := preload("res://scripts/tackle.gd")
const HOOK_IDS := ["hook16", "hook12", "hook10", "hook8", "hook2", "hook_half"]
# Corn overlays the bare hook. Preserve the baked atlas layout.
const BAKED_BAITS := ["", "worm", "maggot", "bread", "dough"]
const PEAR := preload("res://assets/tackle/iso/pear.png")
const STICK := preload("res://assets/tackle/iso/stick.png")
const KEEL := Vector2(0,214.)
const HOOK_RECT := Rect2(-80,-18,128,128)


static func rig(hook_id: String, bait: String) -> AtlasTexture:
	# No. 6 uses a scaled No. 8 from the original atlas.
	if hook_id == "hook6": hook_id = "hook8"
	var cell := RIG_SHEET.get_size() / Vector2(BAKED_BAITS.size(), HOOK_IDS.size())
	var tex := AtlasTexture.new()
	tex.atlas = RIG_SHEET
	tex.region = Rect2(Vector2(maxi(0, BAKED_BAITS.find(bait)),HOOK_IDS.find(hook_id))*cell, cell)
	tex.filter_clip = true
	return tex


static func catalogue_scale(hook_id: String) -> float:
	# Enlarge all catalogue previews but retain visible differences between sizes.
	return sqrt(Gear.ITEMS[hook_id].height_px / Gear.ITEMS[HOOK_IDS[-1]].height_px)


const ACCESSORIES := preload("res://assets/tackle/accessories.png")
const REGIONS := {
	"net5":Rect2(34,14,360,382), "net10":Rect2(465,1,326,407),
	"net20":Rect2(850,9,400,398), "net40":Rect2(12,426,396,406),
	"net80":Rect2(424,426,410,406),
	"landing_small":Rect2(18,841,391,403), "landing_large":Rect2(418,839,418,405),
}


static func accessory(id: String) -> Texture2D:
	if id == "scale": return preload("res://assets/tackle/digital_scale.png")
	var tex := AtlasTexture.new()
	tex.atlas = ACCESSORIES
	tex.region = REGIONS[id]
	tex.filter_clip = true
	return tex


static func feed(id: String) -> Texture2D:
	var region := AtlasTexture.new()
	region.filter_clip = true
	if id in Gear.MIXES:
		region.atlas = preload("res://assets/tackle/groundbait.png")
		region.region = Rect2(591 * Gear.MIXES.find(id),0,591,887)
	else:
		region.atlas = preload("res://assets/tackle/bucket_ball.png")
		region.region = Rect2(887 if id == "ball" else 0,0,887,887)
	return region


# The illustrated catalogue shares no textures with the animated rod.
const REEL_ART := preload("res://assets/tackle/shop_reels.png")
const REEL_CELLS := {
	"reel1000": Rect2(37,6,530,552),
	"reel2000": Rect2(650,6,558,557),
	"reel3000": Rect2(7,574,602,666),
	"reel4000": Rect2(622,574,623,666),
}


static func shop_reel(id: String) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = REEL_ART
	tex.region = REEL_CELLS[id]
	tex.filter_clip = true
	return tex

const WELS_KIT := preload("res://assets/tackle/welskit.png")
const WELS_RECTS := {
	"reel10000":Rect2(0,0,622,615), "pe40":Rect2(705,73,481,476),
	"lead150":Rect2(49,716,524,432)
}
const FEEDER_KIT := preload("res://assets/tackle/feederkit.png")
const EXTRA_KIT := preload("res://assets/tackle/feederextras.png")
const CATALOGUE_RECTS := {
	"reel5000":Rect2(0,0,415,422), "reel6000":Rect2(420,0,428,422),
	"braid":Rect2(869,0,385,422), "cage30":Rect2(0,432,405,381),
	"cage50":Rect2(410,432,410,381), "cage75":Rect2(829,432,425,381),
	"lead60":Rect2(0,816,406,438), "fork":Rect2(418,816,411,438)
}
const EXTRA_RECTS := {
	"livebait":Rect2(20,25,579,583), "bleak":Rect2(644,173,604,239),
	"tips":Rect2(650,645,599,587)
}

static func bottom_art(id: String) -> Texture2D:
	if id == "bell": return preload("res://assets/tackle/bell.png")
	if id == "feeder": return preload("res://assets/tackle/feederrod.png")
	var tex := AtlasTexture.new()
	tex.filter_clip = true
	if id == "wels":
		# Keep both guide rows and the tip ring inside the catalogue tray.
		tex.atlas = preload("res://assets/tackle/welsrod.png")
		tex.region = Rect2(0,95,2172,575)
		return tex
	if id in WELS_RECTS:
		tex.atlas = WELS_KIT
		tex.region = WELS_RECTS[id]
	elif id in EXTRA_RECTS:
		tex.atlas = EXTRA_KIT
		tex.region = EXTRA_RECTS[id]
	else:
		tex.atlas = FEEDER_KIT
		tex.region = CATALOGUE_RECTS["braid" if id.begins_with("pe") else id]
	return tex
