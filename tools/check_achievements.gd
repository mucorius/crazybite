# XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 30 --script tools/check_achievements.gd
# This test deliberately reloads and migrates a disposable player profile.
extends "res://tools/check_feeder_play.gd"


func _run():
	loc = root.get_node("Loc")
	loc.set_process(false)
	var a = loc.achievements
	assert(loc.pearls == 0 and a.ready(loc).is_empty() and a.GOALS.size() == 12)
	assert(not loc.claim_achievement("first") and not loc.claim_achievement("unknown"))
	assert(loc.record_catch("tisza","carp",4000,true,7).is_empty())
	assert(loc.record_catch("svitiaz","bleak",0,false,5).is_empty())
	assert(loc.catches == 0 and loc.trophies == 0)
	loc.minutes = loc.DAY_START
	assert(loc.record_catch("dnipro","bleak",41,false,7).unlocked == ["first"])
	for metres in [0,9,7,8]:
		loc.record_catch("svitiaz","bleak",40,false,metres)
	assert(a.shore_catches == 2 and not loc.claim_achievement("hat"))
	loc.load_settings()
	assert(a.shore_catches == 2)
	assert(loc.record_catch("svitiaz","bleak",80,false,8).unlocked == ["hat","first_trophy"])
	assert(not "hat" in loc.record_catch("svitiaz","bleak",60,false,6).unlocked)
	assert(loc.pearls == 0 and loc.night_catches == 0 and loc.kept_grams() == 0)
	loc.pearls = loc.MAX_BALANCE - 1
	assert(not loc.claim_achievement("hat") and a.available(loc,"hat"))
	loc.pearls = 0

	# A failed save must leave both the purse and claim available for retry.
	var tmp = loc.SETTINGS_PATH + ".tmp"
	assert(DirAccess.make_dir_absolute(tmp) == OK)
	assert(not loc.claim_achievement("hat") and loc.pearls == 0 and a.available(loc,"hat"))
	assert(DirAccess.remove_absolute(tmp) == OK)
	assert(loc.claim_achievement("hat") and loc.pearls == 3)
	loc.load_settings()
	assert(loc.pearls == 3 and not loc.claim_achievement("hat"))
	assert(loc.claim_achievement("first") and loc.pearls == 4)
	assert(not loc.claim_achievement("first"))
	print("CLAIMS PASS  range boundary, save failure, full purse and reload")

	loc.minutes = loc.NIGHT_START
	for row in [["dnipro","carp"],["tisza","trout"],["dnipro","catfish"]]:
		var threshold = loc.Economy.FISH[row[1]][1]
		loc.record_catch(row[0], row[1], threshold - 1, false, 24)
		assert(not a.available(loc,row[1]))
		assert(row[1] in loc.record_catch(row[0],row[1],threshold,false,24).unlocked)
	for water in loc.Economy.SECRETS:
		loc.record_catch(water,loc.Economy.SECRETS[water].id,350,true,9)
	assert(loc.night_catches == 9 and not a.available(loc,"night"))
	loc.minutes = loc.DAY_START-1
	assert("night" in loc.record_catch("dnipro","carp",3100,false,30).unlocked)
	loc.minutes = loc.NIGHT_START-1
	while loc.catches < 100:
		loc.record_catch("dnipro","carp",3100,false,30)
	assert(a.ready(loc).size() == 10 and loc.night_catches == 10)
	var total := 0
	for key in a.GOALS:
		total += a.GOALS[key][1]
		if key not in a.claimed: assert(loc.claim_achievement(key))
	loc.load_settings()
	assert(loc.pearls == total and a.claimed.size() == 12 and a.ready(loc).is_empty())
	for key in a.GOALS: assert(not loc.claim_achievement(key))
	assert(loc.pearls == total)
	print("ACHIEVEMENTS PASS  12/12, ", total, " pearls, no double claim")

	var old := ConfigFile.new()
	assert(old.load(loc.SETTINGS_PATH) == OK)
	old.erase_section("achievements")
	old.set_value("fishing", "keepnet", [{"species":"carp","grams":3000}])
	assert(old.save(loc.SETTINGS_PATH) == OK)
	loc.load_settings()
	assert(loc.pearls == total and a.claimed.is_empty())
	assert(a.available(loc,"carp") and a.available(loc,"night") and a.available(loc,"secrets"))
	assert(not a.available(loc,"catfish") and not a.available(loc,"hat"))
	assert(loc.tackle.ready_to_fish() and loc.kept_grams() == 3000)
	print("MIGRATION PASS  balance, known achievements, tackle and kept trophy")
	loc.request_exit()
