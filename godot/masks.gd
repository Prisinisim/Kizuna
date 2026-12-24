# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Spirit masks: a spirit that trusts you enough carves its own face for you. Wear the kite to glide
# over gaps, the kappa to swim, the moon rabbit to see trails and sleeping spirits nobody else can.
extends RefCounted

const ORDER := ["kite", "kappa", "rabbit"]
const TRUST := 3         # how deep a bond must be before a spirit carves
const REACH := 8         # the widest gap a kite can cross, in squares
const ALL := {
	"kite": {"of": "takosuzume", "name": "Kite mask", "does": "Glide off cliffs and over gaps", "how": "Walk off an edge. The wind does the rest.",
		"verse": "It folded its best paper, and let the wind check the work.", "on": "Kite mask on: walk off an edge to glide"},
	"kappa": {"of": "kappachi", "name": "Kappa mask", "does": "Swim across rivers and lakes", "how": "Walk into any water. Look for islands.",
		"verse": "It says you may borrow the river, if you bow to it first.", "on": "Kappa mask on: walk into the water to swim"},
	"rabbit": {"of": "tsukiusa", "name": "Moon rabbit mask", "does": "See hidden trails and sleeping spirits", "how": "Watch for moonlight between the bushes.",
		"verse": "It carved one ear a little long, so you would hear the moon.", "on": "Moon rabbit mask on: look for moonlight in the bushes"}}
const GET := {"kawase_isle": "swim", "fuuga_shelf": "glide", "hotaru_glade": "sneak"}

var g
var card = null          # the page that shows a new mask
var fly = null           # a glide in the air: {from, to, t, n, dir, out}
var seen := 0.0          # how far the moonlit trails have opened, 0..1 (the 3D view moves it)


func _init(game = null) -> void:
	g = game


func fix_save() -> void:
	var have := []
	for m in g.G.get("masks", []):
		if ALL.has(m) and not (m in have): have.append(m)
	g.G.masks = have
	if not (g.G.get("mask", "") in have): g.G.mask = ""


func owned() -> Array:
	var out := []
	for m in ORDER:
		if m in g.G.get("masks", []): out.append(m)
	return out


func has(m: String) -> bool:
	return m in g.G.get("masks", [])


func worn() -> String:
	return "" if g.night else str(g.G.get("mask", ""))


# Which mask makes a way through this kind of square.
func key_to(tile: String) -> String:
	return {"water": "kappa", "deepwater": "kappa", "veil": "rabbit", "gap": "kite"}.get(tile, "")


# Can you walk here because of what you wear?
func opens(id: int) -> bool:
	var m := worn()
	if m == "": return false
	if m == "kappa": return id == g.TID.water or id == g.TID.deepwater
	return m == "rabbit" and id == g.TID.veil


func swimming() -> bool:
	return worn() == "kappa" and not g.world.is_empty() and opens(g.tile_at(g.player.x, g.player.y))


# The mask this kind of spirit carves, or "".
func of(id: String) -> String:
	for m in ORDER:
		if ALL[m].of == id: return m
	return ""


# Put one on, or take it off with "". Says no when you would sink, or be left in the bushes.
func wear(m: String, quiet := false) -> bool:
	if m == str(g.G.get("mask", "")): return true
	if g.D.solid.has(g.tile_at(g.player.x, g.player.y)) or g.D.solid.has(float(g.tile_at(g.player.x, g.player.y))):
		g.sfx("bump")
		say_once("Not here: you would sink" if swimming() else "Not here: step out of the bushes first")
		return false
	g.G.mask = m
	g.goal = []
	sleepers()
	g.sfx("select" if m == "" else "heal")
	if not quiet: say_once("Mask off" if m == "" else ALL[m].on)
	return true


# After each square: a splash as you go in, and who wakes into view.
var was_wet := false
func stepped() -> void:
	sleepers()
	var s := swimming()
	if s != was_wet: g.sfx("splash")
	was_wet = s


func say_once(t: String) -> void:
	g.popup = {"text": t, "start": g.frame, "until": g.frame + 130, "plain": true}


