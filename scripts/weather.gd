extends RefCounted

# A forecast is a function of elapsed game time. Entering a scene, loading
# a save or changing graphics settings must never reroll the weather.
enum Mode { AUTO, CLEAR, RAIN }
const PERIOD := 180
const FADE := 5.0

var seed_value := randi()
var _period := -1
var _start := 0.0
var _duration := 0.0
var _strength := 0.0


func rain_at(game_minutes: float) -> float:
	var shifted := game_minutes + seed_value % PERIOD
	var period := floori(shifted / PERIOD)
	if period != _period:
		_period = period
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2i(seed_value, period))
		_duration = rng.randf_range(42.0, 94.0)
		_start = period * PERIOD + rng.randf_range(0.0, PERIOD - _duration)
		_strength = rng.randf_range(0.58, 1.0) if rng.randf() < 0.74 else 0.0
	var age := shifted - _start
	if _strength == 0.0 or age <= 0.0 or age >= _duration:
		return 0.0
	return _strength * smoothstep(0.0, FADE, minf(age, _duration - age))
