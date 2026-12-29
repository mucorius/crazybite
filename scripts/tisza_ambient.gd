class_name TiszaAmbient
extends Control

## Living mountain river atmospheric particles:
## - Foreshortened painterly whitewater wavelet crests gliding swiftly downstream
## - Sunlit golden water-sparkle glints drifting downstream along the Tisza rapids
## - Subtle floating morning pollen/sunbeam motes in the forest air
## - Occasional natural leaf drifting briskly down the current with flat perspective ripple

var bg_rect_provider: Callable

var _time: float = 0.0
var _glow_tex: ImageTexture
var _rng := RandomNumberGenerator.new()
var _wavelets: Array[Dictionary] = []
var _glints: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _leaves: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_glow_tex = _create_glow_tex(32)
	_init_wavelets()
	_init_glints()
	_init_motes()
	_init_leaves()


func _process(delta: float) -> void:
	_time += delta
	_update_wavelets(delta)
	_update_glints(delta)
	_update_leaves(delta)
	queue_redraw()


func _create_glow_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(x - half, y - half).length() / half
			if d >= 1.0:
				img.set_pixel(x, y, Color(1, 1, 1, 0))
			else:
				var a := exp(-d * d * 5.0) * (1.0 - smoothstep(0.68, 1.0, d))
				img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _get_bg_rect() -> Rect2:
	if bg_rect_provider.is_valid():
		return bg_rect_provider.call()
	return Rect2(Vector2.ZERO, size)


func _uv_to_px(uv: Vector2, r: Rect2) -> Vector2:
	return r.position + Vector2(uv.x * r.size.x, uv.y * r.size.y)


# River channel bounds in normalized background UV at depth p in [0, 1]
func _river_uv(p: float, lane: float) -> Vector2:
	var left_u := lerpf(0.06, 0.44, pow(p, 1.25))
	var right_u := lerpf(0.42, 0.97, clampf(p * 2.1, 0.0, 1.0))
	var u := lerpf(left_u, right_u, clampf(lane, 0.04, 0.96))
	var v := 0.515 + p * 0.455
	return Vector2(u, v)


# ---------------------------------------------------------------------------
# 1. Foreshortened horizontal-curved painterly wavelet crests riding downstream
# ---------------------------------------------------------------------------
func _init_wavelets() -> void:
	for i in range(34):
		_wavelets.append(_spawn_wavelet(true))


func _spawn_wavelet(random_age: bool) -> Dictionary:
	var life := _rng.randf_range(0.95, 2.0)
	var p := _rng.randf_range(0.04, 0.90)
	var lane := _rng.randf_range(0.08, 0.92)
	return {
		"p": p,
		"lane": lane,
		"speed": _rng.randf_range(0.15, 0.25),
		"age": _rng.randf_range(0.0, life) if random_age else 0.0,
		"life": life,
		"span": _rng.randf_range(16.0, 38.0),
		"thick": _rng.randf_range(1.4, 2.8),
		"bow": _rng.randf_range(2.0, 5.5),
		"phase": _rng.randf_range(0.0, TAU),
		"alpha": _rng.randf_range(0.18, 0.36),
	}


func _update_wavelets(delta: float) -> void:
	for i in range(_wavelets.size()):
		var wv: Dictionary = _wavelets[i]
		wv["age"] = float(wv["age"]) + delta
		var p: float = float(wv["p"])
		p += float(wv["speed"]) * (0.28 + 1.55 * p) * delta
		if float(wv["age"]) >= float(wv["life"]) or p > 0.98:
			_wavelets[i] = _spawn_wavelet(false)
		else:
			wv["p"] = p


# ---------------------------------------------------------------------------
# 2. Downstream sparkling water glints
# ---------------------------------------------------------------------------
func _init_glints() -> void:
	for i in range(26):
		_glints.append(_spawn_glint(true))


func _spawn_glint(random_age: bool) -> Dictionary:
	var life := _rng.randf_range(0.9, 1.9)
	var p := _rng.randf_range(0.06, 0.90)
	var lane := _rng.randf_range(0.12, 0.90)
	return {
		"p": p,
		"lane": lane,
		"speed": _rng.randf_range(0.13, 0.22),
		"age": _rng.randf_range(0.0, life) if random_age else 0.0,
		"life": life,
		"size": _rng.randf_range(3.2, 6.8),
		"phase": _rng.randf_range(0.0, TAU),
	}


