# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# The living day: morning, midday, evening and lantern night. It keeps the time, mixes the
# light for it, and knows which spirits are out. Nothing the story needs waits on the hour.
extends RefCounted

const NAMES := ["morning", "day", "evening", "night"]
const SAYS := ["Morning. The early birds are up.", "Midday. The stone spirits sun themselves.", "Evening. The lanterns are being lit.", "Lantern night. The moon spirits come out."]
const WHEN := ["in the morning", "by day", "in the evening", "at night"]
const STARTS := [5.0, 10.0, 16.0, 20.0]
const LASTS := [180.0, 240.0, 160.0, 220.0]    # seconds of walking
const REST := [7.0, 12.5, 17.4, 22.5]
# how glad each spirit is to be out, for the four times of day
const OUT := {
	"takosuzume": [2.2, 1.2, 0.6, 0.0], "toribi": [2.6, 0.8, 0.8, 0.0], "kappachi": [1.7, 0.6, 1.7, 0.5],
	"tsuchimaru": [0.6, 2.2, 0.8, 0.2], "ishikoma": [0.5, 2.2, 1.0, 0.2], "kamaita": [0.5, 1.6, 2.0, 0.5],
	"hinoko": [0.2, 0.5, 2.6, 1.2], "chochinbo": [0.0, 0.0, 0.8, 3.0], "tsukiusa": [0.0, 0.0, 0.3, 3.0],
	"namazubo": [0.4, 0.2, 0.6, 2.8], "kurohebi": [0.0, 0.0, 0.6, 2.4], "kohaku": [0.8, 0.6, 1.8, 1.0]}
# spirits that only visit a stretch of road at certain hours: spirit, lowest and highest level, weight, times
const GUESTS := {
	"route": [["tsuchimaru", 3, 5, 40, [1]], ["hinoko", 3, 5, 35, [2]]],
	"grove": [["tsuchimaru", 5, 7, 35, [1]], ["toribi", 5, 7, 25, [0]]],
	"route2": [["toribi", 9, 11, 25, [0]], ["kamaita", 9, 11, 30, [2]], ["tsukiusa", 10, 12, 25, [3]]],
	"route3": [["ishikoma", 13, 15, 30, [1]], ["tsukiusa", 13, 15, 25, [3]]],
	"route4": [["ishikoma", 16, 18, 35, [1]], ["chochinbo", 16, 18, 25, [3]]],
	"route5": [["toribi", 19, 21, 30, [0]], ["chochinbo", 19, 21, 30, [3]], ["tsukiusa", 19, 21, 20, [3]]],
	"route6": [["takosuzume", 22, 24, 30, [0]], ["ishikoma", 22, 24, 30, [1]]],
	"after": [["toribi", 26, 30, 30, [0]], ["ishikoma", 26, 30, 30, [1]], ["hinoko", 26, 30, 25, [2]]],
	"isle": [["takosuzume", 17, 20, 25, [0]], ["chochinbo", 17, 20, 25, [3]]],
	"shelf": [["ishikoma", 20, 23, 30, [1]], ["tsukiusa", 20, 23, 35, [3]]]}

# the light through the day, and which painting of the shade goes with it ("m": the sun, or the moon, low on
# the right; "": high on the left; "e": low on the left). k: how dark, for lamps and lanterns
const LIGHTS := {
	"morning": {"dir": Vector3(0.58, 0.62, 0.46), "sun": Vector3(1.30, 0.99, 0.77), "sky": Vector3(0.52, 0.60, 0.86), "gnd": Vector3(0.44, 0.38, 0.36), "fog": Vector4(1.0, 0.86, 0.82, 0.014), "lamp": Vector4(0.45, 0.26, 0.10, 0.84), "k": 0.10, "c": 0.12, "tone": "day"},
	"evening": {"dir": Vector3(-0.70, 0.56, 0.44), "sun": Vector3(1.44, 0.83, 0.45), "sky": Vector3(0.47, 0.44, 0.64), "gnd": Vector3(0.48, 0.30, 0.23), "fog": Vector4(1.0, 0.64, 0.42, 0.008), "lamp": Vector4(1.10, 0.63, 0.27, 0.88), "k": 0.40, "c": 0.16, "tone": "golden"},
	"late": {"dir": Vector3(-0.70, 0.56, 0.44), "sun": Vector3(0.86, 0.46, 0.56), "sky": Vector3(0.38, 0.36, 0.70), "gnd": Vector3(0.32, 0.22, 0.32), "fog": Vector4(0.60, 0.42, 0.66, 0.012), "lamp": Vector4(1.6, 0.92, 0.42, 0.70), "k": 0.80, "c": 0.0, "tone": "dusk"},
	"lantern": {"dir": Vector3(0.58, 0.62, 0.46), "sun": Vector3(0.27, 0.39, 0.74), "sky": Vector3(0.165, 0.215, 0.49), "gnd": Vector3(0.10, 0.12, 0.23), "fog": Vector4(0.13, 0.18, 0.40, 0.014), "lamp": Vector4(2.0, 1.12, 0.48, 0.74), "k": 1.0, "c": 0.0, "tone": "moon"}}
