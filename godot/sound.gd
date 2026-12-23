# Kizuna - Spirit Samurai. (c) 2026 Prisinisim. All rights reserved.
# Chiptune sound effects and music, made in code at startup.
extends Node

const RATE := 22050

var sfx_players := []
var music_player: AudioStreamPlayer
var sfx := {}
var songs := {}
var current_song := ""
var music_level := 7     # 0 to 10, from the OPTIONS menu
var sound_level := 7
var rains: AudioStreamPlayer
var rain_now := -1.0
var rain_out := true
var muted := false       # the game is in the background


func set_levels(m: int, s: int) -> void:
	music_level = clampi(m, 0, 10)
	sound_level = clampi(s, 0, 10)
	_apply()


func _db(level: int, loud: float) -> float:
	if level <= 0:
		return -80.0
	return loud + linear_to_db(level / 7.0)


func _apply() -> void:
	if music_player == null:
		return
	music_player.volume_db = _db(music_level, -14.0)
	for p in sfx_players:
		p.volume_db = _db(sound_level, -8.0)
	rain_now = -1.0
	AudioServer.set_bus_mute(0, muted)


# When the tab or app goes to the background, everything goes quiet.
# On the web page, the page's own script also suspends audio when the tab is hidden.
func _notification(what: int) -> void:
	var web := OS.has_feature("web")
	if what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and not web):
		muted = true
		_apply()
	elif what == NOTIFICATION_APPLICATION_RESUMED or (what == NOTIFICATION_APPLICATION_FOCUS_IN and not web):
		muted = false
		_apply()


func _ready() -> void:
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		sfx_players.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -14.0
	add_child(music_player)
	rains = AudioStreamPlayer.new()
	add_child(rains)
	rains.stream = _make_rain()
	_make_sfx()
	_make_songs()
	_apply()


# Rain on the leaves, or softly on the roof while you are inside.
func rain(much: float, outside: bool) -> void:
	if rains == null or (absf(much - rain_now) < 0.01 and outside == rain_out): return
	rain_now = much
	rain_out = outside
	if much < 0.02 or sound_level <= 0:
		rains.stop()
		return
	rains.volume_db = _db(sound_level, -15.0 if outside else -25.0) + linear_to_db(much)
	if not rains.playing: rains.play()


# A loop of falling rain: a soft hiss, with drops tapping through it.
func _make_rain() -> AudioStreamWAV:
	var n := RATE * 4
	var over := RATE / 2
	var raw := PackedFloat32Array()
	raw.resize(n + over)
	var a := 0.0
	var b := 0.0
	for i in n + over:
		a += (randf() * 2.0 - 1.0 - a) * 0.42
		b += (a - b) * 0.05
		raw[i] = (a - b) * 0.42
	for d in 260:
		var at := randi() % (n + over - 700)
		var f := randf_range(0.16, 0.46)
		var v := randf_range(0.03, 0.16)
		for i in 420: raw[at + i] += sin(i * f * (1.0 - i * 0.0004)) * v * exp(-i * 0.014)
	for i in over: raw[i] = raw[i] * (float(i) / over) + raw[n + i] * (1.0 - float(i) / over)
	return _wav(raw.slice(0, n), true)


func play(name: String) -> void:
	if not sfx.has(name) or sound_level <= 0:
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = sfx[name]
			p.play()
			return
	sfx_players[0].stream = sfx[name]
	sfx_players[0].play()


func music(name: String) -> void:
	if name == current_song:
		return
	current_song = name
	if name == "" or not songs.has(name):
		music_player.stop()
		return
	music_player.stream = songs[name]
	music_player.play()


# ------------------------------------------------------------------ synthesis
func _freq(note: int) -> float:
	return 440.0 * pow(2.0, (note - 69) / 12.0)


func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


