extends Node

# The score and shared ambience survive scene changes and all overlay menus.
const LOOPS := {
	"music": preload("res://assets/audio/soundtrack.ogg"),
	"fire": preload("res://assets/audio/camp.ogg"),
	"night": preload("res://assets/audio/night.ogg"),
	"rain": preload("res://assets/audio/rain.ogg"),
	"river": preload("res://assets/audio/river.ogg"),
	"rapids": preload("res://assets/audio/stream.ogg"),
	"shore": preload("res://assets/audio/shore.ogg"),
}

# Relative gains before the player's music and nature volume controls.
const MIXES := {
	"camp": {"music": .205, "fire": .35, "night": .16, "shore": .16},
	"map": {"music": .18, "river": .31},
	"svitiaz": {"music": .135, "shore": .47, "river": .18},
	"dnipro": {"music": .135, "river": .52, "shore": .13},
	"tisza": {"music": .13, "rapids": .44, "river": .15},
}

var _players: Dictionary[String, AudioStreamPlayer] = {}
var _mix: Dictionary = {}
var _outdoors := false
var _splash := AudioStreamPlayer.new()
var _throw := AudioStreamPlayer.new()
var _ground_hit := AudioStreamPlayer.new()
var _dip := AudioStreamPlayer.new()
var _drag := preload("res://scripts/drag_clicks.gd").new()
var _click_rate := 0.
var _paused := false
var _wind := AudioStreamPlayer.new()
var _soft_wind := AudioStreamPlayer.new()
var _reward := AudioStreamPlayer.new()
var _sale := AudioStreamPlayer.new()
var _purchase := AudioStreamPlayer.new()
var _braid := AudioStreamPlayer.new()
var _bell := AudioStreamPlayer.new()
var _flight_left := 0.
var _cast := AudioStreamPlayer.new()
var _line_out := AudioStreamPlayer.new()
var _effects: Dictionary[AudioStreamPlayer, float] = {}
var _fade_in := 0.
var _music_duck := 1.
var _turns_per_second := 0.
var _wind_rate := 0.


func _ready() -> void:
	for key in LOOPS:
		var player := AudioStreamPlayer.new()
		player.name = key
		player.stream = LOOPS[key]
		player.volume_linear = 0.
		add_child(player)
		_players[key] = player
	_splash.stream = preload("res://assets/audio/plip.ogg")
	_throw.stream = preload("res://assets/audio/groundbait_throw.ogg")
	_ground_hit.stream = preload("res://assets/audio/groundbait_hit1.ogg")
	_dip.stream = preload("res://assets/audio/float_dip.ogg")
	_wind.stream = preload("res://assets/audio/retrieve.ogg")
	_soft_wind.stream = preload("res://assets/audio/retrieve_soft.ogg")
	_soft_wind.volume_linear = 0.
	_wind.volume_linear = 0.
	_reward.stream = preload("res://assets/audio/landed.ogg")
	_sale.stream = preload("res://assets/audio/sale.ogg")
	_purchase.stream = preload("res://assets/audio/purchase.ogg")
	_braid.stream = preload("res://assets/audio/feeder_cast.ogg")
	_bell.stream = preload("res://assets/audio/feeder_bell.ogg")
	_cast.stream = preload("res://assets/audio/rodcast.ogg")
	_line_out.stream = preload("res://assets/audio/spool_out.ogg")
	for player in [_splash,_dip,_reward,_sale,_purchase,_cast,_line_out,_throw,_ground_hit,_braid,_bell]:
		add_child(player)
		_effects[player] = 0.
	add_child(_drag)
	add_child(_wind)
	add_child(_soft_wind)
	Loc.closing.connect(_stop_all)
	Loc.fish_sold.connect(_play_effect.bind(_sale, .27))
	Loc.tackle_purchased.connect(_play_effect.bind(_purchase, .32))
	# Mix after the rig has reported the spool speed for this frame.
	process_priority = 1


func enter(place: String) -> void:
	_stop_effects()
	_mix = MIXES[place]
	_outdoors = place != "map" and place != "camp"


func _play_effect(player: AudioStreamPlayer, level: float, pitch := 1.) -> void:
	if _paused or Loc.sfx_volume <= 0.: return
	_effects[player] = level
	player.volume_linear = level * _gain(Loc.sfx_volume)
	player.pitch_scale = pitch
	player.play()


func cast_rod(power: float, reel: bool) -> void:
	# The rush of air peaks 180 ms into the forward stroke, just before release.
	_play_effect(_cast, lerpf(.12, .225, power), (.95 if reel else 1.) + .06 * power)


func release_line(power: float, flight: float) -> void:
	var pace := clampf(_line_out.stream.get_length() / flight, .92, 1.14)
	_play_effect(_line_out, lerpf(.038, .085, power), pace)


func feeder_release(power: float, flight: float) -> void:
	# Continuous braid hiss, cut by line contact rather than pitch-stretching
	# the short float sample. Release and impact share the flight clock.
	_flight_left = flight
	_play_effect(_braid, lerpf(.20,.36,power))


func feeder_hit(distance_m: int, grams: int) -> void:
	_braid.stop()
	_play_effect(_ground_hit,(.49 + grams*.0016)/(1. + .021*distance_m),1.02-grams*.0008)


func ring_bell() -> void:
	_play_effect(_bell,.29)


func silence_bell() -> void:
	_bell.stop()


