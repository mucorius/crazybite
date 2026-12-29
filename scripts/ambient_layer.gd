class_name AmbientLayer
extends Control

## Clean additive atmospheric layer with true smooth radial glow textures (no hard circles):
## - Delicate rising campfire embers
## - Fireflies strictly on the right side (cattails, reeds, right shoreline)
## - Rare, slow, gentle twinkling stars in the clear upper sky (avoiding clouds & moon)

const BG_UV_FIRE := Vector2(0.368, 0.652)

var bg_rect_provider: Callable

var _time: float = 0.0
var _glow_tex: ImageTexture
var _rng := RandomNumberGenerator.new()
var _stars: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _embers: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat

	_rng.randomize()
	_glow_tex = _create_gaussian_glow_texture(32)
	_init_stars()
	_init_fireflies()
	_init_embers()


func _process(delta: float) -> void:
	_time += delta
	_update_embers(delta)
	queue_redraw()


func _create_gaussian_glow_texture(tex_size: int) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var half := float(tex_size - 1) * 0.5
	for y in range(tex_size):
		for x in range(tex_size):
			var d := Vector2(x - half, y - half).length() / half
			if d >= 1.0:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
			else:
				# Smooth Gaussian-like falloff that reaches exact 0 at edge (zero banding/circles)
				var edge := 1.0 - smoothstep(0.7, 1.0, d)
				var a := exp(-d * d * 5.2) * edge
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _draw_soft_glow(pos: Vector2, radius: float, col: Color) -> void:
	if col.a <= 0.005 or radius <= 0.5:
		return
	var rect := Rect2(pos - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
	draw_texture_rect(_glow_tex, rect, false, col)


func _get_bg_rect() -> Rect2:
	if bg_rect_provider.is_valid():
		return bg_rect_provider.call()
	return Rect2(Vector2.ZERO, size)


func _uv_to_px(uv: Vector2, r: Rect2) -> Vector2:
	return r.position + Vector2(uv.x * r.size.x, uv.y * r.size.y)


# ---------------------------------------------------------------------------
# 1. Rare, calm twinkling stars (only 14 stars in clean dark sky, no clouds!)
# ---------------------------------------------------------------------------
func _init_stars() -> void:
	# Carefully placed in the clear dark upper night sky (above the clouds, away from the moon)
	var star_coords: Array[Vector2] = [
		Vector2(0.11, 0.045),
		Vector2(0.22, 0.032),
		Vector2(0.31, 0.088),
		Vector2(0.41, 0.042),
		Vector2(0.49, 0.115),
		Vector2(0.58, 0.055),
		Vector2(0.67, 0.095),
		Vector2(0.73, 0.038),
		Vector2(0.93, 0.048),
		Vector2(0.17, 0.110),
		Vector2(0.36, 0.155),
		Vector2(0.61, 0.160),
		Vector2(0.75, 0.150),
		Vector2(0.91, 0.145),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 42081
	for i in range(star_coords.size()):
		var is_accent := (i % 3 == 0)
		var tint := Color(0.86, 0.93, 1.0, 1.0)
		if i % 4 == 1:
			tint = Color(1.0, 0.94, 0.82, 1.0)
		_stars.append({
			"uv": star_coords[i],
			"size": rng.randf_range(5.5, 8.5) if is_accent else rng.randf_range(3.8, 5.8),
			"glint": is_accent,
			# Long calm cycle: 7 to 13 seconds between gentle sparkles
			"period": rng.randf_range(7.0, 13.0),
			"offset": rng.randf_range(0.0, 12.0),
			"tint": tint,
		})


# ---------------------------------------------------------------------------
# 2. Fireflies ONLY on the right side (cattails, reeds, right shore)
# ---------------------------------------------------------------------------
func _init_fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90215
	var right_zones := [
		Rect2(0.74, 0.72, 0.23, 0.24), # Lower-right cattails & reeds
		Rect2(0.64, 0.56, 0.32, 0.20), # Right side near boat & shoreline
		Rect2(0.76, 0.44, 0.21, 0.16), # Far right shore pines & reeds
	]
	for i in range(15):
		var z: Rect2 = right_zones[i % right_zones.size()]
		var base_uv := Vector2(
			rng.randf_range(z.position.x, z.position.x + z.size.x),
			rng.randf_range(z.position.y, z.position.y + z.size.y)
		)
		var is_near := base_uv.y > 0.70
		var col := Color(0.86, 1.0, 0.45, 1.0).lerp(Color(1.0, 0.85, 0.30, 1.0), rng.randf())
		_fireflies.append({
			"base": base_uv,
			"amp": Vector2(rng.randf_range(0.012, 0.030), rng.randf_range(0.008, 0.020)),
			"fx": rng.randf_range(0.28, 0.65),
			"fy": rng.randf_range(0.36, 0.78),
			"px": rng.randf_range(0.0, TAU),
			"py": rng.randf_range(0.0, TAU),
			"blink_period": rng.randf_range(3.8, 6.8),
			"blink_offset": rng.randf_range(0.0, 6.5),
			"radius": rng.randf_range(10.0, 16.0) if is_near else rng.randf_range(6.5, 11.0),
			"col": col,
		})


# ---------------------------------------------------------------------------
# 3. Delicate campfire embers (tiny organic sparks, zero round blobs!)
# ---------------------------------------------------------------------------
func _init_embers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 55119
	for i in range(16):
		_embers.append(_spawn_ember(rng, true))


func _spawn_ember(rng: RandomNumberGenerator, random_age: bool = false) -> Dictionary:
	var life := rng.randf_range(2.0, 3.8)
	return {
		"uv": BG_UV_FIRE + Vector2(rng.randf_range(-0.022, 0.022), rng.randf_range(-0.008, 0.004)),
		"vy": rng.randf_range(0.020, 0.048),
		"vx": rng.randf_range(-0.007, 0.011),
		"curl_freq": rng.randf_range(1.8, 3.8),
		"curl_amp": rng.randf_range(0.005, 0.014),
		"phase": rng.randf_range(0.0, TAU),
		"age": rng.randf_range(0.0, life) if random_age else 0.0,
		"life": life,
		"size": rng.randf_range(3.2, 6.2),
		"hot": rng.randf(),
	}


func _update_embers(delta: float) -> void:
	for i in range(_embers.size()):
		var em: Dictionary = _embers[i]
		em["age"] = float(em["age"]) + delta
		if float(em["age"]) >= float(em["life"]):
			_embers[i] = _spawn_ember(_rng, false)
			continue
		var uv: Vector2 = em["uv"]
		var curl := sin(_time * float(em["curl_freq"]) + float(em["phase"])) * float(em["curl_amp"])
		uv.x += (float(em["vx"]) + curl) * delta
		uv.y -= float(em["vy"]) * delta
		em["uv"] = uv


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------
func _draw() -> void:
	var r := _get_bg_rect()
	var scale_k := r.size.x / 1080.0

	_draw_stars(r, scale_k)
	_draw_embers(r, scale_k)
	_draw_fireflies(r, scale_k)


func _draw_stars(r: Rect2, scale_k: float) -> void:
	for s in _stars:
		var period: float = s["period"]
		var phase := fmod(_time + float(s["offset"]), period) / period
		# Star stays completely quiet for 72% of its cycle, then smoothly gleams and fades
		if phase > 0.28:
			continue
		var local_t := phase / 0.28 # 0..1 during the brief gentle gleam
		var gleam := sin(local_t * PI)
		gleam = gleam * gleam

		var pos := _uv_to_px(s["uv"], r)
		var sz := float(s["size"]) * scale_k * (0.65 + 0.55 * gleam)
		var col: Color = s["tint"]

		_draw_soft_glow(pos, sz * 1.9, Color(col.r, col.g, col.b, gleam * 0.48))
		_draw_soft_glow(pos, sz * 0.75, Color(1.0, 1.0, 1.0, gleam * 0.90))

		if bool(s["glint"]) and gleam > 0.22:
			var ray_len := sz * (1.5 + 1.4 * gleam)
			var w := maxf(1.0, 1.2 * scale_k)
			var ray_col := Color(col.r, col.g, col.b, gleam * 0.52)
			draw_line(pos - Vector2(ray_len, 0.0), pos + Vector2(ray_len, 0.0), ray_col, w, true)
			draw_line(pos - Vector2(0.0, ray_len), pos + Vector2(0.0, ray_len), ray_col, w, true)


func _draw_embers(r: Rect2, scale_k: float) -> void:
	for em in _embers:
		var progress := clampf(float(em["age"]) / float(em["life"]), 0.0, 1.0)
		var fade_in := smoothstep(0.0, 0.10, progress)
		var fade_out := 1.0 - smoothstep(0.45, 1.0, progress)
		var shimmer := 0.65 + 0.35 * sin(_time * 13.5 + float(em["phase"]))
		var alpha := fade_in * fade_out * shimmer
		if alpha <= 0.02:
			continue

		var uv: Vector2 = em["uv"]
		var pos := _uv_to_px(uv, r)
		var sz := float(em["size"]) * scale_k * (1.0 - progress * 0.52)
		var col := Color(1.0, 0.34, 0.05, 1.0).lerp(Color(1.0, 0.88, 0.42, 1.0), float(em["hot"]) * (1.0 - progress * 0.7))

		# Subtle motion-streak tail following the rising ember for natural spark look
		var curl := sin(_time * float(em["curl_freq"]) + float(em["phase"])) * float(em["curl_amp"])
		var vel_px := Vector2((float(em["vx"]) + curl) * r.size.x, -float(em["vy"]) * r.size.y)
		var tail := pos - vel_px * 0.055
		draw_line(tail, pos, Color(col.r, col.g, col.b, alpha * 0.55), maxf(1.0, sz * 0.38), true)
		_draw_soft_glow(pos, sz * 1.4, Color(col.r, col.g, col.b, alpha * 0.45))
		_draw_soft_glow(pos, sz * 0.52, Color(1.0, 0.96, 0.78, alpha * 0.95))


func _draw_fireflies(r: Rect2, scale_k: float) -> void:
	for ff in _fireflies:
		var base: Vector2 = ff["base"]
		var amp: Vector2 = ff["amp"]
		var uv := base + Vector2(
			sin(_time * float(ff["fx"]) + float(ff["px"])) * amp.x,
			cos(_time * float(ff["fy"]) + float(ff["py"])) * amp.y
		)
		var pos := _uv_to_px(uv, r)

		# Calm firefly rhythm: rests dark for ~45% of cycle, then gently glows and fades
		var period: float = ff["blink_period"]
		var phase := fmod(_time + float(ff["blink_offset"]), period) / period
		if phase > 0.55:
			continue
		var glow := pow(sin((phase / 0.55) * PI), 1.6)
		if glow < 0.02:
			continue

		var rad := float(ff["radius"]) * scale_k * (0.78 + 0.32 * glow)
		var col: Color = ff["col"]

		_draw_soft_glow(pos, rad * 1.6, Color(col.r, col.g, col.b, glow * 0.52))
		_draw_soft_glow(pos, rad * 0.52, Color(1.0, 0.98, 0.82, glow * 0.95))
