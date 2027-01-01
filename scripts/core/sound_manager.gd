extends Node
class_name SoundManager

const SR := 22050

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _sfx_cache: Dictionary = {}

var _music_player: AudioStreamPlayer = null
var _rain_player: AudioStreamPlayer = null
var _night_player: AudioStreamPlayer = null
var _fire_player: AudioStreamPlayer = null

var _music_timer: float = 4.5
var _music_phrase_idx: int = 0
var _rain_level: float = 0.0
var _night_level: float = 0.0
var _fire_level: float = 0.0
var _is_night_env: bool = false

# Progresiones cálidas de piano/pad (frecuencias en Hz)
const DAY_CHORDS: Array = [
	[261.63, 329.63, 392.00, 523.25], # Cmaj
	[220.00, 261.63, 329.63, 440.00], # Am
	[174.61, 220.00, 261.63, 349.23], # Fmaj
	[196.00, 246.94, 293.66, 392.00], # Gmaj
	[261.63, 329.63, 392.00, 493.88]  # Cmaj7
]

const NIGHT_CHORDS: Array = [
	[220.00, 261.63, 329.63, 392.00], # Am7
	[146.83, 220.00, 261.63, 329.63], # Dm9
	[164.81, 196.00, 246.94, 329.63], # Em
	[174.61, 220.00, 261.63, 329.63]  # Fmaj7
]

func _ready() -> void:
	for _i in range(6):
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		_sfx_pool.append(ap)

	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.stream = _build_rain_loop()
	_rain_player.volume_db = -80.0
	add_child(_rain_player)

	_night_player = AudioStreamPlayer.new()
	_night_player.stream = _build_night_loop()
	_night_player.volume_db = -80.0
	add_child(_night_player)

	_fire_player = AudioStreamPlayer.new()
	_fire_player.stream = _build_fire_loop()
	_fire_player.volume_db = -80.0
	add_child(_fire_player)

func set_environment_state(is_night: bool, rain_intensity: float, near_fire: bool) -> void:
	_is_night_env = is_night
	_rain_level = clampf(rain_intensity, 0.0, 1.0)
	_night_level = 1.0 if (is_night and rain_intensity < 0.35) else 0.0
	_fire_level = 1.0 if near_fire else 0.0

func _process(delta: float) -> void:
	var mus_vol: float = clampf(GameState.music_volume, 0.0, 1.0)
	var sfx_vol: float = clampf(GameState.sfx_volume, 0.0, 1.0)

	# 1. Música ambiental tranquila con pausas naturales de silencio
	if _music_player != null:
		if mus_vol <= 0.01:
			if _music_player.playing:
				_music_player.stop()
		else:
			_music_player.volume_db = linear_to_db(mus_vol * 0.38)
			if not _music_player.playing:
				_music_timer -= delta
				if _music_timer <= 0.0:
					_play_ambient_phrase()
					_music_timer = randf_range(14.0, 24.0)

	# 2. Capas ambientales suaves (lluvia, grillos nocturnos, crepitar de fogata/horno)
	_update_loop_player(_rain_player, _rain_level * sfx_vol * 0.30, delta)
	_update_loop_player(_night_player, _night_level * sfx_vol * 0.14, delta)
	_update_loop_player(_fire_player, _fire_level * sfx_vol * 0.24, delta)

func _update_loop_player(ap: AudioStreamPlayer, target_lin: float, delta: float) -> void:
	if ap == null or ap.stream == null:
		return
	if target_lin > 0.008:
		if not ap.playing:
			ap.play()
		var cur_lin: float = db_to_linear(ap.volume_db)
		var next_lin: float = lerpf(cur_lin, target_lin, minf(1.0, delta * 2.5))
		ap.volume_db = linear_to_db(maxf(0.0005, next_lin))
	elif ap.playing:
		var cur_lin: float = db_to_linear(ap.volume_db)
		var next_lin: float = lerpf(cur_lin, 0.0, minf(1.0, delta * 3.0))
		if next_lin < 0.003:
			ap.stop()
			ap.volume_db = -80.0
		else:
			ap.volume_db = linear_to_db(next_lin)