# The mask button: the next one you own, then none.
func swap() -> void:
	var o := [""] + owned()
	if o.size() < 2: return
	wear(o[(o.find(str(g.G.get("mask", ""))) + 1) % o.size()])


# Sleeping spirits show only to someone who wears the rabbit's face.
func sleepers() -> void:
	for n in g.world.npcs:
		if not n.get("asleep", false): continue
		n.hidden = worn() != "rabbit" or g.G.flags.woken.has(n.id) or (n.x == g.player.x and n.y == g.player.y)


# ------------------------------------------------------------------ gaps
# Where a leap from a square would come down: {cell} or {area}. Empty when it is too far.
func landing(a: Vector2i, dir: String) -> Dictionary:
	var d: Vector2i = g.DIRS[dir]
	var c := a + d
	if g.tile_at(c.x, c.y) != g.TID.gap: return {}
	for i in REACH + 1:
		if c.x < 0 or c.y < 0 or c.x >= g.world.w or c.y >= g.world.h:
			var out = g.world.def.get("glide", {}).get(dir)
			return {"cell": c + d * 3, "out": out} if out != null else {}
		if g.tile_at(c.x, c.y) != g.TID.gap:
			return {"cell": c} if g.walkable(c.x, c.y) else {}
		c += d
	return {}


# Off the edge. The kite opens, carries you over, and sets you down.
func glide(dir: String) -> bool:
	var a := Vector2i(g.player.x, g.player.y)
	var to := landing(a, dir)
	if to.is_empty(): return false
	g.busy = true
	g.goal = []
	g.goal_act = ""
	g.goal_push = ""
	g.player.facing = dir
	g.player.look = Vector2.ZERO
	g.player.vel = Vector2.ZERO
	await _fly(g.at_px(g.player), g._mid(to.cell), to.has("out"), false)
	if to.has("out"):
		var o: Dictionary = to.out
		land_in = dir
		await g.change_area(o.to, int(o.x), int(o.y), dir)
	g.busy = false
	g.player.walked = 0.0
	return true


func _fly(a: Vector2, b: Vector2, out: bool, into: bool) -> void:
	var n := int(clampf(a.distance_to(b) / 2.35, 26.0, 90.0))
	fly = {"t": 0.0, "h": 0.55 + a.distance_to(b) / 160.0, "out": out, "into": into}
	g.sfx("whoosh")
	g.player.moving = true
	for i in n:
		var k := (i + 1) / float(n)
		fly.t = k
		g.put_px(a.lerp(b, k))
		if out and k > 0.55: break
		await g.tick
	g.player.moving = false
	if not out: g.sfx("bump")
	fly = null


# How high you are above the ground right now, and how far the kite is open.
func height() -> float:
	if fly == null: return 0.0
	var k: float = fly.t
	var up := smoothstep(0.0, 0.22, k)
	return fly.h * (up if fly.out else up * (1.0 - smoothstep(0.70, 1.0, k)))


func sail() -> float:
	if fly == null: return 0.0
	return smoothstep(0.0, 0.12, fly.t) * (1.0 if fly.out else 1.0 - smoothstep(0.90, 1.0, fly.t))


# Arriving from another land by air: the last stretch of the flight.
var land_in := ""
func fly_in_start() -> void:
	if land_in == "": return
	fly = {"t": 0.45, "h": 0.9, "out": false, "into": true, "to": g.at_px(g.player)}
	g.put_px(fly.to - Vector2(g.DIRS[land_in]) * 16.0 * 2.6)


func fly_in() -> void:
	if land_in == "": return
	var a: Vector2 = g.at_px(g.player)
	for i in 34:
		fly.t = lerpf(0.45, 1.0, (i + 1) / 34.0)
		g.put_px(a.lerp(fly.to, (i + 1) / 34.0))
		await g.tick
	g.sfx("bump")
	fly = null
	land_in = ""


# Walked straight at a square that is not open: does your mask, or one in your bag, help?
func walk_at(c: Vector2i, dir: String) -> bool:
	if worn() == "kite" and g.tile_at(c.x, c.y) == g.TID.gap:
		return await glide(dir)
	return false


