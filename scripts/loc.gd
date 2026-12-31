extends Node

signal language_changed(lang: String)
signal settings_changed
signal closing
signal tackle_purchased
signal fish_sold
signal clock_changed(minutes: int)
signal light_changed(darkness: float)
signal rain_changed(intensity: float)

const Weather := preload("res://scripts/weather.gd")
var _quitting := false
var studio_intro_played := false
var _forecast := Weather.new()
var debug_weather := Weather.Mode.AUTO
var rain_intensity := 0.0

const DAY_START := 6 * 60
const NIGHT_START := 20 * 60
const TWILIGHT_MINUTES := 30
# Store game milliseconds so a future speed change keeps the same time of day.
const CLOCK_RATE := 20 # 180 real seconds per game hour.
const MS_PER_GAME_MINUTE := 60_000
const MINUTES_PER_DAY := 24 * 60
const DAY_MS := MINUTES_PER_DAY * MS_PER_GAME_MINUTE
const MAX_BALANCE := 999999999
var debug_enabled := false
# Keep elapsed days for the forecast. Only the displayed time wraps at midnight.
var _game_ms := DAY_START * MS_PER_GAME_MINUTE
var _debug_offset_ms := 0
var _last_tick_ms := -1
var minutes := -1
var exact_minutes := 0.0
var night_factor := 0.0

const SETTINGS_PATH := "user://settings.cfg"
const SUPPORTED_LANGS := {"uk": "Українська", "en": "English", "de": "Deutsch"}
const GERMAN: Translation = preload("res://locale/de.po")

var language: String = "en"
var music_volume: float = 80.0
var ambience_volume: float = 80.0
var sfx_volume: float = 90.0
var visual_effects_enabled: bool = true
var float_lens_enabled := true
var show_fps := false
var _fps_label: Label
var _fps_last := 0
var left_handed := false
const Tackle := preload("res://scripts/tackle.gd")
var tackle := Tackle.new()
var keepnet: Array[Dictionary] = []
var journal := preload("res://scripts/fish_catalog.gd").new()
const Economy := preload("res://scripts/economy.gd")
var gold := Economy.START_GOLD
var xp := 0
var level: int:
	get: return Economy.level(xp)
var secrets: Array[String] = []
var catches := 0
var night_catches := 0
var trophies := 0
var pearls: int = 0
var achievements := preload("res://scripts/achievements.gd").new()