func _play_ambient_phrase() -> void:
	if _music_player == null:
		return
	var chords: Array = NIGHT_CHORDS if _is_night_env else DAY_CHORDS
	var c1: Array = chords[_music_phrase_idx % chords.size()]
	var c2: Array = chords[(_music_phrase_idx + 1) % chords.size()]
	_music_phrase_idx += 1

	var dur: float = 7.2
	var total: int = int(float(SR) * dur)
	var pcm := PackedByteArray()
	pcm.resize(total * 2)

	# 2 acordes cálidos tipo piano eléctrico/fieltro con arpegio suave y ataque/caída orgánica
	var note_events: Array = [
		[0.05, float(c1[0]), 3.3, 0.26],
		[0.55, float(c1[1]), 2.8, 0.20],
		[1.15, float(c1[2]), 2.6, 0.18],
		[1.85, float(c1[3]), 2.4, 0.16],
		[3.50, float(c2[0]), 3.4, 0.26],
		[4.10, float(c2[1]), 2.9, 0.20],
		[4.75, float(c2[2]), 2.4, 0.17],
		[5.40, float(c2[3]), 1.7, 0.14]
	]

	var inv_sr: float = 1.0 / float(SR)
	for i in range(total):
		var t: float = float(i) * inv_sr
		var mix: float = 0.0
		for ev_raw in note_events:
			var ev: Array = ev_raw
			var st: float = float(ev[0])
			var nt: float = t - st
			if nt < 0.0:
				continue
			var ndur: float = float(ev[2])
			if nt > ndur:
				continue
			var freq: float = float(ev[1])
			var amp: float = float(ev[3])
			var att: float = minf(1.0, nt / 0.065)
			var rel: float = exp(-nt * 1.15) * clampf((ndur - nt) / 0.35, 0.0, 1.0)
			# Tono cálido de piano suave (fundamental + armónica 2 suave)
			var w: float = sin(TAU * freq * nt) * 0.78 + sin(TAU * freq * 2.0 * nt) * 0.16 + sin(TAU * freq * 0.5 * nt) * 0.10
			mix += w * att * rel * amp
		var s: int = clampi(int(mix * 28000.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = pcm
	_music_player.stream = wav
	_music_player.play()

func _build_rain_loop() -> AudioStreamWAV:
	var dur: float = 2.4
	var n: int = int(float(SR) * dur)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var white: float = randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.86 + white * 0.14
		lp2 = lp2 * 0.94 + lp1 * 0.06
		var drop: float = 0.0
		if (i % 970) < 18:
			drop = sin(float(i % 18) * 0.45) * 0.14
		var sample: float = (lp1 * 0.55 + lp2 * 0.45 + drop) * 0.42
		var s: int = clampi(int(sample * 32767.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = pcm
	return wav

func _build_night_loop() -> AudioStreamWAV:
	var dur: float = 2.6
	var n: int = int(float(SR) * dur)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var wind: float = 0.0
	var inv_sr: float = 1.0 / float(SR)
	for i in range(n):
		var t: float = float(i) * inv_sr
		wind = wind * 0.985 + randf_range(-1.0, 1.0) * 0.015
		# Grillo nocturno sutil en 2 pulsos espaciados
		var chirp: float = 0.0
		var m_t: float = fmod(t, 1.3)
		if m_t > 0.25 and m_t < 0.42:
			var env: float = sin((m_t - 0.25) / 0.17 * PI)
			var pulse: float = 0.5 + 0.5 * sin(TAU * 28.0 * m_t)
			chirp = sin(TAU * 3650.0 * t) * env * pulse * 0.09
		var sample: float = wind * 0.55 + chirp
		var s: int = clampi(int(sample * 32767.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = pcm
	return wav

func _build_fire_loop() -> AudioStreamWAV:
	var dur: float = 2.0
	var n: int = int(float(SR) * dur)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var rumble: float = 0.0
	for i in range(n):
		rumble = rumble * 0.96 + randf_range(-1.0, 1.0) * 0.04
		var pop: float = 0.0
		if randf() < 0.0018:
			pop = randf_range(-0.55, 0.55)
		var sample: float = rumble * 0.52 + pop * 0.35
		var s: int = clampi(int(sample * 32767.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = pcm
	return wav

func play_sfx(kind: String) -> void:
	if _sfx_pool.is_empty() or GameState.sfx_volume <= 0.01:
		return
	var wav: AudioStreamWAV = _get_or_build_sfx(kind)
	if wav == null:
		return
	var ap: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	ap.stream = wav
	ap.pitch_scale = randf_range(0.92, 1.08)
	ap.volume_db = linear_to_db(clampf(GameState.sfx_volume, 0.01, 1.0))
	ap.play()

func _get_or_build_sfx(kind: String) -> AudioStreamWAV:
	if _sfx_cache.has(kind):
		return _sfx_cache[kind] as AudioStreamWAV
	var wav: AudioStreamWAV = null
	match kind:
		"step_grass", "step":
			wav = _synth_filtered_noise(0.065, 0.16, 0.72, 110.0, 75.0)
		"step_stone":
			wav = _synth_perc(0.055, 210.0, 95.0, 0.20, 0.25)
		"step_wood":
			wav = _synth_perc(0.070, 165.0, 105.0, 0.22, 0.15)
		"step_sand", "step_snow":
			wav = _synth_filtered_noise(0.080, 0.14, 0.84, 140.0, 90.0)
		"splash":
			wav = _synth_filtered_noise(0.24, 0.30, 0.68, 280.0, 110.0)
		"swim":
			wav = _synth_filtered_noise(0.14, 0.18, 0.78, 210.0, 130.0)
		"mine_ore":
			wav = _synth_metallic(0.13, 880.0, 1320.0, 0.24)
		"mine_stone":
			wav = _synth_perc(0.07, 230.0, 110.0, 0.22, 0.32)
		"mine_wood":
			wav = _synth_perc(0.08, 170.0, 90.0, 0.22, 0.18)
		"mine", "mine_dirt":
			wav = _synth_filtered_noise(0.07, 0.20, 0.76, 150.0, 85.0)
		"break":
			wav = _synth_perc(0.12, 155.0, 58.0, 0.26, 0.38)
		"pop", "ui":
			wav = _synth_perc(0.075, 480.0, 840.0, 0.20, 0.0)
		"place":
			wav = _synth_perc(0.075, 220.0, 125.0, 0.22, 0.20)
		"hit":
			wav = _synth_perc(0.12, 180.0, 62.0, 0.28, 0.36)
		"jump":
			wav = _synth_perc(0.085, 210.0, 340.0, 0.16, 0.0)
		"eat":
			wav = _synth_filtered_noise(0.11, 0.22, 0.70, 260.0, 160.0)
		"craft":
			wav = _synth_metallic(0.18, 523.25, 783.99, 0.22)
		"cook":
			wav = _synth_metallic(0.22, 587.33, 880.0, 0.22)
		"timber":
			wav = _synth_perc(0.20, 135.0, 48.0, 0.28, 0.40)
		"meow":
			wav = _synth_perc(0.24, 620.0, 880.0, 0.18, 0.0)
		"sleep":
			wav = _synth_metallic(0.36, 392.0, 523.25, 0.18)
		"roar":
			wav = _synth_filtered_noise(0.55, 0.36, 0.82, 145.0, 52.0)
		"dash":
			wav = _synth_filtered_noise(0.18, 0.28, 0.62, 520.0, 180.0)
		"shield_block":
			wav = _synth_metallic(0.16, 660.0, 990.0, 0.30)
		"combo_crit":
			wav = _synth_metallic(0.20, 440.0, 880.0, 0.28)
		"magic":
			wav = _synth_metallic(0.22, 740.0, 1180.0, 0.24)
		"bow":
			wav = _synth_perc(0.11, 340.0, 150.0, 0.22, 0.22)
		_:
			wav = _synth_perc(0.08, 320.0, 420.0, 0.16, 0.0)
	_sfx_cache[kind] = wav
	return wav

func _synth_perc(dur: float, f0: float, f1: float, vol: float, noise_mix: float) -> AudioStreamWAV:
	var n: int = int(float(SR) * dur)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var f: float = lerpf(f0, f1, t)
		phase += TAU * f / float(SR)
		var env: float = minf(1.0, t * 18.0) * pow(1.0 - t, 1.6) * vol
		lp = lp * 0.65 + randf_range(-1.0, 1.0) * 0.35
		var w: float = sin(phase) * (1.0 - noise_mix) + lp * noise_mix
		var s: int = clampi(int(w * env * 32767.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = pcm
	return wav

func _synth_filtered_noise(dur: float, vol: float, smooth: float, f0: float, f1: float) -> AudioStreamWAV:
	var n: int = int(float(SR) * dur)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		phase += TAU * lerpf(f0, f1, t) / float(SR)
		lp = lp * smooth + randf_range(-1.0, 1.0) * (1.0 - smooth)
		var env: float = minf(1.0, t * 14.0) * pow(1.0 - t, 1.4) * vol
		var w: float = lp * 0.78 + sin(phase) * 0.22
		var s: int = clampi(int(w * env * 32767.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = pcm
	return wav

func _synth_metallic(dur: float, f1: float, f2: float, vol: float) -> AudioStreamWAV:
	var n: int = int(float(SR) * dur)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var inv_sr: float = 1.0 / float(SR)
	for i in range(n):
		var t: float = float(i) * inv_sr
		var p: float = float(i) / float(n)
		var env: float = minf(1.0, p * 30.0) * exp(-p * 4.2) * vol
		var w: float = sin(TAU * f1 * t) * 0.55 + sin(TAU * f2 * t) * 0.30 + sin(TAU * f1 * 2.41 * t) * 0.15
		var s: int = clampi(int(w * env * 32767.0), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = pcm
	return wav
