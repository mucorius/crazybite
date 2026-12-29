extends AudioStreamPlayer

# reelsound2.wav, native pitch. TICKS contains isolated teeth, RUN holds
# the shorter decays recorded at medium and fast spool speeds, in that order.
const TICKS := preload("res://assets/audio/drag_tick.wav")
const RUN := preload("res://assets/audio/drag_run.wav")
const VARIANTS := 12
var _banks: Array[PackedFloat32Array] = []
var _tails := PackedFloat32Array()
var _buffer := PackedVector2Array()
var _head := 0
var _phase := 0.
var _rate := 0.
var _response: float
var _variant := 0
var _variation := RandomNumberGenerator.new()
var _silent_frames := 0
var _drain_frames: int


func _pcm(clip: AudioStreamWAV) -> PackedFloat32Array:
	assert(clip.format == AudioStreamWAV.FORMAT_16_BITS and not clip.stereo)
	var data := clip.data
	var samples := PackedFloat32Array()
	samples.resize(data.size() >> 1)
	for i in samples.size():
		samples[i] = data.decode_s16(2*i) / 32768.
	return samples


func _ready() -> void:
	assert(TICKS.mix_rate == RUN.mix_rate)
	var run := _pcm(RUN)
	var split := roundi(.028 * RUN.mix_rate) * VARIANTS
	_banks = [_pcm(TICKS), run.slice(0,split), run.slice(split)]
	for bank in _banks: assert(bank.size() % VARIANTS == 0)
	_tails.resize(_banks[0].size() / VARIANTS)
	_response = 1. - exp(-1. / (.018 * TICKS.mix_rate))
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = TICKS.mix_rate
	generator.buffer_length = .06
	_drain_frames = _tails.size() + ceili(generator.buffer_length*TICKS.mix_rate)
	stream = generator


func _strike() -> void:
	# Gradually change the mix of strokes, always playing one real tooth per click.
	var pick := _variation.randf()
	var bank := 0
	if pick < smoothstep(13.,24.,_rate): bank = 1
	if pick < smoothstep(34.,62.,_rate): bank = 2
	var strokes := _banks[bank]
	var length := strokes.size() / VARIANTS
	_variant = (_variant + _variation.randi_range(1, VARIANTS-1)) % VARIANTS
	var start := _variant * length
	# Limit energy per second so a hard run stays behind the river ambience.
	var gain := sqrt(13. / maxf(13., _rate))
	for j in length:
		_tails[(_head+j) % _tails.size()] += strokes[start+j] * gain


func drive(clicks_per_second: float, gain: float) -> void:
	if gain <= 0. or (clicks_per_second <= 0. and _silent_frames >= _drain_frames):
		if playing: stop()
		return
	if not playing:
		if clicks_per_second <= 0.: return
		_tails.fill(0.)
		_phase = 1.
		_rate = clicks_per_second
		play()
	volume_linear = gain
	var playback := get_stream_playback() as AudioStreamGeneratorPlayback
	var frames := playback.get_frames_available()
	if frames == 0: return
	_buffer.resize(frames)
	if clicks_per_second > 0.:
		if _silent_frames > 0:
			_phase = 1.
			_rate = clicks_per_second
		_silent_frames = 0
	else:
		# Let the last tooth ring out without triggering any more hits.
		_silent_frames += frames
	for i in frames:
		if clicks_per_second > 0.:
			_rate += (clicks_per_second - _rate) * _response
			if _phase >= 1.:
				_phase -= 1.
				_strike()
				_phase += _variation.randf_range(-.025,.025)
			_phase += _rate / TICKS.mix_rate
		_buffer[i] = Vector2.ONE * _tails[_head]
		_tails[_head] = 0.
		_head = (_head+1) % _tails.size()
	playback.push_buffer(_buffer)
