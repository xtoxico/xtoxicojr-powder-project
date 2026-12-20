class_name SoundFX
extends Node

## Generador procedural de efectos de sonido retro + sintetizador musical (escala Do-Do+).

const SAMPLE_RATE: int = 22050
const NOTE_FREQS: Array[float] = [523.25, 587.33, 659.25, 698.46, 783.99, 880.00, 987.77, 1046.50]

var enabled: bool = true
var master_volume: float = 0.85


func set_master_volume(vol: float) -> void:
	master_volume = clampf(vol, 0.0, 1.0)
	var db: float = -80.0 if master_volume <= 0.01 else linear_to_db(master_volume) - 4.0
	for p in _players:
		p.volume_db = db

var _boom_stream: AudioStreamWAV
var _pop_stream: AudioStreamWAV
var _sizzle_stream: AudioStreamWAV
var _spark_stream: AudioStreamWAV
var _tick_stream: AudioStreamWAV
var _note_streams: Array[AudioStreamWAV] = []

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _cooldowns: Dictionary = {}


func _ready() -> void:
	_boom_stream = _make_boom()
	_pop_stream = _make_pop()
	_sizzle_stream = _make_sizzle()
	_spark_stream = _make_spark()
	_tick_stream = _make_tick()

	for freq in NOTE_FREQS:
		_note_streams.append(_make_note(freq))

	for _i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)


func _process(delta: float) -> void:
	for k in _cooldowns.keys():
		_cooldowns[k] = maxf(0.0, float(_cooldowns[k]) - delta)


func play_note(note_index: int) -> void:
	if not enabled or _note_streams.is_empty():
		return
	var idx: int = note_index % _note_streams.size()
	var key: String = "note_%d" % idx
	if float(_cooldowns.get(key, 0.0)) > 0.0:
		return
	_cooldowns[key] = 0.12
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = _note_streams[idx]
	player.volume_db = -5.0
	player.pitch_scale = 1.0
	player.play()


func play(kind: String) -> void:
	if not enabled:
		return
	if float(_cooldowns.get(kind, 0.0)) > 0.0:
		return

	var stream: AudioStreamWAV = null
	var vol_db: float = -8.0
	var pitch: float = randf_range(0.92, 1.08)

	match kind:
		"boom":
			stream = _boom_stream
			vol_db = -3.0
			_cooldowns[kind] = 0.09
		"pop":
			stream = _pop_stream
			vol_db = -6.0
			_cooldowns[kind] = 0.05
		"sizzle":
			stream = _sizzle_stream
			vol_db = -12.0
			_cooldowns[kind] = 0.14
		"spark":
			stream = _spark_stream
			vol_db = -10.0
			_cooldowns[kind] = 0.07
		"tick":
			stream = _tick_stream
			vol_db = -16.0
			_cooldowns[kind] = 0.06

	if stream == null or _players.is_empty():
		return

	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.volume_db = vol_db
	player.pitch_scale = pitch
	player.play()


func _build_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _make_note(freq: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.28)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var attack: float = minf(1.0, t / 0.008)
		var decay: float = exp(-t * 9.0)
		var tone: float = sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 2.0 * t) * 0.22 + sin(TAU * freq * 3.0 * t) * 0.08
		buf[i] = clampf(tone * attack * decay, -1.0, 1.0)
	return _build_wav(buf)


func _make_boom() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.42)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 7.5)
		var sub: float = sin(TAU * (95.0 * exp(-t * 4.5) + 28.0) * t) * 0.65
		var noise: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.22)
		buf[i] = clampf((sub + lp * 0.85) * env, -1.0, 1.0)
	return _build_wav(buf)


func _make_pop() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.14)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 24.0)
		var tone: float = sin(TAU * (240.0 * exp(-t * 14.0) + 65.0) * t) * 0.5
		var noise: float = randf_range(-1.0, 1.0) * 0.6
		buf[i] = clampf((tone + noise) * env, -1.0, 1.0)
	return _build_wav(buf)


func _make_sizzle() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.16)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var prev: float = 0.0
	for i in range(count):
		var env: float = sin(PI * (float(i) / float(count))) * 0.65
		var n: float = randf_range(-1.0, 1.0)
		var hp: float = n - prev * 0.7
		prev = n
		buf[i] = clampf(hp * env, -1.0, 1.0)
	return _build_wav(buf)


func _make_spark() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.09)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 32.0)
		var zap: float = sin(TAU * (1200.0 + sin(t * 240.0) * 420.0) * t)
		buf[i] = clampf((zap * 0.6 + randf_range(-0.3, 0.3)) * env, -1.0, 1.0)
	return _build_wav(buf)


func _make_tick() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.03)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 90.0)
		buf[i] = clampf(sin(TAU * 520.0 * t) * env * 0.45, -1.0, 1.0)
	return _build_wav(buf)
