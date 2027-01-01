extends Node

const SAVE_PATH := "user://save_world.dat"

var touch_sensitivity: float = 0.0048
var view_distance_chunks: int = 3 # 2 = Bajo, 3 = Medio, 4 = Alto
var load_existing_save: bool = false
var time_of_day: float = 0.28 # 0.0 = medianoche, 0.25 = amanecer, 0.5 = mediodia, 0.75 = atardecer

var _sfx_player: AudioStreamPlayer

func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)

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
	var d = f.get_var(false)
	f.close()
	return d if d is Dictionary else {}

func delete_saved_world() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func play_tone(freq_start: float, freq_end: float, duration: float = 0.09, volume: float = 0.22) -> void:
	var sr := 22050
	var sample_count := int(sr * duration)
	if sample_count <= 0:
		return
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var phase := 0.0
	for i in sample_count:
		var t := float(i) / float(sample_count)
		var f := lerpf(freq_start, freq_end, t)
		phase += TAU * f / float(sr)
		var env := (1.0 - t) * volume
		var s := clampi(int(sin(phase) * env * 32767.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = pcm
	_sfx_player.stream = wav
	_sfx_player.play()
