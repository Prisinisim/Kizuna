# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Knows the way: what the story asks of you next, where that is, and how to walk there.
extends RefCounted

const TOWNS := ["tsurugi", "hotaru", "kawase", "fuuga", "tenku"]
# the places on the map, south to north, with the hollows that hang off Komori
const LANDS := ["komori", "tsurugi", "hotaru", "kawase", "fuuga", "tenku"]
const HOLLOWS := ["komori_ash", "komori_quarry", "komori_pond"]
const PARENT := {"kawase": "kawase_isle", "fuuga": "fuuga_shelf", "hotaru": "hotaru_glade"}
const SECRETS := ["kawase_isle", "fuuga_shelf", "hotaru_glade"]   # only a mask can take you there
const SPOTS := {   # which spirit waits in which hollow, and its ring
	"fire": ["komori_ash", "g_hinoko", "Free the fire spirit in Ash Hollow", "Burn the thorns in the Bamboo Grove"],
	"earth": ["komori_quarry", "g_tsuchimaru", "Free the earth spirit in Mossy Quarry", "Move the boulder in the Bamboo Grove"],
	"water": ["komori_pond", "g_kappachi", "Free the water spirit in Kappa Pond", "Raise the stones to the Shrine Isle"]}

var g
var key := ""            # what the last answer was worked out from
var now := {}
var way := []            # cells from you to the next stop in this area


func _init(game) -> void:
	g = game


# {text, area, cells: where to stand or go, face: true if you act on it rather than step in it}
func quest() -> Dictionary:
	if g.calm.on: return {"text": g.calm.text}
	var f: Dictionary = g.G.flags
	var k: String = "%s|%d|%d|%d|%d|%s|%s|%s|%d|%s%s%d" % [g.G.area, g.G.party.size(), f.cleared.size(), f.guardians.size(), f.crests.size(), f.kaito_beaten, f.story_done, f.intro_done, f.shards.size(), f.get("kaito_free", false), f.get("naobi_free", false), g.blades.legends_made()] + str(g.masks.worn())
	if k != key:
		key = k
		now = _quest(f)
		way = []
	return now


func _quest(f: Dictionary) -> Dictionary:
	if not f.intro_done: return {"text": "The shrine is on fire!"}
	if f.story_done:
		if not f.get("kaito_free", false): return {"text": "Kaito is waiting at Tetsu's forge", "area": "tsurugi", "cells": [Vector2i(16, 13)], "face": true}
		if not f.get("naobi_free", false):
			var n: int = g.blades.legends_made()
			if n < 3: return {"text": "Forge three legendary blades (%d of 3)" % n, "area": "tsurugi", "cells": [Vector2i(17, 14)], "face": true}
			return {"text": "Someone is alone at the ring shrine", "area": "komori", "cells": [Vector2i(12, 3)], "face": true}
		return {"text": "Befriend the calmed spirits"}
	if not f.kaito_beaten:
		var stop := _first_block("komori", Vector2i(11, 30), Vector2i(11, 5))
		if stop.is_empty(): return {"text": "Face Kaito on the Shrine Isle", "area": "komori", "cells": [Vector2i(11, 5), Vector2i(12, 5)]}
		var s: Array = SPOTS[stop.ring]
		for sp in g.G.party:
			if g.SP(sp.id).ring == stop.ring: return {"text": s[3], "area": "komori", "cells": stop.cells, "face": true}
		if not f.guardians.has(s[1]):
			for n in g.D.areas[s[0]].npcs:
				if n.id == s[1]: return {"text": s[2], "area": s[0], "cells": [Vector2i(int(n.x), int(n.y))], "face": true}
		return {"text": "Bring your %s spirit along" % stop.ring}
	if g.shards_count() < 5:
		for t in TOWNS:
			if not f.crests.has(t):
				var town := ""
				for T in g.D.towns:
					if T.id == t: town = g.nice(T.name)
				return {"text": "Win the crest of " + town, "area": t + "_dojo", "cells": [Vector2i(5, 2)], "face": true}
	return {"text": "Take the shards to the Shrine Isle", "area": "komori", "cells": [Vector2i(11, 2)], "face": true}


func _map(area: String) -> Array:
	return g.world.map if g.world.area == area else g.D.areas[area].map


func _open(area: String, m: Array, c: Vector2i) -> int:
	if c.y < 0 or c.x < 0 or c.y >= m.size() or c.x >= m[0].size(): return 0
	var t: int = m[c.y][c.x]
	if not g.D.solid.has(t) and not g.D.solid.has(float(t)): return 1
	if g.world.area == area and g.masks.opens(t): return 3   # your mask makes a way, but a road is better
	if g.D.tiles[t] in ["bramble", "boulder", "deepwater", "mist"]:
		return 1 if g.G.flags.cleared.has("%s:%d,%d" % [area, c.x, c.y]) else 2
	return 0


# The first thing in the way between two cells, if every way is blocked: its ring and cells.
func _first_block(area: String, a: Vector2i, b: Vector2i) -> Dictionary:
	var m := _map(area)
	var p := path(area, a, [b], false, true)
	for c in p:
		if _open(area, m, c) == 2:
			var tile: String = g.D.tiles[m[c.y][c.x]]
			var cells := []
			for y in m.size():
				for x in m[y].size():
					if g.D.tiles[m[y][x]] == tile and absi(y - c.y) < 4 and absi(x - c.x) < 6: cells.append(Vector2i(x, y))
			return {"ring": g.field_ring(tile), "cells": cells}
	return {}


