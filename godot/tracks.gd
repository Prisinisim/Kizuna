# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Spirit tracks: seven shy spirits the Blight never found. Each leaves prints that begin by the road and
# show themselves a few steps at a time. The shape says who it is, the colour says which way its tale leans,
# and the den at the end is only lived in at the hours that spirit likes.
extends RefCounted

const ORDER := ["koro", "hiyo", "kuri", "akari", "numa", "nagi", "yuki"]
# way: the squares the trail runs through. den: where it lives. cut: stretches of the trail with no prints,
# in squares from its start. out: the times it is home (morning, day, evening, night), sky: or this weather
const ALL := {
	"koro": {"name": "KORO", "of": "ishikoma", "form": "trickster", "low": 5, "area": "komori", "out": [0, 1, 2, 3], "sky": "",
		"way": [[13, 30], [15, 31], [16, 33], [15, 35], [15, 37], [16, 38], [18, 38], [18, 37]], "den": [18, 36], "cut": [[6.6, 9.0]],
		"print": "Big round paws, pressed deep, and they go in loops. Something heavy that likes to play.",
		"hello": "A little stone lion cub tumbles out, trips over its own paws, and pretends it meant to.",
		"verse": "The Blight walked right past. It was being a statue at the time."},
	"hiyo": {"name": "HIYO", "of": "toribi", "form": "guardian", "low": 6, "area": "komori", "out": [0, 1], "sky": "",
		"way": [[9, 49], [7, 50], [4, 50], [3, 52], [5, 54], [9, 55], [14, 55], [18, 54], [21, 52]], "den": [21, 51], "cut": [[6.0, 8.2], [15.0, 17.6]],
		"print": "Tiny three-toed prints, each with a warm speck of ash. Something small that wakes with the sun.",
		"hello": "A round red chick hops out, puffs up as big as it can, and stands guard over your boots.",
		"verse": "It kept one egg warm all winter. The egg was a pebble. It does not mind."},
	"kuri": {"name": "KURI", "of": "hinoko", "form": "wildfire", "low": 9, "area": "tsurugi", "out": [2, 3], "sky": "",
		"way": [[10, 23], [8, 24], [5, 23], [3, 24], [5, 25], [8, 25], [9, 27], [10, 29], [9, 31], [7, 32], [5, 34], [2, 34]], "den": [2, 33], "cut": [[7.0, 9.4], [17.0, 19.6]],
		"print": "Small cat paws with a scorch at every toe. Something quick that comes out when the lamps are lit.",
		"hello": "A hearth cat peers out, both candle tails burning blue, and sneezes a spark.",
		"verse": "The forge went cold one night. By morning every fire in town was lit."},
	"akari": {"name": "AKARI", "of": "chochinbo", "form": "guardian", "low": 13, "area": "hotaru", "out": [3], "sky": "mist",
		"way": [[13, 8], [15, 8], [18, 8], [21, 8], [21, 11], [20, 13], [17, 13], [15, 14], [18, 15], [21, 15]], "den": [21, 14], "cut": [[9.6, 12.0], [16.0, 18.4]],
		"print": "Drops of wax, still soft, with a blue spark in each. Something that floats, and carries its own light.",
		"hello": "A paper lantern drifts up out of the dark, opens one eye, and glows a little brighter.",
		"verse": "It waits by the last gate each night, in case somebody is late home."},
	"numa": {"name": "NUMA", "of": "namazubo", "form": "wildfire", "low": 16, "area": "kawase", "out": [2, 3], "sky": "rain",
		"way": [[13, 28], [13, 30], [14, 31], [14, 33], [13, 35], [14, 37], [16, 36], [19, 36], [20, 38], [21, 37]], "den": [21, 36], "cut": [[6.0, 8.4], [13.6, 16.0]],
		"print": "A wide wet smear, with a thin line on each side like whiskers. It smells of rain.",
		"hello": "The mud blinks. Then the mud grins, shakes itself, and turns out to be a catfish.",
		"verse": "It felt the thunder coming and went out to meet it."},
	"nagi": {"name": "NAGI", "of": "kamaita", "form": "trickster", "low": 19, "area": "fuuga", "out": [1, 2], "sky": "",
		"way": [[10, 7], [7, 8], [4, 8], [2, 9], [2, 11], [3, 12], [5, 13], [8, 14], [9, 15], [6, 15], [3, 15]], "den": [3, 14], "cut": [[7.0, 9.6], [15.4, 17.8]],
		"print": "Light little prints, far apart, and beside them the grass is cut clean. Something very fast.",
		"hello": "A gust flips your collar up. When you look down, a weasel is sitting on your foot.",
		"verse": "Nobody saw the cut. Everybody saw the hat come down in two halves."},
	"yuki": {"name": "YUKI", "of": "tsukiusa", "form": "guardian", "low": 22, "area": "tenku", "out": [3], "sky": "mist",
		"way": [[13, 8], [16, 7], [19, 8], [21, 9], [21, 12], [18, 13], [14, 14], [13, 16], [15, 18], [19, 17], [21, 18]], "den": [21, 17], "cut": [[8.0, 10.6], [18.4, 21.0]],
		"print": "Two long prints and two short ones, over and over, shining a little. Something that hops by moonlight.",
		"hello": "Two long ears rise from the den. Then a white face, as calm as the moon.",
		"verse": "It holds the full moon up on the nights the sky is tired."}}