const COURSE := [[4.5, "lantern"], [5.7, "morning"], [9.4, "morning"], [10.6, "day"], [15.3, "day"], [16.7, "evening"], [18.7, "evening"], [19.6, "late"], [20.7, "lantern"], [28.5, "lantern"]]
const SWAPS := [10.0, 16.0, 20.15]

var g
var last := -1
var racing := false


func _init(game) -> void: g = game


func hour() -> float: return float(g.G.get("hour", 9.0))


# The hour as this place has it: in the Moonlit Glade it is always night.
func here(area := "") -> float:
	if area == "" and not g.world.is_empty(): area = g.world.area
	return 23.0 if area == "hotaru_glade" else hour()


func phase(h := -1.0) -> int:
	if h < 0.0: h = here()
	return 0 if h >= 5.0 and h < 10.0 else (1 if h >= 10.0 and h < 16.0 else (2 if h >= 16.0 and h < 20.0 else 3))


# Sixty times a second, while you walk.
func pass_time() -> void:
	var p := phase(hour())
	var long: float = fposmod(STARTS[(p + 1) % 4] - STARTS[p], 24.0)
	set_hour(hour() + long / LASTS[p] / 60.0)


func set_hour(h: float) -> void:
	g.G.hour = fposmod(h, 24.0)
	var p := phase(g.G.hour)
	if p == last: return
	var first := last < 0
	last = p
	if first or racing or g.world.is_empty() or g.world.indoor or g.world.area == "hotaru_glade": return
	tell()


func tell() -> void:
	if g.popup == null: g.popup = {"text": SAYS[phase()], "start": g.frame, "until": g.frame + 170, "plain": true}


# ------------------------------------------------------------------ who is out
func glad(id: String, p := -1) -> float:
	var k: float = OUT[id][phase() if p < 0 else p] if OUT.has(id) else 1.0
	if p >= 0: return k
	var w: Array = g.weather.draw(id)
	return k * w[0] + w[1]


# The hour and the sky together: when either changes, other spirits come out.
func mark() -> int: return phase() + 10 * g.weather.index()


func table(name: String, p := -1) -> Array:
	var now := p < 0
	if now: p = phase()
	var out := []
	var low := 99
	var high := 1
	var lives := []
	for w in g.D.wild[name]:
		low = mini(low, int(w.min))
		high = maxi(high, int(w.max))
		lives.append(w.spirit)
		var k: float = float(w.weight) * glad(w.spirit, -1 if now else p)
		if k > 0.0: out.append({"spirit": w.spirit, "min": int(w.min), "max": int(w.max), "weight": k})
	for v in GUESTS.get(name, []):
		if p in v[4]: out.append({"spirit": v[0], "min": v[1], "max": v[2], "weight": v[3] * 2.2 * (g.weather.draw(v[0])[0] if now else 1.0)})
	if now:   # rain and mist bring their own, wherever you are
		for id in g.weather.COMES.get(g.weather.kind(), []):
			if not id in lives: out.append({"spirit": id, "min": low, "max": high, "weight": 45.0})
	return out if not out.is_empty() else g.D.wild[name]


# "in the evening and at night", for the spirit book
func when(id: String) -> String:
	if not OUT.has(id) or id == "kohaku": return ""
	var best := []
	for i in 4: if OUT[id][i] >= 1.6: best.append(WHEN[i])
	var wet: String = g.weather.when(id)
	return " and ".join(best) + (", or " + wet if wet != "" else "")


# ------------------------------------------------------------------ the light
static func _mix(a, b, k: float): return a.lerp(b, k) if a is Vector3 or a is Vector4 else lerpf(a, b, k)


func _light(n: String, kind: String) -> Dictionary:
	if LIGHTS.has(n): return LIGHTS[n]
	var m: Dictionary = Look.MOODS[kind].duplicate()
	m.k = {"golden": 0.25, "dusk": 0.45}.get(kind, 0.0)
	m.c = Look.CLOUDS.get(kind, 0.0)
	m.tone = kind
	return m