func _update_glints(delta: float) -> void:
	for i in range(_glints.size()):
		var g: Dictionary = _glints[i]
		g["age"] = float(g["age"]) + delta
		var p: float = float(g["p"])
		p += float(g["speed"]) * (0.30 + 1.55 * p) * delta
		if float(g["age"]) >= float(g["life"]) or p > 0.98:
			_glints[i] = _spawn_glint(false)
		else:
			g["p"] = p


# ---------------------------------------------------------------------------
# 3. Sunlit morning air pollen/dust motes
# ---------------------------------------------------------------------------
func _init_motes() -> void:
	for i in range(18):
		_motes.append({
			"base": Vector2(_rng.randf_range(0.08, 0.92), _rng.randf_range(0.14, 0.64)),
			"amp": Vector2(_rng.randf_range(0.016, 0.038), _rng.randf_range(0.008, 0.022)),
			"fx": _rng.randf_range(0.26, 0.56),
			"fy": _rng.randf_range(0.30, 0.64),
			"px": _rng.randf_range(0.0, TAU),
			"py": _rng.randf_range(0.0, TAU),
			"radius": _rng.randf_range(4.0, 8.2),
			"alpha": _rng.randf_range(0.22, 0.44),
		})


# ---------------------------------------------------------------------------
# 4. Small natural leaves drifting briskly down the Tisza current
# ---------------------------------------------------------------------------
func _init_leaves() -> void:
	for i in range(3):
		_leaves.append(_spawn_leaf(true))


func _spawn_leaf(random_progress: bool) -> Dictionary:
	var p := _rng.randf_range(0.05, 0.85) if random_progress else 0.02
	return {
		"p": p,
		"lane": _rng.randf_range(0.24, 0.78),
		"speed": _rng.randf_range(0.14, 0.21),
		"wobble_f": _rng.randf_range(2.2, 3.6),
		"phase": _rng.randf_range(0.0, TAU),
		"rot": _rng.randf_range(0.0, TAU),
		"rot_spd": _rng.randf_range(-1.5, 1.5),
		"col": Color(0.34, 0.48, 0.19, 0.88).lerp(Color(0.62, 0.46, 0.20, 0.88), _rng.randf()),
	}


func _update_leaves(delta: float) -> void:
	for i in range(_leaves.size()):
		var lf: Dictionary = _leaves[i]
		var p: float = float(lf["p"])
		p += float(lf["speed"]) * (0.28 + 1.45 * p) * delta
		lf["rot"] = float(lf["rot"]) + float(lf["rot_spd"]) * delta
		if p > 1.02:
			_leaves[i] = _spawn_leaf(false)
		else:
			lf["p"] = p


