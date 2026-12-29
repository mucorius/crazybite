extends SceneTree

# Periodic value noise. R stores four octaves for the map, G two for the camp.
# Run once with godot --headless --script tools/bake_menu_noise.gd.
const SIDE := 256
const PERIOD := 16

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 87927
	var grid := PackedFloat32Array()
	for i in PERIOD * PERIOD:
		grid.append(rng.randf())
	var data := Image.create(SIDE, SIDE, false, Image.FORMAT_RGB8)
	for y in SIDE:
		for x in SIDE:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * (float(PERIOD) / SIDE)
			var a := _noise(grid, p)
			var b := _noise(grid, p * 2.0 + Vector2(13.1, 7.7))
			var c := _noise(grid, p * 4.0)
			var d := _noise(grid, p * 8.0)
			data.set_pixel(x, y, Color(0.52*a + 0.26*b + 0.13*c + 0.065*d, 0.62*a + 0.38*b, 0.0))
	quit(data.save_png("res://assets/ui/mist_lut.png"))

func _noise(grid: PackedFloat32Array, p: Vector2) -> float:
	var u := p - p.floor()
	u = u * u * (Vector2(3, 3) - 2.0 * u)
	var x := int(p.x) % PERIOD
	var next := (x + 1) % PERIOD
	var y := int(p.y) % PERIOD * PERIOD
	var row := (int(p.y) + 1) % PERIOD * PERIOD
	return lerpf(lerpf(grid[y+x], grid[y+next], u.x), lerpf(grid[row+x], grid[row+next], u.x), u.y)