const STRINGS := {
	"uk": {
		"debug_title": "Режим налагодження",
		"debug_desc": "Баланс, час і погода",
		"debug_weather": "Погода",
		"weather_auto": "Авто",
		"weather_clear": "Ясно",
		"weather_rain": "Дощ",
		"debug_gold": "Золото",
		"debug_pearls": "Перлини",
		"debug_time": "Час",
		"debug_apply": "Застосувати",
		"debug_saved": "Збережено",
		"debug_invalid": "Перевірте введені значення",
		"btn_start": "ПОЧАТИ ГРУ",
		"btn_masters": "Досягнення",
		"btn_options": "Налаштування",
		"sheet_masters_title": "Досягнення",
		"sheet_options_title": "Налаштування гри",
		"opt_language": "Мова інтерфейсу",
		"opt_music": "Музика",
		"opt_ambience": "Звуки природи",
		"opt_sfx": "Звукові ефекти",
		"opt_left_handed": "Режим для лівші",
		"opt_left_handed_desc": "Закид, підсікання й підмотка ліворуч",
		"opt_fps": "Показувати FPS",
		"opt_fps_desc": "Кількість кадрів за секунду у верхньому лівому куті",
		"opt_float_lens": "Лупа поплавця",
		"opt_float_lens_desc": "Показувати поплавець зблизька після закидання",
		"privacy_title": "Політика конфіденційності",
		"privacy_text": "«Дурію від прикормки!» (Crazy Bite!) працює без інтернету. Гра не потребує облікового запису, не збирає та не передає персональних даних і не надає відомостей про вас третім особам. У ній немає реклами чи сервісів аналітики.\n\nПід час першого запуску гра визначає мову пристрою, щоб вибрати мову інтерфейсу. Налаштування, назви снастей, улови та прогрес зберігаються у приватному сховищі застосунку, щоб ви могли продовжити гру. Дані залишаються на пристрої, доки ви не очистите сховище гри в налаштуваннях Android або не видалите гру. Після очищення сховища прогрес неможливо відновити.\n\nЗ питань конфіденційності пишіть на hello@fireflyteam.org. Також можна звернутися до @mucorius на github.com/mucorius/crazybite/issues. Звернення на GitHub публічні. Не зазначайте особистих даних. На використання Google Play і GitHub поширюються політики конфіденційності цих сервісів.",
		"opt_visual_effects": "Візуальні ефекти",
		"opt_visual_effects_desc": "Хвилі, вогонь, частинки та атмосфера",
		"state_on": "УВІМК",
		"state_off": "ВИМК",
		"game_placeholder_title": "Тут буде сама гра",
		"game_placeholder_sub": "Перша локація риболовлі",
		"btn_back_menu": "← Назад у меню",
		"country_ukraine": "Україна",
		"country_germany": "Німеччина",
		"country_czechia": "Чехія",
		"country_britain": "Велика Британія",
		"map_europe_title": "Карта Європи",
		"map_back_europe": "← Європа",
		"map_spots_open": "Відкрито %d з %d",
		"map_locked_badge": "Закрито",
		"map_locked_hint": "Локація поки закрита — скоро відкриється!",
		"map_tap_to_explore": "Натисніть, щоб відкрити водойми",
		"spot_svitiaz_name": "Озеро Світязь",
		"spot_svitiaz_region": "Волинь • Шацькі озера",
		"spot_svitiaz_desc": "Кришталево чиста вода й глибокі ями.",
		"spot_tisza_name": "Річка Тиса",
		"spot_tisza_region": "Закарпаття • Гірська річка",
		"spot_tisza_desc": "Стрімка закарпатська течія біля підніжжя Карпат.",
		"spot_dnipro_name": "Річка Дніпро",
		"spot_dnipro_region": "Центральна Україна • Головне русло",
		"spot_dnipro_desc": "Широке русло, затоки й глибокі бровки.",
		"btn_fish_here": "ЛОВИТИ ТУТ",
		"water_level": "Рівень %d",
		"water_unlock": "Відкриється на %d-му рівні",
		"species": "Види риб",
		"my_tackle": "Мої снасті",
		"spot_coming_soon": "Геймплей риболовлі на цій водоймі додамо наступним кроком!",
		"tab_coming_soon": "Цей розділ скоро з'явиться",
		"btn_exit_to_title": "← Вийти на головний екран",
		"nav_market": "Ринок",
		"nav_shop": "Магазин",
		"nav_tackle": "Снасті",
		"nav_journal": "Щоденник",
	},
	"en": {
		"debug_title": "Debug mode",
		"debug_desc": "Balances, time and weather",
		"debug_weather": "Weather",
		"weather_auto": "Auto",
		"weather_clear": "Clear",
		"weather_rain": "Rain",
		"debug_gold": "Gold",
		"debug_pearls": "Pearls",
		"debug_time": "Time",
		"debug_apply": "Apply",
		"debug_saved": "Saved",
		"debug_invalid": "Check the entered values",
		"btn_start": "START GAME",
		"btn_masters": "Achievements",
		"btn_options": "Settings",
		"sheet_masters_title": "Achievements",
		"sheet_options_title": "Game Settings",
		"opt_language": "Language",
		"opt_music": "Music",
		"opt_ambience": "Nature Sounds",
		"opt_sfx": "Sound Effects",
		"opt_left_handed": "Left-handed mode",
		"opt_left_handed_desc": "Cast, strike and reel on the left",
		"opt_fps": "Show FPS",
		"opt_fps_desc": "Show frames per second in the upper left corner",
		"opt_float_lens": "Float Magnifier",
		"opt_float_lens_desc": "Show a close-up of the float after casting",
		"privacy_title": "Privacy policy",
		"privacy_text": "Crazy Bite! runs offline. The game does not require an account, collect or transmit personal data, or share your information with other parties. It has no ads or analytics services.\n\nThe game reads your device language to choose the initial language. It stores settings, tackle names, catches and progress in the app’s private storage so you can resume playing. These records stay on your device until you clear the app’s storage in Android settings or uninstall it. Clearing storage permanently erases your progress.\n\nFor privacy questions, email hello@fireflyteam.org. You can also reach @mucorius at github.com/mucorius/crazybite/issues. GitHub posts are public. Please leave out personal details. Google Play and GitHub handle your use of their services under their own privacy policies.",
		"opt_visual_effects": "Visual Effects",
		"opt_visual_effects_desc": "Water, fire, particles & ambience",
		"state_on": "ON",
		"state_off": "OFF",
		"game_placeholder_title": "Gameplay Starts Here",
		"game_placeholder_sub": "First fishing location",
		"btn_back_menu": "← Back to Menu",
		"country_ukraine": "Ukraine",
		"country_germany": "Germany",
		"country_czechia": "Czechia",
		"country_britain": "Great Britain",
		"map_europe_title": "Europe Map",
		"map_back_europe": "← Europe",
		"map_spots_open": "%d of %d open",
		"map_locked_badge": "Locked",
		"map_locked_hint": "Region is locked — coming soon!",
		"map_tap_to_explore": "Tap to explore fishing spots",
		"spot_svitiaz_name": "Lake Svitiaz",
		"spot_svitiaz_region": "Volyn • Shatsk Lakes",
		"spot_svitiaz_desc": "Crystal-clear waters and deep drop-offs.",
		"spot_tisza_name": "Tisza River",
		"spot_tisza_region": "Zakarpattia • Mountain River",
		"spot_tisza_desc": "Swift Carpathian currents through Zakarpattia valleys.",
		"spot_dnipro_name": "Dnipro River",
		"spot_dnipro_region": "Central Ukraine • Main channel",
		"spot_dnipro_desc": "Wide channels, bays, and deep ledges.",
		"btn_fish_here": "FISH HERE",
		"water_level": "Level %d",
		"water_unlock": "Unlocks at level %d",
		"species": "Fish species",
		"my_tackle": "My tackle",
		"spot_coming_soon": "Fishing gameplay for this spot is coming next!",
		"tab_coming_soon": "This section is coming soon",
		"btn_exit_to_title": "← Back to Title Screen",
		"nav_market": "Market",
		"nav_shop": "Shop",
		"nav_tackle": "Tackle",
		"nav_journal": "Journal",
	},
}