func _tone(buf: PackedFloat32Array, start: int, length: int, f: float, vol: float, duty := 0.5, kind := "square", slide := 0.0) -> void:
	var phase := 0.0
	for i in length:
		var idx := start + i
		if idx >= buf.size():
			break
		var t := float(i) / length
		var env := (1.0 - t) * minf(1.0, i / 60.0)
		var ff := f * (1.0 + slide * t)
		phase = fmod(phase + ff / RATE, 1.0)
		var s := 0.0
		if kind == "square":
			s = 1.0 if phase < duty else -1.0
		elif kind == "tri":
			s = 4.0 * absf(phase - 0.5) - 1.0
		else:
			s = randf() * 2.0 - 1.0
		buf[idx] += s * vol * env


func _seq(notes: Array, start: float = 0.0) -> PackedFloat32Array:
	# notes: [[freq, seconds, vol, duty, kind, slide], ...] played one after another
	var total := 0.0
	for n in notes:
		total += n[1]
	var buf := PackedFloat32Array()
	buf.resize(int((total + 0.02) * RATE))
	var pos := 0
	for n in notes:
		var length := int(n[1] * RATE)
		if n[0] > 0:
			_tone(buf, pos, length, n[0], n[2], n[3], n[4], n[5])
		pos += length
	return buf


func _make_sfx() -> void:
	sfx.blip = _wav(_seq([[1046.5, 0.035, 0.25, 0.5, "square", 0.0]]))
	sfx.select = _wav(_seq([[880.0, 0.04, 0.3, 0.5, "square", 0.0], [1318.5, 0.07, 0.3, 0.5, "square", 0.0]]))
	sfx.bump = _wav(_seq([[110.0, 0.09, 0.45, 0.5, "square", -0.3]]))
	sfx.hit = _wav(_seq([[0.0, 0.0, 0, 0, "noise", 0], [220.0, 0.16, 0.5, 0.5, "noise", 0.0]]))
	sfx.heal = _wav(_seq([[523.3, 0.08, 0.3, 0.25, "square", 0], [659.3, 0.08, 0.3, 0.25, "square", 0],
		[784.0, 0.08, 0.3, 0.25, "square", 0], [1046.5, 0.22, 0.3, 0.25, "square", 0]]))
	sfx.chest = _wav(_seq([[784.0, 0.09, 0.3, 0.5, "square", 0], [988.0, 0.09, 0.3, 0.5, "square", 0],
		[1174.7, 0.09, 0.3, 0.5, "square", 0], [1568.0, 0.4, 0.3, 0.5, "square", 0]]))
	sfx.whoosh = _wav(_seq([[500.0, 0.12, 0.10, 0.5, "noise", 0.4], [900.0, 0.35, 0.20, 0.5, "noise", -0.6]]))
	sfx.splash = _wav(_seq([[1400.0, 0.06, 0.25, 0.5, "noise", 0.0], [700.0, 0.22, 0.14, 0.5, "noise", -0.5]]))
	sfx.faint = _wav(_seq([[660.0, 0.5, 0.35, 0.5, "square", -0.7]]))
	sfx.catch = _wav(_seq([[659.3, 0.1, 0.3, 0.5, "square", 0], [784.0, 0.1, 0.3, 0.5, "square", 0],
		[1046.5, 0.1, 0.3, 0.5, "square", 0], [1318.5, 0.35, 0.3, 0.5, "square", 0]]))
	sfx.encounter = _wav(_seq([[880.0, 0.05, 0.3, 0.5, "square", 0], [660.0, 0.05, 0.3, 0.5, "square", 0],
		[880.0, 0.05, 0.3, 0.5, "square", 0], [660.0, 0.05, 0.3, 0.5, "square", 0],
		[880.0, 0.05, 0.3, 0.5, "square", 0], [1318.5, 0.15, 0.3, 0.5, "square", 0]]))
	sfx.levelup = _wav(_seq([[784.0, 0.08, 0.3, 0.5, "square", 0], [784.0, 0.08, 0.3, 0.5, "square", 0],
		[784.0, 0.08, 0.3, 0.5, "square", 0], [1046.5, 0.3, 0.3, 0.5, "square", 0]]))
	sfx.shutter = _wav(_seq([[2600.0, 0.02, 0.30, 0.5, "noise", 0.0], [0.0, 0.035, 0, 0, "noise", 0], [1500.0, 0.035, 0.26, 0.5, "noise", -0.3]]))
	sfx.shake = _wav(_seq([[330.0, 0.06, 0.3, 0.5, "square", 0.2]]))