# Everything a picture needs to know about the light right now, in a place whose own light is `kind`.
func light(kind: String, area := "") -> Dictionary:
	var h := here(area)
	if h < COURSE[0][0]: h += 24.0
	var i := 0
	while i < COURSE.size() - 2 and h >= COURSE[i + 1][0]: i += 1
	var k := smoothstep(0.0, 1.0, (h - COURSE[i][0]) / (COURSE[i + 1][0] - COURSE[i][0]))
	var a := _light(COURSE[i][1], kind)
	var b := _light(COURSE[i + 1][1], kind)
	var o := {}
	for n in ["dir", "sun", "sky", "gnd", "fog", "lamp", "k", "c"]: o[n] = _mix(a[n], b[n], k)
	o.dir = o.dir.normalized()
	o.tones = [a.tone, b.tone, k]
	# while the shade changes sides it melts away and comes back, as when a cloud goes by
	h = fposmod(h, 24.0)
	var fade := 1.0
	for s in SWAPS: fade = minf(fade, smoothstep(0.04, 0.50, absf(h - s)))
	o.lamp.w *= fade
	o.sun *= lerpf(0.80, 1.0, fade)
	g.weather.shade(o, area)
	o.map = "" if h >= SWAPS[0] and h < SWAPS[1] else ("e" if h >= SWAPS[1] and h < SWAPS[2] else "m")
	return o


# how dark it is, 0 to 1
func dark(area := "") -> float: return light("day", area).k


# Colours of a painted sky, moved to the hour.
const SKIES := [
	{"up": Color("#8db9e4"), "low": Color("#ffe0c0"), "a": Color("#d9bfc9"), "b": Color("#a9b48e"), "wood": Color("#8fa96a"), "far": Color("#b5bf7c"), "k": [0.45, 0.70, 0.45, 0.25, 0.20, 0.25]},
	{},
	{"up": Color("#6b6fb8"), "low": Color("#ffae6e"), "a": Color("#b9788e"), "b": Color("#96604f"), "wood": Color("#8a6238"), "far": Color("#b98a4c"), "k": [0.62, 0.86, 0.66, 0.60, 0.52, 0.52]},
	{"up": Color("#0f1a48"), "low": Color("#3f5aa0"), "a": Color("#2c3f7a"), "b": Color("#1d2c56"), "wood": Color("#1a2c48"), "far": Color("#243c58"), "k": [0.94, 0.88, 0.90, 0.90, 0.88, 0.86]}]
func skies(s: Dictionary, area: String) -> Dictionary:
	var h := here(area)
	var o := {}
	var p := phase(h)
	var q: Dictionary = SKIES[p]
	var i := 0
	for n in [["up", "up"], ["low", "low"], ["ha", "a"], ["hb", "b"], ["wood", "wood"], ["far", "far"]]:
		o[n[0]] = s[n[0]].lerp(q[n[1]], q.k[i]) if not q.is_empty() else s[n[0]]
		i += 1
	var w: Vector4 = g.weather.look(area)
	var c := maxf(w.y, w.z)
	o.cover = c
	if c > 0.0:   # one grey ceiling, a little brighter at the far edge
		for n in ["up", "low", "ha", "hb", "wood", "far"]:
			var l: float = o[n].get_luminance()
			var to: Color = Color(0.90, 1.0, 1.08) * (l * {"up": 0.92, "low": 0.90, "ha": 0.92, "hb": 0.80, "wood": 0.80, "far": 0.78}[n])
			if n == "wood" or n == "far": to = to.lerp(o[n], 0.45)
			o[n] = o[n].lerp(to, 0.88 * w.y)
			o[n] = o[n].lerp(o.low.lerp(Color.WHITE * minf(o.low.get_luminance() * 1.1, 0.93), 0.6) if n != "low" else o.low, {"up": 0.75, "low": 0.0, "ha": 0.86, "hb": 0.74, "wood": 0.50, "far": 0.34}[n] * w.z)
	o.phase = p
	return o


# ------------------------------------------------------------------ resting until later
func rest() -> void:
	if g.world.indoor or g.masks.swimming():
		g.popup = {"text": "Rest out under the open sky.", "start": g.frame, "until": g.frame + 110, "plain": true}
		return
	if g.world.area == "hotaru_glade":
		g.popup = {"text": "Here the moon never sets.", "start": g.frame, "until": g.frame + 110, "plain": true}
		return
	g.goal = []
	g.busy = true
	var p := phase()
	var rows := []
	var items := []
	for i in 4:
		if i == p: continue
		items.append(i)
		rows.append({"t": ["Morning", "Midday", "Evening", "Lantern night"][i], "i": "hour%d" % i})
	items.append(-1)
	rows.append({"t": "Walk on", "i": "back"})
	var c: int = await g.choose(items, {"title": "Rest until", "kind": "list", "rows": rows})
	g.card = null
	if c >= 0 and items[c] >= 0: await race(REST[items[c]])
	g.busy = false


# The day goes by while you watch.
func race(to: float) -> void:
	var from := hour()
	var far := fposmod(to - from, 24.0)
	var n := int(110 + far * 9.0)
	racing = true
	g.sfx("whoosh")
	for i in n:
		set_hour(from + far * smoothstep(0.0, 1.0, (i + 1) / float(n)))
		await g.tick
	racing = false
	g.weather.skip(far)
	g.sfx("heal")
	tell()