const STRIDE := {"ishikoma": 0.46, "toribi": 0.33, "hinoko": 0.36, "chochinbo": 0.52, "namazubo": 0.50, "kamaita": 0.52, "tsukiusa": 0.74}
const FIRST := 5          # prints you can see before you start to follow
const STILL := 190        # how long to keep still at a den
const TIMES := ["in the morning", "by day", "in the evening", "at night"]

var g
var here := []            # the trails in this land: {id, den, prints, shown, was, told}
var guest = null          # a spirit creeping out of its den: {id, x, y, u, t, yaw}
var close := 0.0          # how far the camera has come in


func _init(game) -> void: g = game


func fix_save() -> void:
	for k in ["hidden", "trails"]:
		if not g.G.flags.has(k): g.G.flags[k] = {}
	for k in g.G.flags.trails.keys():
		if ALL.has(k): g.G.flags.trails[k] = int(g.G.flags.trails[k])
		else: g.G.flags.trails.erase(k)


func found(id: String) -> bool: return g.G.flags.get("hidden", {}).has(id)
func count() -> int: return g.G.flags.get("hidden", {}).size()


# Is it home right now?
func home(id: String) -> bool:
	var T: Dictionary = ALL[id]
	return g.day.phase() in T.out or (T.sky != "" and g.weather.kind(T.area) == T.sky)


func when(id: String) -> String:
	var T: Dictionary = ALL[id]
	if T.out.size() == 4: return "at any hour"
	var o := []
	for i in T.out: o.append(TIMES[i])
	if T.sky != "": o.append("in the " + T.sky)
	return ", ".join(o.slice(0, -1)) + " or " + o[-1] if o.size() > 1 else o[0]


# ------------------------------------------------------------------ the trails in a land
func setup() -> void:
	fix_save()
	here = []
	guest = null
	close = 0.0
	if not g.G.flags.get("intro_done", false): return
	for id in ORDER:
		var T: Dictionary = ALL[id]
		if T.area != g.world.area: continue
		var pr := steps_of(id)
		var last: int = pr.size() if found(id) else clampi(int(g.G.flags.trails.get(id, FIRST)), FIRST, pr.size())
		here.append({"id": id, "den": Vector2i(T.den[0], T.den[1]), "prints": pr, "shown": last, "told": false})


# Where each print lies: {p: place in squares, a: which way it points, s: left or right}
static func steps_of(id: String) -> Array:
	var T: Dictionary = ALL[id]
	var c := Curve2D.new()
	c.bake_interval = 0.1
	var W := []
	for q in T.way: W.append(Vector2(q[0] + 0.5, q[1] + 0.5))
	W.append(Vector2(T.den[0] + 0.5, T.den[1] + 0.62))
	for i in W.size():
		var t := Vector2.ZERO
		if i > 0 and i < W.size() - 1: t = (W[i + 1] - W[i - 1]).normalized() * minf(W[i].distance_to(W[i - 1]), W[i].distance_to(W[i + 1])) * 0.24
		c.add_point(W[i], -t, t)
	var step: float = STRIDE[T.of]
	var out := []
	var d := 0.2
	var i := 0
	while d < c.get_baked_length() - 0.55:
		var gap := false
		for q in T.cut: if d > q[0] and d < q[1]: gap = true
		if not gap:
			var a := c.sample_baked(d)
			var b := c.sample_baked(d + 0.12)
			var dir := (b - a).normalized()
			var side := 1.0 if i % 2 == 0 else -1.0
			var wide: float = {"chochinbo": 0.16, "namazubo": 0.0, "tsukiusa": 0.0, "kamaita": 0.06}.get(T.of, 0.11)
			out.append({"p": a + Vector2(-dir.y, dir.x) * side * wide, "a": dir.angle(), "s": side})
			i += 1
		d += step
	return out


func den_at(x: int, y: int) -> bool:
	for t in here: if t.den.x == x and t.den.y == y: return true
	return false