# Shortest walk, going round people. through = may pass thorns and the like, at a price.
func path(area: String, a: Vector2i, goals: Array, face := false, through := false) -> Array:
	var m := _map(area)
	var here: bool = g.world.area == area
	var want := {}
	for c in goals:
		want[c] = true
	var from := {a: a}
	var near := [a]
	var far := []        # cells behind something in the way wait until every open one is done
	while not near.is_empty() or not far.is_empty():
		if near.is_empty():
			near = far
			far = []
		var next := []
		for c in near:
			if want.has(c):
				var out := [c]
				while from[out[-1]] != out[-1]: out.append(from[out[-1]])
				out.reverse()
				return out
			for d in g.DIRS.values():
				var n: Vector2i = c + d
				if from.has(n): continue
				if face and want.has(n):
					from[n] = c
					next.append(n)
					continue
				var o := _open(area, m, n)
				if o == 0 or (o >= 2 and not through): continue
				if here and not want.has(n):
					var who = g.npc_at(n.x, n.y)
					if who != null and not who.get("roam", false): continue
				from[n] = c
				if o >= 2: far.append(n)
				else: next.append(n)
		near = next
	return []


# Doors and roads out of an area: [cell, where to]
func exits(area: String) -> Array:
	var out := []
	var A: Dictionary = g.D.areas[area]
	for set_ in [A.get("warps", {}), A.get("doors", {})]:
		for k in set_:
			if set_[k] is Dictionary:
				var p: PackedStringArray = k.split(",")
				if hush(set_[k].to): continue
				out.append([Vector2i(int(p[0]), int(p[1])), set_[k].to])
	var air: Dictionary = A.get("glide", {})
	if not air.is_empty() and g.masks.has("kite"):
		var m := _map(area)
		var gap: int = g.TID.gap
		for k in air:
			if hush(air[k].to): continue
			var d: Vector2i = g.DIRS[k]
			for y in m.size():
				for x in m[y].size():
					if int(m[y][x]) == gap or g.D.solid.has(m[y][x]): continue
					var c := Vector2i(x, y) + d
					var n := 0
					while c.x >= 0 and c.y >= 0 and c.y < m.size() and c.x < m[0].size() and int(m[c.y][c.x]) == gap:
						c += d
						n += 1
					if n > 0 and n <= g.masks.REACH and (c.x < 0 or c.y < 0 or c.y >= m.size() or c.x >= m[0].size()): out.append([Vector2i(x, y), air[k].to])
	return out


# A secret land stays off the map and the signs until you have found it.
func hush(a: String) -> bool:
	return a in SECRETS and not g.been(a)


# The next area to step into on the way from one to another.
func toward(a0: String, goal: String) -> String:
	var from := {a0: ""}
	var todo := [a0]
	while not todo.is_empty():
		var a: String = todo.pop_front()
		if a == goal:
			while from[a] != a0 and from[a] != "": a = from[a]
			return a
		for e in exits(a):
			if not from.has(e[1]):
				from[e[1]] = a
				todo.append(e[1])
	return ""


# The cells to head for in the area you are in now.
func here_cells() -> Array:
	var qn := quest()
	if not qn.has("area"): return []
	if qn.area == g.world.area: return [qn.cells, qn.get("face", false)]
	var hop := toward(g.world.area, qn.area)
	var cells := []
	for e in exits(g.world.area):
		if e[1] == hop: cells.append(e[0])
	return [cells, true]


var at := Vector2i(-99, -99)
var in_area := ""
var target := Vector2i(-1, -1)

# The walk from you to the next stop, worked out again whenever you change square.
func follow() -> Array:
	quest()
	var me := Vector2i(g.player.x, g.player.y)
	if me == at and in_area == g.world.area and not way.is_empty(): return way
	at = me
	in_area = g.world.area
	way = []
	target = Vector2i(-1, -1)
	var h := here_cells()
	if h.is_empty() or h[0].is_empty(): return []
	way = path(g.world.area, me, h[0], h[1], false)
	if way.is_empty(): way = path(g.world.area, me, h[0], h[1], true)
	if not way.is_empty(): target = way[-1]
	return way


func seen(id: String) -> bool:
	return g.G.flags.seen.has(id)


# Where a spirit lives, in words.
func homes(id: String) -> String:
	var out := []
	for a in LANDS + HOLLOWS + SECRETS:
		if a in SECRETS and not g.been(a): continue
		var A: Dictionary = g.D.areas[a]
		var hit := false
		for n in A.npcs:
			if n.get("spirit", "") == id and str(n.id).begins_with("g_"): hit = true
		for r in A.get("regions", []):
			for w in g.D.wild.get(r.wild, []):
				if w.spirit == id: hit = true
			for v in g.day.GUESTS.get(r.wild, []):
				if v[0] == id: hit = true
		var nm := land_name(a)
		if hit and not (nm in out): out.append(nm)
	if out.size() > 3: out = out.slice(0, 3) + ["farther north"]
	return ", ".join(out)


func land_name(a: String) -> String:
	for T in g.D.towns:
		if T.id == a: return g.nice(T.name)
	return {"komori": "Komori", "komori_ash": "Ash Hollow", "komori_quarry": "Mossy Quarry", "komori_pond": "Kappa Pond", "kawase_isle": "Lily Isles", "fuuga_shelf": "Cloud Shelf", "hotaru_glade": "Moonlit Glade"}.get(a, inside(a))


func inside(a: String) -> String:   # "the Hotaru dojo"
	var cut := a.rfind("_")
	if cut < 0: return a.capitalize()
	return "the %s %s" % [land_name(a.left(cut)).trim_suffix(" Town").trim_suffix(" Village"), a.substr(cut + 1)]