func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(request_exit)
	language = _detect_default_language()
	if not FileAccess.file_exists(SETTINGS_PATH):
		tackle.equip_starter()
	load_settings()
	_last_tick_ms = Time.get_ticks_msec()
	_refresh_clock()


func _process(_delta: float) -> void:
	# Monotonic time keeps the clock independent of FPS, time_scale and device time.
	var now := Time.get_ticks_msec()
	_tick_clock(now)
	if show_fps and now - _fps_last >= 500:
		_fps_last = now
		_fps_label.text = "%d FPS" % roundi(Engine.get_frames_per_second())


func _tick_clock(now_ms: int) -> void:
	if _last_tick_ms < 0:
		return
	_game_ms += (now_ms - _last_tick_ms) * CLOCK_RATE
	_last_tick_ms = now_ms
	_refresh_clock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and _last_tick_ms >= 0:
		_tick_clock(Time.get_ticks_msec())
		_last_tick_ms = -1
		_write_settings()
	elif what == NOTIFICATION_APPLICATION_RESUMED and _last_tick_ms < 0:
		_last_tick_ms = Time.get_ticks_msec()


# System Back is handled by the topmost screen. Only the title screen
# or a window close ends the session. Stop playback before exit so the
# audio thread can release its Ogg buffers while the tree is still alive.
func request_exit() -> void:
	if _quitting: return
	_quitting = true
	closing.emit()
	get_tree().paused = true
	var deadline := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	get_tree().quit()


