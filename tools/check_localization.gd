# Use a fresh XDG_DATA_HOME under /tmp, as in check_feeder_play.gd.
extends "res://tools/check_feeder_play.gd"


func _run():
	loc = root.get_node("Loc")
	loc.studio_intro_played = true
	var gold = loc.gold
	var xp = loc.xp
	assert(not loc.debug_enabled)
	assert(loc.language == loc._detect_default_language())
	for source in loc.STRINGS.en.values():
		assert(not loc.GERMAN.get_message(source).is_empty(), source)
	# Translations must preserve the format arguments in their original order.
	var token := RegEx.create_from_string("%[ds]")
	var args = func(m): return m.get_string()
	for source in loc.GERMAN.get_message_list():
		var translated = loc.GERMAN.get_message(source)
		assert(not translated.is_empty(), source)
		assert(token.search_all(source).map(args) == token.search_all(translated).map(args), source)
	print("CATALOG PASS ", loc.GERMAN.get_message_count(), " German strings")

	loc.set_language("en")
	for scene in ["main", "game"]:
		change_scene_to_file("res://scenes/" + scene + ".tscn")
		await scene_changed
		await frames(32)
		var screen = current_scene
		screen._open_sheet("options")
		await frames(28)
		for code in ["uk", "en", "de"]:
			var btn = screen._sheet_body.find_child("lang_" + code, true, false)
			assert(btn.text == loc.SUPPORTED_LANGS[code])
			assert(screen._sheet_body.size.x <= screen._sheet_scroll.size.x + 1)
			await press(screen._sheet_body, btn.name)
			await frames(5)
			assert(loc.language == code and screen._sheet_title.text == loc.tr_key("sheet_options_title"))
			if scene == "main":
				var logo := "uk" if code == "uk" else "en"
				assert(screen._logo.texture.resource_path == "res://assets/ui/title_%s.png" % logo)
				assert(screen._start_lbl.text == loc.tr_key("btn_start"))
		assert(screen._sheet_title.text == "Spieleinstellungen")
		loc.set_language("zz")
		assert(loc.language == "de")
		loc.language = "en"
		loc.load_settings()
		assert(loc.language == "de" and loc.gold == gold and loc.xp == xp)
		assert(loc.gold_text(21) == "21 Gold" and loc.localized("мова", "Language") == "Sprache")
		assert(loc.localized("запас", "Fallback") == "Fallback")
		screen._close_sheet()
		await frames(32)
	print("LANGUAGE PASS both selectors, title, persistence and fallback")

	var count := 0
	for lang in loc.SUPPORTED_LANGS:
		loc.set_language(lang)
		var book = load("res://scripts/journal_menu.gd").new()
		root.add_child(book)
		await frames(5)
		await press(book, "open_guide")
		var guide = book._page.find_child("guide", true, false)
		for tab in [0, 1]:
			await press(guide, "tab" + str(tab))
			var steps = guide._lessons() if tab == 0 else guide._feeder_lessons()
			for i in steps.size():
				await frames(4)
				assert(guide._step == i)
				var panel = guide._panel_root
				assert(panel.size.x <= guide.size.x + 1 and panel.size.y <= guide.size.y + 1)
				var shot = panel.find_children("*", "TextureRect", true, false)[0].texture
				assert(shot.atlas.resource_path == "res://assets/guide/%s_%s.webp" % [lang, steps[i].scene])
				assert(shot.region.end.y <= shot.atlas.get_height())
				if lang == "de":
					assert(steps[i].title in loc.GERMAN.get_translated_message_list())
					if tab == 0 and i == 0:
						assert("0,14 mm" in steps[i].text and "10 Stück Brot" in steps[i].text)
					if tab == 0 and i == 1:
						assert("Stufe 7" in steps[i].text and "Stufe 14" in steps[i].text)
				count += 1
				if i + 1 < steps.size():
					await press(guide, "next")
		book.queue_free()
		await frames(3)
	print("GUIDE PASS ", count, " illustrated lessons across ", loc.SUPPORTED_LANGS.size(), " languages")
	loc.request_exit()