# ---------------------------------------------------------------------------
# Draw
# ---------------------------------------------------------------------------
func _draw() -> void:
	var r := _get_bg_rect()
	var sk := r.size.x / 1080.0

	# 1. Foreshortened horizontal-curved painterly wavelet crests
	for wv in _wavelets:
		var prog := clampf(float(wv["age"]) / float(wv["life"]), 0.0, 1.0)
		var fade := sin(prog * PI)
		if fade < 0.04:
			continue
		var p: float = float(wv["p"])
		var lane: float = float(wv["lane"])
		var uv := _river_uv(p, lane)
		var pos := _uv_to_px(uv, r)
		var persp := 0.42 + 1.05 * p
		var half_span := float(wv["span"]) * sk * persp
		var bow := float(wv["bow"]) * sk * persp * (0.65 + 0.35 * sin(_time * 4.5 + float(wv["phase"])))
		# Gently tilted slightly across the curved river current (matching painted ripples!)
		var tilt := 0.08 * (lane - 0.35)
		var dx := Vector2(cos(tilt), sin(tilt)) * half_span
		var pt0 := pos - dx
		var ptm := pos + Vector2(0.0, bow)
		var pt1 := pos + dx

		var warm_t := clampf(1.0 - lane * 1.2, 0.0, 1.0)
		var base_col := Color(0.86, 0.94, 0.95).lerp(Color(1.0, 0.90, 0.76), warm_t)
		var a := fade * float(wv["alpha"]) * (0.55 + 0.45 * p)
		var th := float(wv["thick"]) * sk * (0.55 + 0.75 * p)
		var pts := PackedVector2Array([pt0, ptm, pt1])
		var cols := PackedColorArray([
			Color(base_col.r, base_col.g, base_col.b, 0.0),
			Color(base_col.r, base_col.g, base_col.b, a),
			Color(base_col.r, base_col.g, base_col.b, 0.0),
		])
		draw_polyline_colors(pts, cols, maxf(1.0, th), true)

	# 2. Floating leaves with subtle flat perspective water ripple
	for lf in _leaves:
		var p: float = float(lf["p"])
		var wobble := sin(_time * float(lf["wobble_f"]) + float(lf["phase"])) * 0.032
		var uv := _river_uv(p, float(lf["lane"]) + wobble)
		var pos := _uv_to_px(uv, r)
		var fade := smoothstep(0.03, 0.14, p) * (1.0 - smoothstep(0.88, 1.0, p))
		var sz := (4.2 + 8.5 * p) * sk
		var col: Color = lf["col"]
		col.a *= fade
		# Flat foreshortened perspective oval wake (squashed vertically 0.36x)
		var wake_pts := PackedVector2Array()
		var segs := 14
		for k in range(segs + 1):
			var a_rad := TAU * float(k) / float(segs)
			wake_pts.append(pos + Vector2(cos(a_rad) * sz * 1.45, sin(a_rad) * sz * 0.50))
		draw_polyline(wake_pts, Color(0.92, 0.96, 0.98, 0.16 * fade), maxf(1.0, 1.2 * sk), true)
		var ang: float = float(lf["rot"])
		var dir := Vector2(cos(ang), sin(ang) * 0.55)
		draw_line(pos - dir * sz * 0.55, pos + dir * sz * 0.55, col, maxf(1.8, sz * 0.45), true)

	# 3. Bright foreshortened water sparkle glints rushing downstream
	for g in _glints:
		var prog := clampf(float(g["age"]) / float(g["life"]), 0.0, 1.0)
		var pulse := sin(prog * PI)
		var twinkle := 0.50 + 0.50 * sin(_time * 12.0 + float(g["phase"]))
		var a := pulse * pulse * twinkle
		if a < 0.05:
			continue
		var p: float = float(g["p"])
		var lane: float = float(g["lane"])
		var uv := _river_uv(p, lane)
		var pos := _uv_to_px(uv, r)
		var sz := float(g["size"]) * sk * (0.55 + 0.90 * p)
		var warm := lane < 0.48
		var tint := Color(1.0, 0.91, 0.75, a * 0.58) if warm else Color(0.88, 0.96, 1.0, a * 0.48)
		var rect := Rect2(pos - Vector2(sz * 2.6, sz * 0.72), Vector2(sz * 5.2, sz * 1.44))
		draw_texture_rect(_glow_tex, rect, false, tint)
		var core := Rect2(pos - Vector2(sz * 0.85, sz * 0.36), Vector2(sz * 1.7, sz * 0.72))
		draw_texture_rect(_glow_tex, core, false, Color(1.0, 0.99, 0.95, a * 0.78))

	# 4. Warm sunlit forest air motes
	for m in _motes:
		var base: Vector2 = m["base"]
		var amp: Vector2 = m["amp"]
		var uv := base + Vector2(
			sin(_time * float(m["fx"]) + float(m["px"])) * amp.x,
			cos(_time * float(m["fy"]) + float(m["py"])) * amp.y
		)
		var pos := _uv_to_px(uv, r)
		var shimmer := 0.55 + 0.45 * sin(_time * 2.0 + float(m["px"]))
		var rad := float(m["radius"]) * sk
		var a := float(m["alpha"]) * shimmer
		var rect := Rect2(pos - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
		draw_texture_rect(_glow_tex, rect, false, Color(1.0, 0.92, 0.72, a))