# The word on the action button for a square like this, or "".
func verb(tile: String) -> String:
	var m := key_to(tile)
	if m == "" or not has(m) or (m == worn() and m != "kite"): return ""
	return {"kite": "Glide", "kappa": "Swim", "rabbit": "Look"}[m]


# The action button on water, a gap or moonlit bushes. True when it was handled here.
func use(at: Vector2i, tile: String) -> bool:
	var m := key_to(tile)
	if m == "": return false
	if has(m):
		if m != worn() and not wear(m, m == "kite"): return true
		if m == "kite":
			if landing(Vector2i(g.player.x, g.player.y), g.player.facing).is_empty():
				await g.say("Too far to glide from here. Look for an island straight ahead, eight steps away or less.")
			else: await glide(g.player.facing)
		return true
	match tile:
		"gap": await g.say(["The ground just stops. Clouds drift by far below.", "The far side is too far to jump. A kite could make it."])
		"veil": await g.say("Thick bushes. For a moment something glimmers behind them, like moonlight.")
		"water": await g.say("The water is calm and clear, and much too deep to wade.")
		_: return false
	return true


# ------------------------------------------------------------------ getting one
# A spirit in your party whose bond has grown deep enough, and whose mask you don't have yet.
func due() -> Dictionary:
	for s in g.G.party:
		if s.hp <= 0 or g.bond_level(s) < TRUST: continue
		for m in ORDER:
			if ALL[m].of == s.id and not has(m): return {"s": s, "m": m}
	return {}


func give(s: Dictionary, m: String) -> void:
	var M: Dictionary = ALL[m]
	g.busy = true
	await g.settle()
	var first: bool = g.G.masks.is_empty()
	var nm: String = g.name_of(s)
	g.call_pal()
	await g.wait(20)
	await g.say([nm + " has been hiding something behind its back.", nm + " holds it out to you. It has carved its own face from driftwood!"] if m == "kappa"
		else [nm + " has been busy with paper and glue all morning.", nm + " drops something into your hands. It is its own face!"] if m == "kite"
		else [nm + " taps your knee and looks away.", nm + " has carved you a face like its own. It is still warm."])
	g.sfx("levelup")
	g.flash = 3
	card = {"m": m, "born": g.frame, "head": "A gift from " + nm, "foot": M.how}
	for k in 30: await g.tick
	await g.wait_press(["a", "b", "start"])
	g.sfx("blip")
	card = null
	g.G.masks.append(m)
	wear(m, true)
	if first:
		await g.say(["Spirits that trust you deeply will carve you a mask of their face.", "Wear one at a time. " + ("Tap the mask button" if g.ui.touch else "Press F, or click the mask button,") + " to change it."])
	g.busy = false


# ------------------------------------------------------------------ sleeping spirits
func wake(n: Dictionary) -> void:
	var sp: Dictionary = g.SP(n.spirit)
	var food: String = sp.likes
	var nm: String = sp.name
	var dish: String = g.D.items[food].name
	await g.say("%s is fast asleep. Its nose twitches. It must be dreaming of %s." % [nm, dish])
	if int(g.G.bag.get(food, 0)) < 1:
		await g.say("If you had a " + dish + ", the smell might wake it.")
		return
	if not await g.yes_no("Hold a %s under its nose?" % dish, "Offer it", "Let it sleep"): return
	g.G.bag[food] = int(g.G.bag[food]) - 1
	if g.G.bag[food] <= 0: g.G.bag.erase(food)
	n.stir = true
	g.glow = {"cx": n.x, "cy": n.y, "start": g.frame, "col": Color(0.80, 0.72, 1.0)}
	g.sfx("heal")
	await g.wait(70)
	g.glow = null
	var top := 5
	for s in g.G.party: top = maxi(top, int(s.lv))
	var s: Dictionary = g.make_spirit(n.spirit, maxi(5, top - 1))
	s.bp = 45
	g.G.flags.woken[n.id] = true
	await g.say([nm + " opens one eye, then both, and finishes it in one bite.", nm + " looks at your mask, then at you, and decides to come along!"])
	g.sfx("levelup")
	n.hidden = true
	var full: bool = g.G.party.size() >= 6
	g.add_spirit(s)
	await g.say(nm + " joined you!" + (" It will wait at the shrine." if full else ""))