func _exit_tree() -> void:
	if _last_tick_ms >= 0:
		_tick_clock(Time.get_ticks_msec())
		_write_settings()


func _refresh_clock() -> void:
	var offset := _debug_offset_ms if debug_enabled else 0
	var elapsed := _game_ms + offset
	var now := posmod(elapsed, DAY_MS)
	exact_minutes = float(now) / MS_PER_GAME_MINUTE
	var darkness := 1.0 - smoothstep(DAY_START - TWILIGHT_MINUTES, DAY_START, exact_minutes)
	darkness += smoothstep(NIGHT_START - TWILIGHT_MINUTES, NIGHT_START, exact_minutes)
	if darkness != night_factor:
		night_factor = darkness
		light_changed.emit(night_factor)
	var rain := _forecast.rain_at(float(elapsed) / MS_PER_GAME_MINUTE)
	if debug_enabled and debug_weather != Weather.Mode.AUTO:
		rain = 1.0 if debug_weather == Weather.Mode.RAIN else 0.0
	if rain_intensity != rain:
		rain_intensity = rain
		rain_changed.emit(rain_intensity)
	var current := now / MS_PER_GAME_MINUTE
	if minutes != current:
		minutes = current
		clock_changed.emit(minutes)


func is_raining() -> bool:
	return rain_intensity > 0.035


func is_night() -> bool:
	return minutes < DAY_START or minutes >= NIGHT_START


func set_left_handed(enabled: bool) -> void:
	left_handed = enabled
	save_settings()


func set_show_fps(enabled: bool) -> void:
	_display_fps(enabled)
	save_settings()


func _display_fps(enabled: bool) -> void:
	show_fps = enabled
	if enabled and not _fps_label:
		var overlay := CanvasLayer.new()
		overlay.layer = 90
		add_child(overlay)
		_fps_label = Label.new()
		_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fps_label.add_theme_font_override("font", UITheme.create_bold_font())
		_fps_label.add_theme_font_size_override("font_size", 28)
		_fps_label.add_theme_stylebox_override("normal", UITheme.make_panel_style(Color("10212bd4"), Color.TRANSPARENT, 15, 0, 12, 4))
		overlay.add_child(_fps_label)
		_fps_label.position = Vector2(32., 165.)
	if _fps_label:
		_fps_label.visible = enabled
		_fps_label.text = "%d FPS" % roundi(Engine.get_frames_per_second())


func set_float_lens_enabled(enabled: bool) -> void:
	float_lens_enabled = enabled
	save_settings()


func set_debug_enabled(enabled: bool) -> void:
	debug_enabled = OS.is_debug_build() and enabled
	if not debug_enabled:
		_debug_offset_ms = 0
		debug_weather = Weather.Mode.AUTO
	_refresh_clock()
	save_settings()


func apply_debug_values(coins: int, gems: int, new_time := -1, weather_mode: int = -1) -> bool:
	if not OS.is_debug_build() or not debug_enabled:
		return false
	if coins < 0 or coins > MAX_BALANCE or gems < 0 or gems > MAX_BALANCE:
		return false
	if new_time < -1 or new_time >= MINUTES_PER_DAY:
		return false
	if weather_mode < -1 or weather_mode > Weather.Mode.RAIN:
		return false
	if new_time >= 0:
		_tick_clock(Time.get_ticks_msec())
	if weather_mode >= 0:
		debug_weather = weather_mode as Weather.Mode
	gold = coins
	pearls = gems
	if new_time >= 0:
		_debug_offset_ms = new_time * MS_PER_GAME_MINUTE - (_game_ms % DAY_MS)
	_refresh_clock()
	save_settings()
	return true


