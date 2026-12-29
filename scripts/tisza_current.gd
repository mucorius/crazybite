extends RefCounted

# Screen-space streamlines in the 450 x 800 illustration. Each row crosses
# the river from the gravel shelf to the wooded bank. Extra stations beyond
# the picture keep the tangent continuous through the boundaries.
const STATIONS := [
	[Vector2(530, 945), Vector2(570, 833), Vector2(615, 699), Vector2(646, 574), Vector2(672, 454)],
	[Vector2(390, 858), Vector2(441, 765), Vector2(491, 639), Vector2(529, 520), Vector2(560, 446)],
	[Vector2(302, 808), Vector2(360, 701), Vector2(412, 590), Vector2(440, 497), Vector2(459, 434)],
	[Vector2(212, 751), Vector2(274, 649), Vector2(329, 551), Vector2(361, 478), Vector2(391, 429)],
	[Vector2(122, 705), Vector2(190, 594), Vector2(250, 515), Vector2(292, 460), Vector2(320, 421)],
	[Vector2(61, 639), Vector2(114, 548), Vector2(179, 481), Vector2(223, 444), Vector2(254, 413)],
	[Vector2(-1, 618), Vector2(61, 505), Vector2(132, 455), Vector2(179, 431), Vector2(212, 409)],
	[Vector2(-4, 543), Vector2(63, 467), Vector2(111, 436), Vector2(157, 421), Vector2(190, 408)],
	[Vector2(-4, 479), Vector2(72, 439), Vector2(110, 422), Vector2(146, 414), Vector2(180, 406)],
	[Vector2(-4, 438), Vector2(94, 419), Vector2(117, 411), Vector2(145, 407), Vector2(169, 400)],
	[Vector2(-4, 400), Vector2(117, 399), Vector2(130, 397), Vector2(149, 396), Vector2(162, 395)],
	[Vector2(-4, 380), Vector2(126, 381), Vector2(141, 382), Vector2(154, 382), Vector2(162, 381)]
]


static func _cross(row: int, lane: float) -> Vector2:
	var points: Array = STATIONS[clampi(row, 0, STATIONS.size() - 1)]
	var i := mini(floori(lane), 3)
	var a: Vector2 = points[i]
	var b: Vector2 = points[i+1]
	var prev: Vector2 = points[i-1] if i > 0 else a + (a - b)
	var next: Vector2 = points[i+2] if i < 3 else b + (b - a)
	return a.cubic_interpolate(b, prev, next, lane - i)


static func point(s: float, lane: float) -> Vector2:
	var i := floori(s)
	return _cross(i, lane).cubic_interpolate(_cross(i+1, lane), _cross(i-1, lane),
			_cross(i+2, lane), s - i)


static func draw_guides(canvas: Node2D) -> void:
	for lane: float in [0.35, 1.04, 1.95, 2.87, 3.73]:
		var path := PackedVector2Array()
		var length := 0.0
		var gap := 0.0
		for i in range(60, 476):
			var p := point(i / 50.0, lane)
			if p.x < 52 or p.x > 402 or p.y > 785 or p.y < 410:
				path.clear()
				length = 0.0
				gap = 0.0
				continue
			if gap > 0:
				gap -= p.distance_to(path[-1])
				path[0] = p
				continue
			if not path.is_empty():
				length += p.distance_to(path[-1])
			path.append(p)
			if length < lerpf(34.0, 83.0, smoothstep(410, 710, p.y)):
				continue
			var dir := (p - path[-3]).normalized()
			var scale := lerpf(0.7, 1.0, smoothstep(410, 580, p.y))
			var head := PackedVector2Array([p - dir.rotated(0.48)*10*scale, p, p - dir.rotated(-0.48)*10*scale])
			for line in [path, head]:
				canvas.draw_polyline(line, Color(0.03, 0.10, 0.11, 0.72), 4.2*scale, true)
				canvas.draw_polyline(line, Color("ffe9ab"), 2.0*scale, true)
			path = PackedVector2Array([p])
			length = 0.0
			gap = 16.0


# Rasterize the same channel grid once, at two design pixels per texel.
# RG = screen velocity (design pixels/s), B = cross-river fraction,
# A = travel time. The sign of velocity comes only from increasing station.
static var _field: ImageTexture
const GRID := Vector2(225, 200)
const LANE_STEPS := 24
const SUBDIVISIONS := 6
const ORIGIN := Vector2(0, 400)


static func texture() -> ImageTexture:
	if _field:
		return _field
	var data := Image.create(int(GRID.x), int(GRID.y), false, Image.FORMAT_RGBAH)
	var previous := PackedVector2Array()
	var values := PackedColorArray()
	for col in LANE_STEPS + 1:
		var lane := 4.0 * col / LANE_STEPS
		var elapsed := 0.0
		var last_point := Vector2.ZERO
		var last_speed := 0.0
		var pts := PackedVector2Array()
		var attrs := PackedColorArray()
		for row in (STATIONS.size() - 1) * SUBDIVISIONS + 1:
			var s := float(row) / SUBDIVISIONS
			var p := point(s, lane)
			var next := point(minf(STATIONS.size() - 1, s + 0.01), lane)
			var direction := (next - point(maxf(0.0, s - 0.01), lane)).normalized()
			# Narrow projected motion near the horizon. The fast core swings
			# toward the outside of the bend, away from the shallow gravel.
			var fraction := lane * 0.25
			var core := 0.54 - 0.16 * smoothstep(4.0, 7.5, s)
			var width := core if fraction < core else 1.0 - core
			var side := absf(fraction - core) / width
			var speed := (4.1 + 15.7 * smoothstep(390, 750, p.y) + 4.6 * smoothstep(155, 440, p.x))
			speed *= 1.0 - 0.58 * pow(side, 2.4)
			var v := direction * speed
			if row > 0:
				elapsed += p.distance_to(last_point) * 2.0 / (speed + last_speed)
			last_point = p
			last_speed = speed
			pts.append((p - ORIGIN) * 0.5)
			attrs.append(Color(v.x, v.y, fraction, elapsed))
			if col > 0 and row > 0:
				_triangle(data, previous[row-1], pts[row-1], pts[row], values[row-1], attrs[row-1], attrs[row])
				_triangle(data, previous[row-1], pts[row], previous[row], values[row-1], attrs[row], values[row])
		previous = pts
		values = attrs
	_field = ImageTexture.create_from_image(data)
	return _field


static func _triangle(data: Image, a: Vector2, b: Vector2, c: Vector2, va: Color, vb: Color, vc: Color) -> void:
	var ab := b - a
	var ac := c - a
	var det := ab.cross(ac)
	if absf(det) < 0.00001:
		return
	var lo := a.min(b).min(c).floor().max(Vector2.ZERO)
	var hi := a.max(b).max(c).ceil().min(GRID)
	for y in range(int(lo.y), int(hi.y)):
		for x in range(int(lo.x), int(hi.x)):
			var d := Vector2(x + 0.5, y + 0.5) - a
			var u := d.cross(ac) / det
			var v := ab.cross(d) / det
			if u >= -0.0001 and v >= -0.0001 and u + v <= 1.0001:
				data.set_pixel(x, y, va * (1.0 - u - v) + vb * u + vc * v)