func splash(distance_m: int, weight: float) -> void:
	_line_out.stop()
	_play_effect(_splash, (.58 + .08 * weight) / (1. + distance_m * .042), 1.08 - .065 * weight)


func fish_splash(distance_m: float) -> void:
	_play_effect(_ground_hit,.42/(1.+.05*distance_m),1.12)


func throw_groundbait() -> void:
	_play_effect(_throw, .17)


func groundbait_hit(distance_m: int) -> void:
	# The hand is close to us. Only the impact recedes with casting distance.
	_play_effect(_ground_hit, .64 / (1. + .052 * distance_m))


func studio_bubbles(landing: bool) -> void:
	# Two short water cues follow the fish, through the normal SFX volume.
	if landing:
		_play_effect(_splash, .43, 1.13)
	else:
		_play_effect(_dip, .47, 1.1)


func float_dip(distance_m: int, heavy_float: bool) -> void:
	_play_effect(_dip, .40/(1.+distance_m*.026), .81 if heavy_float else .94)


func reel_drag(clicks_per_second: float) -> void:
	if not _paused: _click_rate = clicks_per_second


func retrieve(turns_per_second: float) -> void:
	if not _paused: _turns_per_second = turns_per_second


func landed() -> void:
	_play_effect(_reward, .19)


func _mix_reel(delta: float, volume: float) -> void:
	# Rotation is separate from the drag, which can run with a stationary handle.
	var rate := clampf(_turns_per_second / preload("res://scripts/tackle.gd").HANDLE_RPS,0.,1.)
	_turns_per_second = 0.
	_wind_rate = lerpf(_wind_rate, rate, 1.-exp(-delta*15.))
	# Crossfade the softer and more pronounced stretches of reelsound1.wav.
	var fast := smoothstep(.27,.73,_wind_rate)
	var level := volume * .63 * (.031 + .049*sqrt(_wind_rate)) if rate > 0. else 0.
	if _click_rate > 0.: level *= .35
	_mix_wind(_soft_wind, level * sqrt(1.-fast), .90+.22*_wind_rate, delta)
	_mix_wind(_wind, level * sqrt(fast), .82+.23*_wind_rate, delta)


func _mix_wind(player: AudioStreamPlayer, target: float, pitch: float, delta: float) -> void:
	if not player.playing and target < .001: return
	var level := lerpf(player.volume_linear, target, 1.-exp(-delta*36.))
	if Loc.sfx_volume <= 0. or (target < .001 and level < .002):
		player.stop()
		player.volume_linear = 0.
	else:
		player.pitch_scale = pitch
		player.volume_linear = level
		if not player.playing: player.play(randf() * player.stream.get_length())


func _stop_effects() -> void:
	_turns_per_second = 0.
	_wind_rate = 0.
	for player in [_soft_wind, _wind]:
		player.stop()
		player.volume_linear = 0.
	for player in _effects:
		player.stop()
	_click_rate = 0.
	_drag.stop()


func _gain(percent: float) -> float:
	return pow(clampf(percent * .01, 0., 1.), 1.5)


func _process(delta: float) -> void:
	if _paused or _mix.is_empty():
		return
	# A rig must report actual line payout every frame to keep the sound going.
	var sfx := _gain(Loc.sfx_volume)
	_mix_reel(delta,sfx)
	_flight_left = maxf(0.,_flight_left-delta)
	var foreground := false
	for player in _effects:
		if player.playing:
			player.volume_linear = _effects[player] * sfx
			if player == _braid: player.volume_linear *= smoothstep(.0,.13,_flight_left)
			foreground = sfx > 0.
	# Let the foreground breathe, then ease the score back in between actions.
	var target := .68 if foreground else 1.
	_music_duck = lerpf(_music_duck, target, 1. - exp(-delta * (18. if foreground else 2.6)))
	_drag.drive(_click_rate, .046*sfx)
	_click_rate = 0.
	var rain := Loc.rain_intensity if _outdoors else 0.
	_fade_in = minf(_fade_in + delta, 2.4)
	var nature := _gain(Loc.ambience_volume) * smoothstep(0., .95, _fade_in)
	var music := _gain(Loc.music_volume) * smoothstep(.3, 2.4, _fade_in) * _music_duck
	for key in _players:
		var level: float = _mix.get(key, 0.)
		if key == "rain":
			level = .50 * rain
		elif key == "night" and _outdoors:
			level = .22 * Loc.night_factor * (1. - .86 * rain)
		elif key != "music":
			level *= 1. - .38 * rain
		var gain := music if key == "music" else nature
		_fade(_players[key], level * gain, delta, gain == 0.)


func _fade(player: AudioStreamPlayer, target: float, delta: float, muted: bool) -> void:
	var current := player.volume_linear
	if target <= .0001 and not player.playing:
		return
	# A quick mute for the controls, slower crossfades between locations.
	var blend := 1. - exp(-delta * (38. if muted else 3.4))
	var level := lerpf(current, target, blend)
	if level < .0001 and target <= .0001:
		player.stop()
		player.volume_linear = 0.
		return
	player.volume_linear = level
	if not player.playing:
		player.play()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		_paused = what == NOTIFICATION_APPLICATION_PAUSED
		for player in _players.values():
			player.stream_paused = _paused
		if _paused:
			_stop_effects()
			_fade_in = 0.
			for player in _players.values():
				player.volume_linear = 0.


func _stop_all() -> void:
	_paused = true
	for player in _players.values():
		player.stop()
	_stop_effects()


func _exit_tree() -> void:
	_stop_all()