func _detect_default_language() -> String:
	var sys_lang := OS.get_locale_language().to_lower()
	return sys_lang if sys_lang in SUPPORTED_LANGS else "en"


# Keep explicit UK/EN pairs for existing data tables and use the EN source as the PO key.
func localized(uk: String, en: String) -> String:
	if language == "uk":
		return uk
	if language == "de":
		var translated := GERMAN.get_message(en)
		if not translated.is_empty():
			return String(translated)
	return en


func gold_text(amount: int) -> String:
	if language != "uk": return localized("", "%d gold") % amount
	if amount % 100 not in [11,12,13,14]:
		match amount % 10:
			1: return "%d монета" % amount
			2,3,4: return "%d монети" % amount
	return "%d монет" % amount


func tr_key(key: String) -> String:
	var en := str(STRINGS["en"].get(key, key))
	return localized(STRINGS["uk"].get(key, en), en)


func set_language(lang: String) -> void:
	if lang not in SUPPORTED_LANGS or lang == language:
		return
	language = lang
	save_settings()
	language_changed.emit(language)


func claim_achievement(key: String) -> bool:
	if not achievements.available(self,key): return false
	var reward: int = achievements.GOALS[key][1]
	if pearls > MAX_BALANCE - reward: return false
	achievements.claimed.append(key)
	pearls += reward
	if _write_settings() != OK:
		achievements.claimed.erase(key)
		pearls -= reward
		return false
	settings_changed.emit()
	return true


func can_fish_at(water: String) -> bool:
	return water in Economy.WATER_LEVELS and level >= Economy.WATER_LEVELS[water]


func _grant_xp(gained: int) -> int:
	var previous := level
	xp += gained
	var bonus := 0
	for n in range(previous + 1, level + 1): bonus += Economy.level_bonus(n)
	bonus = mini(bonus, MAX_BALANCE - gold)
	gold += bonus
	return bonus


func record_catch(water: String, id: String, grams: int, secret: bool, distance_m := 0) -> Dictionary:
	if grams <= 0 or id not in journal.WATERS.get(water,[]): return {}
	secret = secret and Economy.SECRETS[water].id == id
	var pending := achievements.ready(self)
	achievements.landed(water,id,grams,distance_m)
	var first := journal.record(water,id)
	journal.update_best(id, grams)
	var gained := Economy.catch_xp(id,grams,secret,first)
	var previous := level
	var bonus := _grant_xp(gained)
	catches += 1
	if is_night(): night_catches += 1
	if Economy.trophy(id,grams): trophies += 1
	if secret and water not in secrets: secrets.append(water)
	save_settings()
	var unlocked := achievements.ready(self)
	for key in pending: unlocked.erase(key)
	return {"first":first,"gained":gained,"bonus":bonus,"leveled":level>previous,"unlocked":unlocked}


func sale_total(index: int = -1) -> int:
	if index < -1 or index >= keepnet.size(): return 0
	if index >= 0: return Economy.sale_price(keepnet[index])
	var total := 0
	for entry in keepnet: total += Economy.sale_price(entry)
	return total


func sell(index: int, quoted: int) -> bool:
	if quoted <= 0 or quoted != sale_total(index) or gold > MAX_BALANCE - quoted:
		return false
	if index == -1: keepnet.clear()
	else: keepnet.remove_at(index)
	gold += quoted
	save_settings()
	fish_sold.emit()
	return true


func kept_grams() -> int:
	var grams := 0
	for fish in keepnet: grams += fish.grams
	return grams


func keep_fish(id: String, grams: int, secret := false) -> bool:
	if not journal.SPECIES.has(id) or grams <= 0 or kept_grams() + grams > tackle.capacity_g():
		return false
	keepnet.append({"species":id, "grams":grams, "secret":secret})
	save_settings()
	return true


func release_catch(id: String, grams: int, secret: bool) -> int:
	if id not in Economy.FISH or grams <= 0: return 0
	var bonus := _grant_xp(Economy.release_xp(id, grams, secret))
	save_settings()
	return bonus


