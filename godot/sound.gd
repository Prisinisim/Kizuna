# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# The songs, the sound effects and the air around you. Written and played by the
# scripts in tools/handcrafted/sound/. On the web the page plays the songs (kzSound
# in index.html): the browser unpacks them off the main thread, one at a time, so
# they never hold the game up and never sit in its first download.
extends Node

const SFX := ["blip", "select", "bump", "hit", "heal", "chest", "whoosh", "splash", "faint", "catch", "encounter", "levelup", "shutter", "shake",
	"blade", "fire", "water", "earth", "wind", "sky", "ink"]
const LOOP := {"title": 88.4211, "calm": 62.6087, "village": 73.8462, "town": 66.2069, "route": 61.9355, "deep": 77.8378, "dojo": 60.0,
	"battle": 51.8919, "boss": 48.0, "ending": 84.0, "birds": 26.0, "crickets": 16.0, "rain": 12.0, "embers": 14.0}
const AIR := {"birds": 0.30, "crickets": 0.20, "rain": 0.55, "embers": 0.75}
const QUIET := {"blip": -7.0, "select": -4.0, "bump": -5.0, "whoosh": -3.0, "shutter": 2.0, "earth": -3.0, "ink": -3.0, "faint": -2.0}   # dB against each other
const BRIGHT := {"catch": 2.2, "levelup": 1.6, "chest": 1.5}   # the song steps back while these ring
const SONG := 0.46       # how loud at the usual setting, 7 of 10
const EFFECT := -5.0

var players := []
var next := 0
var sfx := {}
var current_song := ""
var current_air := ""
var air_level := 0.0
var music_level := 7     # 0 to 10, from the OPTIONS menu
var sound_level := 7
var muted := false       # the game is in the background
var web := false
var decks := {}          # off the web: song or air -> its player


func _ready() -> void:
	web = OS.has_feature("web")
	for n in SFX:
		sfx[n] = load("res://sound/%s.wav" % n)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	_apply()


func set_levels(m: int, s: int) -> void:
	music_level = clampi(m, 0, 10)
	sound_level = clampi(s, 0, 10)
	_apply()


# 7 is the usual. Each step is one you can hear, and 0 is silence.
func _gain(level: int) -> float: return pow(level / 7.0, 1.6)


func _page(what: String) -> void:
	JavaScriptBridge.eval("window.kzSound&&kzSound." + what, true)


func _apply() -> void:
	if web: _page("levels(%.3f,%.3f)" % [SONG * _gain(music_level), _gain(sound_level)])
	else:
		for n in decks: _fade(n, 0.2)
	AudioServer.set_bus_mute(0, muted)


# When the tab or app goes to the background, everything goes quiet.
# On the web page, the page's own script also suspends audio when the tab is hidden.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and not web):
		muted = true
		_apply()
	elif what == NOTIFICATION_APPLICATION_RESUMED or (what == NOTIFICATION_APPLICATION_FOCUS_IN and not web):
		muted = false
		_apply()


func play(n: String) -> void:
	if not sfx.has(n) or sound_level <= 0:
		return
	var p: AudioStreamPlayer = null
	for i in players.size():     # the next free one, or the one that has rung longest
		p = players[(next + i) % players.size()]
		if not p.playing: break
	next = (players.find(p) + 1) % players.size()
	p.stream = sfx[n]
	p.volume_db = EFFECT + QUIET.get(n, 0.0) + linear_to_db(_gain(sound_level))
	p.pitch_scale = 1.0 if BRIGHT.has(n) or n in ["heal", "select"] else randf_range(0.96, 1.04)
	p.play()
	if BRIGHT.has(n) and web: _page("duck(%.1f)" % BRIGHT[n])


# ------------------------------------------------------------------ songs
# The same song again carries on. "" lets it fade away.
func music(n: String) -> void:
	if n == current_song: return
	var was := current_song
	current_song = n
	if web:
		_page("song('%s')" % n)
		return
	if was != "": _fade(was, 0.9)
	if n != "": _start(n)


# The air of a place: birds by day, crickets by night, rain when it falls.
func air(n: String, much: float) -> void:
	if n == current_air and absf(much - air_level) < 0.04 and (much > 0.0) == (air_level > 0.0): return
	var was := current_air
	current_air = n
	air_level = much
	if web:
		_page("air('%s',%.3f)" % [n, much * AIR.get(n, 0.0)])
		return
	if was != n and was != "": _fade(was, 1.5)
	if n != "": _start(n)


func _start(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	if not decks.has(n):
		var s = load("res://music/%s.mp3" % n)
		if s == null: return
		s.loop = true
		s.loop_offset = 0.2      # each file runs a tenth of a second past both ends of its loop
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		decks[n] = p
	if not decks[n].playing: decks[n].play(0.1)
	_fade(n, 0.5)


func _fade(n: String, time: float) -> void:
	var p: AudioStreamPlayer = decks.get(n)
	if p == null: return
	var g := 0.0
	if n == current_song: g = SONG * _gain(music_level)
	elif n == current_air: g = AIR.get(n, 0.0) * air_level * _gain(sound_level)
	var t := create_tween()
	t.tween_property(p, "volume_db", maxf(-60.0, linear_to_db(g)), time)
	if g <= 0.0 and n != current_song and n != current_air: t.tween_callback(p.stop)
