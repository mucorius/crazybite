# Run with a renderer and a fresh XDG_DATA_HOME. Probe real pixels on
# either side of the opaque logo texture's top edge during the fade.
extends SceneTree


func _initialize():
	call_deferred("_run")


func _run():
	var studio = load("res://scripts/studio_intro.gd")
	var loc = root.get_node("Loc")
	var backdrop := ColorRect.new()
	backdrop.color = Color("142232")
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for reduced in [false, true]:
		loc.visual_effects_enabled = not reduced
		var intro = studio.new()
		root.add_child(intro)
		intro.set_process(false)
		var end: float = .85 if reduced else studio.END
		var fade := .12 if reduced else .34
		var previous := 1.01
		for fraction in [.0, .25, .50, .75, .95]:
			intro.elapsed = end - fade * (1. - fraction)
			intro._process(0.)
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var w := minf(intro.size.x, intro.size.y * .72)
			var top: float = .64 * intro.size.y - (.441 + .765 / 6.) * w
			var scale: float = image.get_height() / intro.size.y
			var x := image.get_width() >> 1
			var outside := image.get_pixel(x, roundi((top - .025*w)*scale))
			var inside := image.get_pixel(x, roundi((top + .025*w)*scale))
			if fraction == 0.:
				var logo_y := roundi((top + .1275*w)*scale)
				var darkest := 1.
				for px in image.get_width():
					darkest = minf(darkest, image.get_pixel(px, logo_y).r)
				assert(inside.r > .98 and darkest < .2, "Logo missing on the white background")
			assert(absf(outside.r - inside.r) < .012, "White rectangle at logo boundary")
			assert(outside.r < previous, "Intro did not fade out continuously")
			previous = outside.r
		intro._process(.05)
		await process_frame
		assert(not is_instance_valid(intro))
		print("INTRO FADE PASS  reduced=", reduced)
	loc.request_exit()