func release_fish(index: int) -> int:
	if index < 0 or index >= keepnet.size(): return 0
	var fish := keepnet[index]
	keepnet.remove_at(index)
	return release_catch(fish.species, fish.grams, fish.secret)


func keep_as_bait(index: int) -> bool:
	if index < 0 or index >= keepnet.size(): return false
	var fish := keepnet[index]
	if fish.species != "bleak" or fish.grams > 100 or fish.grams <= 0: return false
	keepnet.remove_at(index)
	tackle.save_bleak(fish.grams)
	save_settings()
	return true


func _restore_keepnet(cfg: ConfigFile) -> void:
	keepnet.clear()
	var saved = cfg.get_value("fishing", "keepnet", [])
	if not saved is Array: return
	# Older saves may contain more than one net could hold. Preserve the
	# catch for sale, while keep_fish enforces the active net on new catches.
	var free := 0
	for id in tackle.owned:
		if Tackle.ITEMS[id].slot == "keepnet": free += Tackle.ITEMS[id].kg * 1000
	for entry in saved:
		if not entry is Dictionary or not journal.SPECIES.has(entry.get("species")): continue
		var grams = entry.get("grams")
		if grams is int and grams > 0 and grams <= free:
			keepnet.append({"species":entry.species, "grams":grams, "secret":entry.get("secret",false) == true})
			free -= grams


func choose_keepnet(id: String) -> bool:
	if id not in tackle.owned or Tackle.ITEMS[id].slot != "keepnet": return false
	if kept_grams() > Tackle.ITEMS[id].kg * 1000: return false
	tackle.active_net = id
	save_settings()
	return true


func buy_tackle(id: String) -> bool:
	if not Tackle.ITEMS.has(id) or id in tackle.owned or id == Tackle.BREAD:
		return false
	if id == "hook16" and tackle.quantity(id) >= Tackle.pack_size(id):
		return false
	var price: int = Tackle.ITEMS[id].price
	if price > gold:
		return false
	tackle.add_item(id)
	gold -= price
	save_settings()
	tackle_purchased.emit()
	return true


func save_settings() -> void:
	_write_settings()
	settings_changed.emit()


func _write_settings() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("general", "language", language)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "ambience_volume", ambience_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("graphics", "visual_effects_enabled", visual_effects_enabled)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.set_value("controls", "left_handed", left_handed)
	cfg.set_value("fishing", "float_lens_enabled", float_lens_enabled)
	cfg.set_value("fishing", "keepnet", keepnet)
	cfg.set_value("player", "gold", gold)
	cfg.set_value("player", "xp", xp)
	cfg.set_value("player", "catches", catches)
	cfg.set_value("player", "night_catches", night_catches)
	cfg.set_value("player", "trophies", trophies)
	cfg.set_value("journal", "secrets", secrets)
	cfg.set_value("journal", "discoveries", journal.discoveries)
	cfg.set_value("journal", "best_grams", journal.best_grams)
	cfg.set_value("tackle", "rigs", tackle.rigs)
	cfg.set_value("tackle", "rig_names", tackle.rig_names)
	cfg.set_value("tackle", "active_net", tackle.active_net)
	cfg.set_value("tackle", "mixture", tackle.mixture)
	cfg.set_value("tackle", "mix_grams", tackle.mix_grams)
	cfg.set_value("tackle", "packed", tackle.packed)
	cfg.set_value("tackle", "bottom", tackle.bottom_mode)
	cfg.set_value("tackle", "parked", tackle.parked)
	cfg.set_value("tackle", "parked_range", tackle.parked_range)
	cfg.set_value("tackle", "tip", tackle.tip)
	cfg.set_value("tackle", "owned", tackle.owned)
	cfg.set_value("tackle", "equipped", tackle.equipped)
	cfg.set_value("tackle", "bait", tackle.bait_id)
	cfg.set_value("tackle", "bait_mounted", tackle.bait_mounted)
	cfg.set_value("tackle", "stock", tackle.stock)
	cfg.set_value("tackle", "bleak_weights", tackle.bleak_weights)
	cfg.set_value("tackle", "depth_dm", tackle.depth_dm)
	cfg.set_value("tackle", "distance_m", tackle.distance_m)
	cfg.set_value("player", "pearls", pearls)
	achievements.store(cfg)
	cfg.set_value("clock", "game_ms", _game_ms)
	cfg.set_value("weather", "seed", _forecast.seed_value)
	if OS.is_debug_build():
		cfg.set_value("debug", "enabled", debug_enabled)
		cfg.set_value("debug", "game_offset_ms", _debug_offset_ms)
		cfg.set_value("debug", "weather", debug_weather)
	# Replace the save only after the balance and its claim flags are both written.
	var tmp := SETTINGS_PATH + ".tmp"
	var status := cfg.save(tmp)
	if status != OK: return status
	return DirAccess.rename_absolute(tmp, SETTINGS_PATH)