func _at(x: int, y: int):
	for t in here: if t.den.x == x and t.den.y == y: return t
	return null


# Sixty times a second while you walk: the next prints show when you stand by the last ones.
func watch() -> void:
	if here.is_empty() or g.frame % 4 != 0: return
	var me: Vector2 = g.at_px(g.player) / 16.0
	for t in here:
		if found(t.id) or t.shown >= t.prints.size(): continue
		if g.masks.worn() == "rabbit" and me.distance_to(t.prints[0].p) < 7.0: t.shown = t.prints.size()   # the moon rabbit sees them all
		else:
			var next: Dictionary = t.prints[t.shown]
			var last: Dictionary = t.prints[t.shown - 1]
			var jump: bool = last.p.distance_to(next.p) > 1.4      # the prints break off: look around for more
			if me.distance_to(next.p) < (2.3 if jump else 2.7): t.shown += 1
			if t.shown >= t.prints.size() and not g.G.flags.get("den_tip", false):
				g.G.flags.den_tip = true
				g.masks.say_once("The trail ends at a den. Go and look inside.")
		g.G.flags.trails[t.id] = t.shown
		if not t.told and me.distance_to(t.prints[0].p) < 2.4:
			t.told = true
			if not g.G.flags.get("track_tip", false):
				g.G.flags.track_tip = true
				g.masks.say_once("Fresh tracks! Follow them to see who is hiding.")
			else: g.masks.say_once("Fresh tracks!")


# ------------------------------------------------------------------ at the den
func look(x: int, y: int) -> bool:
	var t = _at(x, y)
	if t == null: return false
	var id: String = t.id
	var T: Dictionary = ALL[id]
	g.busy = true
	if found(id):
		await g.say("A snug little den, lined with moss. %s left a flower in the doorway." % T.name)
	elif not home(id):
		await g.say(["The den is still warm, but nobody is in.", T.print, "It should be home " + when(id) + "."])
	else:
		await g.say(["Something holds its breath in the dark. Two eyes look out, then vanish.", T.print])
		if await g.yes_no("Crouch down and keep very still?", "Keep still", "Leave it be"): await meet(t)
	g.busy = false
	return true


func _moved() -> bool:
	if g.steer.length() > 0.22: return true
	for k in ["up", "down", "left", "right"]: if g.held.get(k, false): return true
	return false


