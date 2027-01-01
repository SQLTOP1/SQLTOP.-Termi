extends Node

const SAVE_PATH := "user://save_world.dat"

var touch_sensitivity: float = 0.0048
var view_distance_chunks: int = 3 # 2 = Bajo, 3 = Medio, 4 = Alto
var shadows_enabled: bool = true
var creative_mode: bool = false
var load_existing_save: bool = false
var time_of_day: float = 0.28 # 0.0 = medianoche, 0.25 = amanecer, 0.5 = mediodía, 0.75 = atardecer

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

func _ready() -> void:
	for i in range(4):
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		_sfx_pool.append(ap)

func has_saved_world() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_world_data(data: Dictionary) -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(data, false)
	f.close()
	return true

func load_world_data() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = f.get_var(false)
	f.close()
	return d as Dictionary if d is Dictionary else {}

func delete_saved_world() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func play_sfx(kind: String) -> void:
	match kind:
		"step":
			play_tone(randf_range(95.0, 125.0), 65.0, 0.045, 0.08, true)
		"swim":
			play_tone(randf_range(180.0, 240.0), 110.0, 0.09, 0.12, true)
		"mine":
			play_tone(randf_range(160.0, 210.0), 95.0, 0.055, 0.14, true)
		"break":
			play_tone(145.0, 52.0, 0.11, 0.22, true)
		"pop":
			play_tone(480.0, 860.0, 0.07, 0.18, false)
		"place":
			play_tone(220.0, 120.0, 0.065, 0.18, true)
		"hit":
			play_tone(175.0, 62.0, 0.12, 0.24, true)
		"jump":
			play_tone(210.0, 360.0, 0.08, 0.13, false)
		"eat":
			play_tone(320.0, 210.0, 0.09, 0.18, true)
		"craft":
			play_tone(440.0, 740.0, 0.14, 0.18, false)
		"cook":
			play_tone(520.0, 920.0, 0.16, 0.20, true)
		"timber":
			play_tone(130.0, 48.0, 0.18, 0.24, true)
		"meow":
			play_tone(640.0, 920.0, 0.22, 0.16, false)
		"sleep":
			play_tone(360.0, 540.0, 0.30, 0.15, false)
		_:
			play_tone(320.0, 420.0, 0.07, 0.15, false)

func play_tone(freq_start: float, freq_end: float, duration: float = 0.09, volume: float = 0.22, add_noise: bool = false) -> void:
	if _sfx_pool.is_empty():
		return
	var sr: int = 22050
	var sample_count: int = int(float(sr) * duration)
	if sample_count <= 0:
		return
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var phase: float = 0.0
	for i in range(sample_count):
		var t: float = float(i) / float(sample_count)
		var f: float = lerpf(freq_start, freq_end, t)
		phase += TAU * f / float(sr)
		var env: float = (1.0 - t) * volume
		var wave: float = sin(phase)
		if add_noise:
			wave = wave * 0.65 + randf_range(-0.35, 0.35)
		var s: int = clampi(int(wave * env * 32767.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = pcm
	var ap: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	ap.stream = wav
	ap.play()