func format_number(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = " " + out
		out = s[i] + out
		count += 1
	return ("-" + out) if n < 0 else out


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	debug_enabled = OS.is_debug_build() and bool(cfg.get_value("debug", "enabled", false))
	_forecast.seed_value = int(cfg.get_value("weather", "seed", _forecast.seed_value))
	if debug_enabled:
		var mode := int(cfg.get_value("debug", "weather", Weather.Mode.AUTO))
		if mode in Weather.Mode.values():
			debug_weather = mode as Weather.Mode
	if cfg.has_section_key("clock", "day_ms"):
		# Legacy saves measured real milliseconds at 12x, including the debug shift.
		_game_ms = posmod(int(cfg.get_value("clock", "day_ms")) * 12, DAY_MS)
		_debug_offset_ms = int(cfg.get_value("debug", "offset_ms", 0)) * 12 if debug_enabled else 0
	else:
		_game_ms = maxi(0, int(cfg.get_value("clock", "game_ms", _game_ms)))
		_debug_offset_ms = int(cfg.get_value("debug", "game_offset_ms", 0)) if debug_enabled else 0
	var saved_lang := str(cfg.get_value("general", "language", language))
	if saved_lang in SUPPORTED_LANGS:
		language = saved_lang
	music_volume = float(cfg.get_value("audio", "music_volume", 80.0))
	# Older saves used a single slider for music and ambience.
	ambience_volume = float(cfg.get_value("audio", "ambience_volume", music_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 90.0))
	visual_effects_enabled = bool(cfg.get_value("graphics", "visual_effects_enabled", true))
	_display_fps(bool(cfg.get_value("graphics", "show_fps", false)))
	left_handed = bool(cfg.get_value("controls", "left_handed", false))
	float_lens_enabled = bool(cfg.get_value("fishing", "float_lens_enabled", true))
	journal.restore(cfg)
	tackle.restore(cfg)
	_restore_keepnet(cfg)
	gold = clampi(int(cfg.get_value("player", "gold", Economy.START_GOLD)),0,MAX_BALANCE)
	xp = maxi(0,int(cfg.get_value("player", "xp", 0)))
	catches = maxi(0,int(cfg.get_value("player","catches",0)))
	night_catches = maxi(0,int(cfg.get_value("player","night_catches",0)))
	trophies = maxi(0,int(cfg.get_value("player","trophies",0)))
	secrets.clear()
	var known = cfg.get_value("journal","secrets",[])
	if known is Array:
		for water in Economy.SECRETS:
			if water in known: secrets.append(water)
	pearls = clampi(int(cfg.get_value("player", "pearls", 0)),0,MAX_BALANCE)
	achievements.restore(cfg,keepnet)
	# Pre-record profiles still contain exact weights for kept fish and
	# caught (not purchased) live bait. Never guess a weight from a trophy.
	for fish in keepnet: journal.update_best(fish.species, fish.grams)
	for grams in tackle.bleak_weights:
		journal.update_best("bleak", grams)
		achievements.add_trophy("bleak", grams)