# The free square beside the den where it will sit: next to you, but not on you.
func _seat(t: Dictionary) -> Vector2:
	var me := Vector2i(g.player.x, g.player.y)
	var best := Vector2(t.den) + Vector2(0.5, 0.5)
	var top := 99.0
	for d in [Vector2i(0, 1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var c: Vector2i = t.den + d
		if c == me or not g.walkable(c.x, c.y): continue
		var far := Vector2(c - me).length() + (0.4 if d.y == 0 else 0.0) + (0.7 if c.x == me.x and c.y < me.y else 0.0)
		if far < top:
			top = far
			best = Vector2(c) + Vector2(0.5, 0.5)
	return best


# Step back from the doorway, so there is room to come out, and turn to face it.
func _back_off(t: Dictionary) -> void:
	await g.settle()
	var me := Vector2i(g.player.x, g.player.y)
	var best := me
	var top := 99.0
	for o in [Vector2i(-1, 2), Vector2i(1, 2), Vector2i(0, 2), Vector2i(-2, 1), Vector2i(2, 1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-2, 0), Vector2i(2, 0)]:
		var c: Vector2i = t.den + o
		var d := c - me
		if not g.walkable(c.x, c.y) or g.tile_at(c.x, c.y) == g.TID.get("tallgrass", -1): continue
		if maxi(absi(d.x), absi(d.y)) > 2 or not g.walkable(floori(me.x + d.x / 2.0 + 0.5), floori(me.y + d.y / 2.0 + 0.5)): continue
		var far := Vector2(d).length() + absf(Vector2(o).length() - 2.2) * 2.0 + (1.0 if o.x == 0 else 0.0)
		if far < top:
			top = far
			best = c
	if best != me:
		await g.settle(best.x, best.y)
		g.player.x = best.x
		g.player.y = best.y
	var see: Vector2i = t.den - best
	g.player.facing = ("up" if see.y < 0 else "down") if absi(see.y) >= absi(see.x) else ("left" if see.x < 0 else "right")
	g.player.look = Vector2(see).normalized()
	g.player.look_for = g.player.facing


func meet(t: Dictionary) -> void:
	var T: Dictionary = ALL[t.id]
	await _back_off(t)
	var den := Vector2(t.den) + Vector2(0.5, 0.72)
	var seat := _seat(t)
	seat = seat.lerp(g.at_px(g.player) / 16.0, 0.12)
	guest = {"id": t.id, "p": den, "u": 0.0, "moving": false, "facing": seat - den, "glad": false}
	var calm := 0
	var u := 0.0
	var starts := 0
	var note := "Keep still..."
	g.popup = {"text": note, "start": g.frame, "until": g.frame + 99999, "plain": true}
	while calm < STILL:
		await g.tick
		close = minf(1.0, close + 1.0 / 50.0)
		if _moved():
			if u > 0.02 or calm > 40:
				starts += 1
				g.sfx("bump")
				g.popup = {"text": "It ducks back in. Keep very still...", "start": g.frame, "until": g.frame + 99999, "plain": true}
			calm = 0
		else: calm += 1
		# out in three little rushes, stopping to look at you after each
		var want := 0.0
		for k in 3: want += smoothstep(50.0 + k * 45.0, 68.0 + k * 45.0, float(calm)) / 3.0
		var before := u
		u = move_toward(u, want, 0.02 if want > u else 0.09)
		guest.u = u
		guest.moving = absf(u - before) > 0.001
		guest.p = den.lerp(seat, u)
		if calm in [51, 96, 141]: g.sfx("blip")
	g.popup = null
	guest.moving = false
	guest.facing = g.at_px(g.player) / 16.0 - seat
	guest.glad = true
	g.call_pal()
	g.sfx("heal")
	await g.wait(50)
	await g.say(T.hello)
	var s: Dictionary = make(t.id)
	g.sfx("catch")
	g.flash = 6
	g.tale_card = {"s": s, "born": g.frame, "form": T.form, "head": "At the end of the trail", "big": g.nice(T.name), "verse": T.verse,
		"foot": "%s the %s, a %s already. %s" % [g.nice(T.name), g.nice(g.SP(T.of).name), T.form, g.tales.GIFT[T.form]]}
	for k in 24: await g.tick
	await g.wait_press(["a", "b", "start"])
	g.sfx("blip")
	g.tale_card = null
	g.G.flags.hidden[t.id] = true
	g.G.flags.trails.erase(t.id)
	var full: bool = g.G.party.size() >= 6
	g.add_spirit(s)
	g.glow = {"cx": int(seat.x), "cy": int(seat.y), "start": g.frame, "col": Color(1.0, 0.90, 0.62)}
	await g.say(T.name + " wants to come along!" + (" It will wait at the spirit onsen." if full else ""))
	g.glow = null
	guest = null
	if count() == 1: await g.say("The Blight never found the ones who hid. There may be more, if you watch the ground.")
	elif count() == ORDER.size():
		g.sfx("levelup")
		await g.say(["That was the last of the hidden ones. All seven walk in the open again.", "They bring you what they saved, all together. You got 7 MOON DUMPLINGS!"] if g.D.items.has("moon_dumpling")
			else ["That was the last of the hidden ones. All seven walk in the open again.", "They tip out everything they saved in their dens. You got 3000 MON!"])
		if g.D.items.has("moon_dumpling"): g.G.bag.moon_dumpling = int(g.G.bag.get("moon_dumpling", 0)) + 7
		else: g.G.mon += 3000
	for k in 24:
		close = 1.0 - (k + 1) / 24.0
		await g.tick
	close = 0.0


# It has lived out here a good while: its tale has already taken shape.
func make(id: String) -> Dictionary:
	var T: Dictionary = ALL[id]
	var top := int(T.low)
	for s in g.G.party: top = maxi(top, int(s.lv) - 1)
	var s: Dictionary = g.make_spirit(T.of, top)
	s.nick = T.name
	s.bp = 25
	var t: Dictionary = g.tales.of(s)
	var k: String = g.tales.KEY[T.form]
	t.c[k] = g.tales.STEPS[1]
	t.form = T.form
	t.ch = 2
	t.verses = [T.verse, "Outside its den in " + g.guide.land_name(T.area) + ", it chose to walk with you."]
	t.mem[k] = t.verses[1]
	s.hp = g.max_hp(s)
	return s


# For the spirit book: what is known about the hidden one of this kind, or "".
func hint(of: String) -> String:
	for id in ORDER:
		var T: Dictionary = ALL[id]
		if T.of != of: continue
		if found(id): return g.nice(T.name) + ", from " + g.guide.land_name(T.area)
		if g.G.flags.lands.has(T.area): return "left tracks in " + g.guide.land_name(T.area)
	return ""


func found_kind(of: String) -> bool:
	for id in ORDER: if ALL[id].of == of and found(id): return true
	return false