func _song(tempo: float, melody: Array, bass: Array, duty := 0.25) -> AudioStreamWAV:
	var eighth := 30.0 / tempo
	var steps: int = max(melody.size(), bass.size())
	var buf := PackedFloat32Array()
	buf.resize(int(steps * eighth * RATE))
	for line in [[melody, 0.16, duty, "square"], [bass, 0.22, 0.5, "tri"]]:
		var notes: Array = line[0]
		var i := 0
		while i < notes.size():
			var n: int = notes[i]
			if n > 0:
				var len_steps := 1
				while i + len_steps < notes.size() and notes[i + len_steps] == -1:
					len_steps += 1
				var start := int(i * eighth * RATE)
				var length := int(len_steps * eighth * RATE * 0.92)
				_tone(buf, start, length, _freq(n), line[1], line[2], line[3])
			i += 1
	return _wav(buf, true)


func _make_songs() -> void:
	songs.village = _song(112.0,
		[74, -1, 76, 79, 81, -1, 79, 76, 74, -1, 71, 74, 76, -1, -1, 0,
		 79, -1, 81, 83, 81, -1, 79, 76, 74, 76, 79, 76, 74, -1, -1, 0,
		 71, -1, 74, 76, 79, -1, 76, 74, 76, -1, 79, 81, 83, -1, -1, 0,
		 81, -1, 79, 76, 79, -1, 76, 74, 71, 74, 76, 71, 74, -1, -1, 0],
		[50, -1, 57, -1, 55, -1, 57, -1, 50, -1, 55, -1, 52, -1, 57, -1,
		 55, -1, 59, -1, 57, -1, 52, -1, 50, -1, 55, -1, 50, -1, -1, -1,
		 47, -1, 54, -1, 55, -1, 50, -1, 52, -1, 57, -1, 59, -1, 55, -1,
		 57, -1, 52, -1, 55, -1, 50, -1, 47, -1, 52, -1, 50, -1, -1, -1])
	songs.battle = _song(152.0,
		[69, 72, 74, 76, 74, 72, 69, -1, 76, 79, 81, 79, 76, 74, 72, -1,
		 69, 72, 74, 76, 79, 76, 74, 72, 74, -1, 72, -1, 69, -1, -1, 0,
		 81, -1, 79, 76, 79, -1, 76, 74, 76, -1, 74, 72, 74, -1, 76, -1,
		 81, 79, 76, 79, 76, 74, 72, 74, 72, -1, 69, -1, 67, -1, 69, -1],
		[45, 45, 57, 45, 45, 57, 45, 57, 48, 48, 60, 48, 48, 60, 48, 60,
		 43, 43, 55, 43, 43, 55, 43, 55, 45, 45, 57, 45, 45, 57, 45, 57,
		 41, 41, 53, 41, 41, 53, 41, 53, 43, 43, 55, 43, 43, 55, 43, 55,
		 45, 45, 57, 45, 48, 48, 60, 48, 43, 43, 55, 43, 45, 45, 57, 45], 0.5)

	songs.town = _song(120.0,
		[72, -1, 76, -1, 79, 77, 76, -1, 74, -1, 77, -1, 76, -1, 72, -1,
		 69, -1, 72, 74, 76, -1, 74, 72, 74, -1, 67, -1, 72, -1, -1, 0,
		 72, -1, 76, -1, 79, 81, 79, -1, 77, -1, 76, 74, 72, -1, 74, -1,
		 76, -1, 74, 72, 69, -1, 71, -1, 72, -1, -1, -1, 0, -1, -1, 0],
		[48, -1, 55, -1, 52, -1, 55, -1, 50, -1, 53, -1, 48, -1, 55, -1,
		 45, -1, 52, -1, 48, -1, 52, -1, 43, -1, 50, -1, 48, -1, 43, -1,
		 48, -1, 55, -1, 53, -1, 57, -1, 50, -1, 53, -1, 52, -1, 55, -1,
		 45, -1, 50, -1, 43, -1, 47, -1, 48, -1, 55, -1, 48, -1, -1, -1], 0.5)
	songs.route = _song(132.0,
		[76, -1, 74, 76, 79, -1, 76, -1, 74, 72, 74, -1, 69, -1, -1, 0,
		 72, -1, 74, 76, 79, -1, 81, -1, 79, -1, 76, 74, 76, -1, -1, 0,
		 81, -1, 79, 81, 84, -1, 81, -1, 79, 76, 79, -1, 74, -1, -1, 0,
		 76, 79, 81, 79, 76, -1, 74, -1, 72, -1, 74, -1, 76, -1, -1, 0],
		[45, 52, 57, 52, 45, 52, 57, 52, 43, 50, 55, 50, 45, 52, 57, 52,
		 41, 48, 53, 48, 43, 50, 55, 50, 45, 52, 57, 52, 45, 52, 57, 52,
		 41, 48, 53, 48, 43, 50, 55, 50, 40, 47, 52, 47, 45, 52, 57, 52,
		 41, 48, 53, 48, 43, 50, 55, 50, 45, 52, 57, 52, 45, -1, -1, -1])
	songs.dojo = _song(100.0,
		[69, -1, -1, 72, 74, -1, 76, -1, 74, -1, 72, -1, 69, -1, -1, 0,
		 67, -1, -1, 69, 72, -1, 74, -1, 72, -1, 69, -1, 67, -1, -1, 0,
		 69, -1, 76, -1, 74, -1, 72, 74, 76, -1, 79, -1, 76, -1, -1, 0,
		 74, -1, 72, -1, 69, -1, 67, -1, 69, -1, -1, -1, 0, -1, -1, 0],
		[45, -1, 45, -1, 45, -1, 52, -1, 43, -1, 43, -1, 50, -1, 43, -1,
		 41, -1, 41, -1, 48, -1, 41, -1, 43, -1, 50, -1, 43, -1, 50, -1,
		 45, -1, 52, -1, 45, -1, 52, -1, 48, -1, 55, -1, 48, -1, 55, -1,
		 43, -1, 50, -1, 41, -1, 48, -1, 45, -1, 52, -1, 45, -1, -1, -1])
	songs.boss = _song(168.0,
		[69, 70, 69, 67, 69, -1, 76, -1, 75, 74, 75, 74, 72, -1, 70, -1,
		 69, 70, 69, 67, 69, -1, 77, -1, 76, 74, 72, 70, 69, -1, -1, 0,
		 81, -1, 80, 81, 84, -1, 81, -1, 80, -1, 77, -1, 76, -1, 74, -1,
		 76, 77, 76, 74, 72, 70, 69, 67, 69, -1, 64, -1, 69, -1, -1, 0],
		[45, 45, 45, 57, 45, 45, 45, 57, 46, 46, 46, 58, 46, 46, 46, 58,
		 45, 45, 45, 57, 45, 45, 45, 57, 41, 41, 41, 53, 40, 40, 40, 52,
		 45, 45, 45, 57, 45, 45, 45, 57, 44, 44, 44, 56, 44, 44, 44, 56,
		 41, 41, 41, 53, 43, 43, 43, 55, 40, 40, 40, 52, 45, 45, 45, 57], 0.5)
