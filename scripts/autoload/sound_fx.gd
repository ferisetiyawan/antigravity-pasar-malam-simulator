extends Node

## Pure-GDScript Procedural Sound Effect Synthesizer
## Generates lightweight WAV clips at startup so the Android APK has crisp, authentic carnival audio
## with zero external binary dependencies or missing resource paths.

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var muted := false

func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_generate_all_sfx()

func play(sfx_name: String, pitch_jitter: float = 0.06, volume_db: float = -4.0) -> void:
	if muted or not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.volume_db = volume_db
	p.play()

func _generate_all_sfx() -> void:
	_streams["coin"] = _make_tone_seq([880.0, 1320.0], 0.08, "sine", 0.35)
	_streams["ticket"] = _make_noise_burst(0.09, 0.25, 0.6)
	_streams["wrench"] = _make_tone_seq([420.0, 620.0, 510.0], 0.06, "square", 0.22)
	_streams["fuel"] = _make_sweep(260.0, 480.0, 0.28, "sine", 0.28)
	_streams["clean"] = _make_sweep(550.0, 950.0, 0.16, "triangle", 0.22)
	_streams["blackout"] = _make_sweep(340.0, 55.0, 0.55, "sawtooth", 0.36)
	_streams["power_on"] = _make_sweep(90.0, 440.0, 0.42, "sawtooth", 0.26)
	_streams["scream"] = _make_sweep(680.0, 1280.0, 0.38, "triangle", 0.32)
	_streams["vomit"] = _make_sweep(220.0, 95.0, 0.30, "sawtooth", 0.30)
	_streams["bonk"] = _make_sweep(320.0, 110.0, 0.14, "square", 0.34)
	_streams["camera"] = _make_noise_burst(0.06, 0.38, 0.9)
	_streams["alert"] = _make_tone_seq([740.0, 540.0, 740.0], 0.10, "square", 0.24)
	_streams["jingle"] = _make_tone_seq([523.25, 659.25, 783.99, 1046.5], 0.11, "triangle", 0.28)
	_streams["click"] = _make_tone_seq([700.0], 0.04, "sine", 0.20)
	_streams["buy"] = _make_tone_seq([523.25, 783.99, 1046.5], 0.09, "sine", 0.30)

func _make_tone_seq(freqs: Array, note_dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var samples_per_note := int(rate * note_dur)
	var total := samples_per_note * freqs.size()
	var buf := PackedByteArray()
	buf.resize(total * 2)
	var idx := 0
	for f_val in freqs:
		var freq: float = float(f_val)
		for i in range(samples_per_note):
			var t: float = float(i) / float(rate)
			var env: float = 1.0 - (float(i) / float(samples_per_note))
			var sample: float = _sample_wave(wave, freq * t) * amp * env
			var s16: int = clampi(int(sample * 32767.0), -32768, 32767)
			buf.encode_s16(idx * 2, s16)
			idx += 1
	return _wrap_wav(buf, rate)

func _make_sweep(f_start: float, f_end: float, dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var total := int(rate * dur)
	var buf := PackedByteArray()
	buf.resize(total * 2)
	var phase := 0.0
	for i in range(total):
		var u: float = float(i) / float(max(1, total - 1))
		var freq: float = lerpf(f_start, f_end, u)
		phase += freq / float(rate)
		var env: float = sin(u * PI) * 0.7 + (1.0 - u) * 0.3
		var sample: float = _sample_wave(wave, phase) * amp * env
		var s16: int = clampi(int(sample * 32767.0), -32768, 32767)
		buf.encode_s16(i * 2, s16)
	return _wrap_wav(buf, rate)

func _make_noise_burst(dur: float, amp: float, decay_pow: float) -> AudioStreamWAV:
	var rate := 22050
	var total := int(rate * dur)
	var buf := PackedByteArray()
	buf.resize(total * 2)
	for i in range(total):
		var u: float = float(i) / float(max(1, total - 1))
		var env: float = pow(1.0 - u, decay_pow)
		var sample: float = randf_range(-1.0, 1.0) * amp * env
		var s16: int = clampi(int(sample * 32767.0), -32768, 32767)
		buf.encode_s16(i * 2, s16)
	return _wrap_wav(buf, rate)

func _sample_wave(wave: String, cycles: float) -> float:
	var frac: float = cycles - floor(cycles)
	match wave:
		"square":
			return 1.0 if frac < 0.5 else -1.0
		"sawtooth":
			return 2.0 * frac - 1.0
		"triangle":
			return 4.0 * absf(frac - 0.5) - 1.0
		_:
			return sin(cycles * TAU)

func _wrap_wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
