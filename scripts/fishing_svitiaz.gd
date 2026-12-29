extends "res://scripts/fishing_location.gd"

const DAY := preload("res://assets/backgrounds/svitiaz_day.png")
const DAWN := preload("res://assets/backgrounds/svitiaz_dawn.png")
const SUNSET := preload("res://assets/backgrounds/svitiaz_sunset.png")
const NIGHT := preload("res://assets/backgrounds/svitiaz_night.png")
const WATER := preload("res://shaders/svitiaz_water.gdshader")
const FULL_DAY_START := Loc.DAY_START + 120
const SUNSET_PEAK := Loc.NIGHT_START - Loc.TWILIGHT_MINUTES
const FULL_DAY_END := SUNSET_PEAK - 120

var _daylight := -1.0


func _setup_location() -> void:
	_set_landscape(DAY, NIGHT, WATER, "spot_svitiaz_name", DAY.get_size())
	_water_mat.set_shader_parameter("caustics", preload("res://assets/textures/water_caustics_seamless.png"))


func _update_clock(minutes: int) -> void:
	super(minutes)
	# Swap the low-sun painting only when hidden by full daylight or night.
	_water_mat.set_shader_parameter("low_sun", SUNSET if minutes >= 12 * 60 else DAWN)
	set_process((minutes >= Loc.DAY_START and minutes < FULL_DAY_START)
			or (minutes >= FULL_DAY_END and minutes < SUNSET_PEAK))
	_update_daylight()


func _process(_delta: float) -> void:
	_update_daylight()


func _update_daylight() -> void:
	var level := smoothstep(Loc.DAY_START, FULL_DAY_START, Loc.exact_minutes)
	level *= 1.0 - smoothstep(FULL_DAY_END, SUNSET_PEAK, Loc.exact_minutes)
	if level != _daylight:
		_daylight = level
		_water_mat.set_shader_parameter("daylight_weight", level)


func _apply_visual_settings() -> void:
	_water_mat.set_shader_parameter("motion", Loc.visual_effects_enabled)
