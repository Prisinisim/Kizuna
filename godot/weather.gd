# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# The weather: clear skies, rain and mist. It comes and goes by itself as you walk. Rain makes water
# techniques strong and brings water spirits onto every road; mist draws out the shy ones, even by day.
extends RefCounted

const KINDS := ["clear", "rain", "mist"]
const SAYS := {"rain": "Rain. Water spirits grow strong.", "mist": "Mist rolls in. Shy spirits creep out.", "clear": "The sky clears."}
# how often each land has clear skies, rain or mist
const ODDS := {"komori": [40, 32, 28], "tsurugi": [55, 25, 20], "hotaru": [50, 30, 20], "kawase": [34, 44, 22], "fuuga": [50, 26, 24], "tenku": [42, 20, 38]}
const LASTS := {"clear": [120.0, 210.0], "rain": [80.0, 130.0], "mist": [75.0, 120.0]}   # seconds of walking
const FIRST := 75.0
# how much more, or less, each spirit is out: times this, plus this
const DRAWN := {
	"rain": {"kappachi": [1.6, 1.4], "namazubo": [1.0, 1.8], "tsuchimaru": [1.2, 0.2], "toribi": [0.15, 0.0], "hinoko": [0.15, 0.0], "takosuzume": [0.35, 0.0], "chochinbo": [0.5, 0.0]},
	"mist": {"kappachi": [1.0, 0.8], "namazubo": [1.0, 0.8], "chochinbo": [1.0, 1.5], "tsukiusa": [1.0, 1.7], "kurohebi": [1.0, 1.4], "toribi": [0.5, 0.0], "ishikoma": [0.6, 0.0]}}
const COMES := {"rain": ["kappachi", "namazubo"], "mist": ["chochinbo", "tsukiusa"]}
const FORCE := {"rain": {"water": 1.3, "fire": 0.8}, "mist": {"water": 1.15}}

var g
var rain := 0.0      # how hard it rains, 0 to 1, as the eye sees it
var mist := 0.0
var damp := 0.0      # how wet the ground is; it dries slowly
var bow := 0.0       # a rainbow, for a little while after rain
var was_area := ""


func _init(game) -> void: g = game


func state() -> Dictionary:
	if not g.G.has("sky"): g.G.sky = {"k": "clear", "left": FIRST}
	return g.G.sky


# Is there a sky over this place that weather can fall from?
func open(area := "") -> bool:
	if g.G.is_empty() or not g.G.has("flags") or not g.G.flags.get("intro_done", false) or g.night: return false
	if area == "": area = str(g.G.get("area", ""))
	return g.D.areas.has(area) and not bool(g.D.areas[area].indoor) and area != "hotaru_glade"


# clear, rain or mist, here and now
func kind(area := "") -> String: return state().k if open(area) else "clear"


func index() -> int: return KINDS.find(kind())


func land() -> String: return str(g.G.get("area", "komori")).split("_")[0]


# Sixty times a second, while you walk.
func pass_time() -> void:
	if not g.G.flags.get("intro_done", false) or g.world.area == "hotaru_glade": return
	var s := state()
	s.left = float(s.left) - 1.0 / 60.0
	if s.left <= 0.0: turn()


func turn(to := "", quiet := false) -> void:
	var s := state()
	var old: String = s.k
	if to == "":
		var o: Array = ODDS.get(land(), ODDS.komori)
		to = "clear"
		if old == "clear":   # after a clear spell something always comes in
			to = "rain" if randf() * (o[1] + o[2]) < o[1] else "mist"
		elif randf() * 100.0 > o[0] + 30.0: to = "mist" if old == "rain" else "rain"
	s.k = to
	s.left = randf_range(LASTS[to][0], LASTS[to][1])
	if to != old and not quiet: tell()


func tell() -> void:
	if open() and g.popup == null and not g.day.racing: g.popup = {"text": SAYS[state().k], "start": g.frame, "until": g.frame + 170, "plain": true}


# While you rest, the sky goes on without you.
func skip(hours: float) -> void:
	var s := state()
	var old: String = s.k
	s.left = float(s.left) - hours * 33.0
	while s.left <= 0.0:
		var over: float = s.left
		turn("", true)
		s.left += over
	if s.k != old: tell()


# What the eye sees moves gently toward what the sky is doing.
func ease(dt: float) -> void:
	var area := str(g.G.get("area", ""))
	var here := kind()
	var on := open()
	var fast: bool = area != was_area
	was_area = area
	if fast and on and here == "rain": damp = 1.0
	var r := 1.0 if here == "rain" else 0.0
	var m := 1.0 if here == "mist" else 0.0
	if fast:
		rain = r
		mist = m
		if here == "clear": damp = 0.0
	else:
		var before := rain
		rain = move_toward(rain, r, dt / 5.0)
		mist = move_toward(mist, m, dt / 7.0)
		damp = move_toward(damp, 1.0 if rain > 0.3 else 0.0, dt / (9.0 if rain > 0.3 else 38.0))
		if before > 0.5 and rain <= 0.5 and here != "mist": bow = 1.0
		bow = move_toward(bow, 0.0, dt / 60.0)
	air(on)


# What you hear of the place: rain (softly on the roof while you are inside), birds by day,
# crickets by night, and the burning shrine on the night it all began.
func air(on: bool) -> void:
	var inside: bool = g.world.get("indoor", false)
	if g.mode in ["title", "forge"] or g.world.is_empty() or g.ending != null or g.calm.away: g.snd.air("", 0.0)
	elif g.night: g.snd.air("embers", 1.0 if g.mode == "world" else 0.5)
	elif inside: g.snd.air("rain" if state().k == "rain" else "", 0.3)
	elif on and rain > 0.02: g.snd.air("rain", rain)
	elif g.mode != "world": g.snd.air("", 0.0)
	else: g.snd.air("crickets" if g.day.dark() > 0.5 or str(g.G.get("area", "")) == "hotaru_glade" else "birds", 0.45 if mist > 0.5 else 1.0)


# What the picture needs: how wet, how hard it rains, how thick the mist.
func look(area := "") -> Vector4:
	if not open(area): return Vector4.ZERO
	return Vector4(damp, rain, mist, 0.0)


# ------------------------------------------------------------------ what it does
func force(ring: String, area := "") -> float: return FORCE.get(kind(area), {}).get(ring, 1.0)


func draw(id: String) -> Array: return DRAWN.get(kind(), {}).get(id, [1.0, 0.0])


# "in the rain", for the spirit book
func when(id: String) -> String:
	var out := []
	for k in COMES: if id in COMES[k]: out.append("in the " + k)
	return " and ".join(out)


# Grey the light of the hour, and thicken the air.
func shade(o: Dictionary, area := "") -> void:
	var w := look(area)
	o.w = 0.0
	o.wt = "rain"
	var c := maxf(w.y, w.z * 0.75)
	if c <= 0.0: return
	var ls: float = o.sun.dot(Vector3(0.3, 0.55, 0.15))
	var lk: float = o.sky.dot(Vector3(0.3, 0.55, 0.15))
	var day: float = 1.0 - o.k
	if w.y > 0.0:
		o.sun = o.sun.lerp(Vector3(0.86, 1.0, 1.10) * ls * 0.40, 0.88 * w.y)
		o.sky = o.sky.lerp(Vector3(0.90, 1.02, 1.12) * (lk * 1.12 + 0.02), 0.72 * w.y)
		o.gnd *= 1.0 - 0.22 * w.y
	if w.z > 0.0:
		o.sun = o.sun.lerp(o.sun * 0.52 + Vector3.ONE * ls * 0.10, 0.9 * w.z)
		o.sky = o.sky.lerp(Vector3(0.94, 1.02, 1.10) * (lk * 1.10 + 0.02), 0.75 * w.z)
	var air: Vector3 = o.sky * (1.05 if w.z > 0.0 else 0.92) + o.sun * (0.30 if w.z > 0.0 else 0.10)
	var f := Vector4(air.x, air.y, air.z, lerpf(o.fog.w, 0.017, w.y) + 0.020 * w.z)
	o.fog = o.fog.lerp(f, c)
	o.fog.w = f.w
	o.lamp = Vector4(o.lamp.x * (1.0 + 0.5 * c), o.lamp.y * (1.0 + 0.5 * c), o.lamp.z * (1.0 + 0.5 * c), o.lamp.w * (1.0 - 0.80 * w.y) * (1.0 - 0.45 * w.z))
	if day > 0.5:   # someone lights the lanterns when it gets gloomy
		o.lamp += Vector4(0.50, 0.29, 0.11, 0.0) * c
	o.k = maxf(o.k, 0.46 * w.y + 0.26 * w.z * (1.0 - w.y))
	o.c *= 1.0 - c
	o.w = c
	o.wt = "rain" if w.y >= w.z else "mist"
