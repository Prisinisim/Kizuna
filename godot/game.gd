# Kizuna - Spirit Samurai. (c) 2026 Prisinisim. All rights reserved.
# The game itself, drawn on a 160x144 screen. Logic runs as coroutines
# that wait on the 60 per second "tick" signal.
extends Node2D

signal tick

const Data = preload("res://data.gd")
const TEX_TILES = preload("res://assets/tiles.png")
const TEX_SPRITES = preload("res://assets/sprites.png")
const TEX_SPIRITS = preload("res://assets/spirits.png")
const TEX_FONT = preload("res://assets/font.png")
const TEX_TITLE = preload("res://assets/title.png")
const TEX_BATTLE = preload("res://assets/battle.png")
const TEX_SAMURAI = preload("res://assets/samurai.png")

const W := 160
const H := 144
const T := 16
const SAVE_PATH := "user://kizuna_save2.json"
const SETTINGS_PATH := "user://kizuna_settings.json"
const DIRS := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const OPPOSITE := {"up": "down", "down": "up", "left": "right", "right": "left"}

const INK := Color8(38, 26, 36)
const PAPER := Color8(255, 248, 230)
const CREAM := Color8(244, 228, 192)
const RED := Color8(222, 74, 60)
const RED_DARK := Color8(150, 40, 48)
const GOLD := Color8(238, 176, 56)
const GOLD_LIGHT := Color8(255, 230, 120)
const GREEN := Color8(98, 190, 88)
const GREEN_LIGHT := Color8(170, 226, 120)
const SLATE := Color8(70, 70, 94)
const SLATE_LIGHT := Color8(166, 166, 184)
const BLUE := Color8(72, 150, 226)
const PURPLE := Color8(134, 92, 172)
const BLIGHT_TINT := Color(0.86, 0.66, 1.0)
const RING_COLORS := {
	"fire": Color8(222, 74, 60), "water": Color8(60, 120, 192), "wind": Color8(40, 140, 120),
	"earth": Color8(156, 100, 60), "sky": Color8(134, 92, 172),
}

var D: Dictionary = Data.DATA
var TID := {}          # tile name -> logical id
var GFX := {}          # tile gfx name -> sheet index
var cell_gfx := []     # precomputed sheet index for every map cell (-1 = dynamic)

# input
var held := {}
var queued := {}
var pressed := {}

var frame := 0
var mode := "boot"
var tb = null          # text box {lines, chars, arrow}
var menus := []
var toast = null
var popup = null
var flash := 0
var fade := 0.0
var wipe := 0.0
var glow = null
var summary = null
var fast_text := false
var snd = null
var w3d = null
var w3d_scale := 2.0

var G := {}            # saved state
var world := {}
var player := {}
var region := ""
var B = null           # battle state
var TITLE := {"items": [], "cur": 0}
var night := false     # the intro happens at night
var ending = null      # a full-screen card: "chapter1" or "credits"
var music_level := 7
var sound_level := 7
var show_mon := false  # the MON box in the corner, in menus and shops
var roam_hit = null    # a wild spirit that walked into you
var busy := false      # a scene is playing; wild spirits hold still


func _ready() -> void:
	for i in D.tiles.size():
		TID[D.tiles[i]] = i
	for i in D.tile_gfx.size():
		GFX[D.tile_gfx[i]] = i
	_load_settings()
	snd = preload("res://sound.gd").new()
	add_child(snd)
	snd.set_levels(music_level, sound_level)
	main_loop()


func sfx(n: String) -> void:
	if snd != null:
		snd.play(n)


func bgm(n: String) -> void:
	if snd != null:
		snd.music(n)


func set_held(b: String, on: bool) -> void:
	if on and not held.get(b, false):
		queued[b] = true
	held[b] = on


func _physics_process(_delta: float) -> void:
	frame += 1
	pressed = queued
	queued = {}
	if flash > 0:
		flash -= 1
	if mode == "world" and not busy and not night and tb == null and menus.is_empty() and ending == null \
			and summary == null and fade <= 0.0 and not world.is_empty():
		roam_update()
	if pressed.has("select") and (mode == "world" or mode == "title"):
		fast_text = not fast_text
		toast = {"text": "TEXT FAST" if fast_text else "TEXT NORMAL", "until": frame + 90}
		_save_settings()
	tick.emit()
	queue_redraw()


func is_pressed(b: String) -> bool:
	return pressed.has(b)


func any_pressed(bs: Array) -> bool:
	for b in bs:
		if pressed.has(b):
			return true
	return false


func wait(n: int) -> void:
	for i in n:
		await tick


func wait_press(bs: Array = ["a", "b"]) -> void:
	while true:
		await tick
		if any_pressed(bs):
			return


# ------------------------------------------------------------------ text helpers
func wrap_text(s: String, n: int) -> Array:
	var lines := []
	var line := ""
	for w in s.split(" ", false):
		if line == "":
			line = w
		elif (line + " " + w).length() <= n:
			line += " " + w
		else:
			lines.append(line)
			line = w
	if line != "":
		lines.append(line)
	return lines


func pad(s, n: int) -> String:
	var t := str(s)
	while t.length() < n:
		t += " "
	return t.substr(0, n)


func pad_l(s, n: int) -> String:
	var t := str(s)
	while t.length() < n:
		t = " " + t
	return t.substr(t.length() - n, n)


# ------------------------------------------------------------------ text box and menus
func say(paras, keep := false) -> void:
	if paras is String:
		paras = [paras]
	for p in paras:
		var lines := wrap_text(p, 24)
		var i := 0
		while i < lines.size():
			var page: Array = lines.slice(i, i + 2)
			var total := 0
			for l in page:
				total += l.length()
			tb = {"lines": page, "chars": 0, "arrow": false}
			while tb != null and tb.chars < total:
				await tick
				if tb == null:
					break
				if any_pressed(["a", "b"]):
					tb.chars = total
				else:
					tb.chars += 3 if fast_text else 1
			if tb == null:
				tb = {"lines": page, "chars": total, "arrow": true}
			tb.arrow = true
			await wait_press(["a", "b"])
			sfx("blip")
			i += 2
	if not keep:
		tb = null
	elif tb != null:
		tb.arrow = false


func set_text(lines) -> void:
	tb = null if lines == null else {"lines": lines, "chars": 999, "arrow": false}


func choose(items: Array, o := {}) -> int:
	var cols: int = o.get("cols", 1)
	var row_h: int = o.get("row_h", 14)
	var rows := int(ceil(items.size() / float(cols)))
	var longest := 0
	for it in items:
		longest = max(longest, str(it).length())
	var m := {
		"items": items, "cols": cols, "row_h": row_h, "cur": o.get("start", 0),
		"footer": o.get("footer", null), "col_w": o.get("col_w", 0),
		"x": o.get("x", 0), "y": o.get("y", 0),
		"w": o.get("w", 24 + longest * 6),
		"h": o.get("h", 12 + rows * row_h + (14 if o.has("footer") else 0)),
	}
	if m.cur >= items.size():
		m.cur = 0
	menus.append(m)
	var result := -1
	while true:
		await tick
		var n := items.size()
		var before_cur: int = m.cur
		if is_pressed("up") and m.cur - cols >= 0:
			m.cur -= cols
		if is_pressed("down") and m.cur + cols < n:
			m.cur += cols
		if cols > 1:
			if is_pressed("left") and m.cur % cols > 0:
				m.cur -= 1
			if is_pressed("right") and m.cur % cols < cols - 1 and m.cur + 1 < n:
				m.cur += 1
		if m.cur != before_cur:
			sfx("blip")
		if is_pressed("a"):
			result = m.cur
			sfx("select")
			break
		if o.get("cancel", true) and is_pressed("b"):
			result = -1
			break
	menus.erase(m)
	return result


func yes_no(question: String) -> bool:
	await say(question, true)
	var c := await choose(["YES", "NO"], {"x": 110, "y": 58})
	tb = null
	return c == 0


# ------------------------------------------------------------------ spirits
func SP(id: String) -> Dictionary:
	return D.spirits[id]


func stat_of(s: Dictionary, k: String) -> int:
	var b: int = int(SP(s.id)[k])
	var lv: int = int(s.lv)
	var v: int
	if k == "hp":
		v = int(floor(b * 2 * lv / 100.0)) + lv + 10
	else:
		v = int(floor(b * 2 * lv / 100.0)) + 5
	var bl := bond_level(s)
	if bl > 0:
		v = int(floor(v * (1.0 + BOND_BOOST * bl)))
	return v


# A spirit's bond grows as you fight together and share food. Each level makes it stronger.
const BOND_STEPS := [10, 25, 45, 70, 100, 135, 175, 220, 270, 325]
const BOND_BOOST := 0.03


func bond_level(s: Dictionary) -> int:
	var bp: int = int(s.get("bp", 0))
	var lv := 0
	for need in BOND_STEPS:
		if bp >= need:
			lv += 1
	return lv


func bond_gain(s: Dictionary, n: int, quiet := false) -> void:
	var old := bond_level(s)
	var old_max := max_hp(s)
	s.bp = int(s.get("bp", 0)) + n
	var now := bond_level(s)
	if now > old:
		s.hp += max_hp(s) - old_max
		if B != null and B.party.size() > B.me and B.party[B.me] == s:
			B.me_hp = float(s.hp)
		if quiet:
			return
		sfx("levelup")
		flash = 3
		await say([name_of(s) + "'s BOND rose to level " + str(now) + "!", "Its strength grew."])
		if not G.flags.get("bond_tip", false):
			G.flags.bond_tip = true
			await say(["Bond grows when you fight together.", "Share food from your BAG to grow it faster. Food a spirit likes counts double."])


func max_hp(s: Dictionary) -> int:
	return stat_of(s, "hp")


func exp_for(lv: int) -> int:
	return lv * lv * lv


func make_spirit(id: String, lv: int) -> Dictionary:
	var learned := []
	for pair in SP(id).learn:
		if int(pair[0]) <= lv:
			learned.append(pair[1])
	var moves := learned.slice(max(0, learned.size() - 4))
	var s := {"id": id, "lv": lv, "exp": exp_for(lv), "hp": 0, "moves": moves}
	s.hp = max_hp(s)
	return s


func name_of(s: Dictionary) -> String:
	return SP(s.id).name


func power_of(s: Dictionary) -> int:
	return max_hp(s) + stat_of(s, "atk") + stat_of(s, "def") + stat_of(s, "spd")


# ------------------------------------------------------------------ saving
func fresh_flags(intro_done: bool) -> Dictionary:
	return {"chests": {}, "cleared": {}, "guardians": {}, "kaito_beaten": false, "shard": false,
		"intro_done": intro_done, "respawn": [D.start_area, int(D.start.x), int(D.start.y)],
		"beaten": {}, "crests": {}, "shards": {}, "visited": [D.start_area], "story_done": false}


func new_game() -> void:
	G = {
		"area": D.start_area,
		"player": {"x": int(D.intro_start.x), "y": int(D.intro_start.y), "facing": D.intro_start.facing},
		"party": [], "storage": [], "bag": D.start_items.duplicate(true), "gear": [], "equip": {},
		"mon": int(D.start_mon), "sam": {"hp": 1}, "flags": fresh_flags(false),
	}


func save_game() -> bool:
	G.player = {"x": player.x, "y": player.y, "facing": player.facing}
	G.area = world.area
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(G))
	f.close()
	return true


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func _fix_spirit(s: Dictionary) -> void:
	for k in ["lv", "exp", "hp"]:
		s[k] = int(s[k])
	s.bp = int(s.get("bp", 0))


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary) or not parsed.has("party") or parsed.party.is_empty():
		return false
	G = parsed
	G.player.x = int(G.player.x)
	G.player.y = int(G.player.y)
	for s in G.party:
		_fix_spirit(s)
	for s in G.storage:
		_fix_spirit(s)
	for k in G.bag:
		G.bag[k] = int(G.bag[k])
	if not G.has("sam"):
		G.sam = {"hp": 1}
	G.sam.hp = int(G.sam.hp)
	var fresh := fresh_flags(true)
	for k in fresh:
		if not G.flags.has(k):
			G.flags[k] = fresh[k]
	# saves from chapter 1 had one map; their places now belong to KOMORI
	if not G.has("area") or not D.areas.has(G.area):
		G.area = D.start_area
	for k in ["chests", "cleared"]:
		var moved := {}
		for key in G.flags[k]:
			moved[key if ":" in key else D.start_area + ":" + key] = true
		G.flags[k] = moved
	if G.flags.respawn.size() == 2:
		G.flags.respawn = [D.start_area, int(G.flags.respawn[0]), int(G.flags.respawn[1])]
	G.flags.respawn = [str(G.flags.respawn[0]), int(G.flags.respawn[1]), int(G.flags.respawn[2])]
	if G.flags.shard and not G.flags.shards.has("water"):
		G.flags.shards["water"] = true
	if not G.has("mon"):
		G.mon = int(D.start_mon)
	G.mon = int(G.mon)
	var known := []
	for g in G.get("gear", []):
		if D.gear.has(g):
			known.append(g)
	G.gear = known
	if not G.has("equip"):
		G.equip = {}
		for g in G.gear:
			if not G.equip.has(D.gear[g].slot):
				G.equip[D.gear[g].slot] = g
	return true


func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		var p = JSON.parse_string(f.get_as_text())
		if p is Dictionary:
			fast_text = bool(p.get("fast_text", false))
			music_level = int(p.get("music", 7))
			sound_level = int(p.get("sound", 7))


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"fast_text": fast_text, "music": music_level, "sound": sound_level}))


# ------------------------------------------------------------------ world
func setup_world() -> void:
	var A: Dictionary = D.areas[G.area]
	var m := []
	for row in A.map:
		m.append(row.duplicate())
	var npcs := []
	for n in A.npcs:
		var c: Dictionary = n.duplicate(true)
		c.x = int(c.x)
		c.y = int(c.y)
		c.hidden = false
		c.ox = 0
		c.oy = 0
		c.bubble = false
		npcs.append(c)
	world = {"map": m, "npcs": npcs, "w": m[0].size(), "h": m.size(), "area": G.area, "def": A,
		"indoor": bool(A.indoor), "houses": A.get("houses", [])}
	var pre: String = G.area + ":"
	for key in G.flags.chests:
		if not key.begins_with(pre):
			continue
		var parts: PackedStringArray = key.trim_prefix(pre).split(",")
		world.map[int(parts[1])][int(parts[0])] = TID.chest_open
	for key in G.flags.cleared:
		if not key.begins_with(pre):
			continue
		var parts: PackedStringArray = key.trim_prefix(pre).split(",")
		var cx := int(parts[0])
		var cy := int(parts[1])
		world.map[cy][cx] = TID.stones if world.map[cy][cx] == TID.deepwater else TID.grass
	for n in world.npcs:
		if G.flags.guardians.has(n.id):
			n.hidden = true
		if n.id == "t5_kaito" and G.flags.beaten.has(n.id):
			n.hidden = true
	if G.flags.kaito_beaten and not npc("rival").is_empty():
		npc("rival").hidden = true
	if G.flags.intro_done and not npc("blight").is_empty():
		npc("blight").hidden = true
	if not G.flags.intro_done:
		pass
	elif not A.indoor:
		spawn_roamers()
	player = {"x": int(G.player.x), "y": int(G.player.y), "ox": 0, "oy": 0, "facing": G.player.facing,
		"moving": false, "parity": false, "turn_wait": 0, "last_move": -10}
	region = region_at(player.y)
	_build_cell_gfx()


func _build_cell_gfx() -> void:
	cell_gfx = []
	for y in world.h:
		var row := []
		for x in world.w:
			row.append(_gfx_for(x, y))
		cell_gfx.append(row)


func _is(x: int, y: int, names: Array) -> bool:
	if y < 0 or y >= world.h or x < 0 or x >= world.w:
		return true
	return D.tiles[world.map[y][x]] in names


func _gfx_for(x: int, y: int) -> int:
	var tname: String = D.tiles[world.map[y][x]]
	match tname:
		"grass":
			var hsh := (x * 73 + y * 151 + x * y * 7) % 11
			if hsh == 0:
				return GFX.grass2
			if hsh == 5:
				return GFX.grass3
			return GFX.grass
		"path":
			var mk := ["path", "door"]
			var mask := 0
			if _is(x, y - 1, mk): mask |= 1
			if _is(x + 1, y, mk): mask |= 2
			if _is(x, y + 1, mk): mask |= 4
			if _is(x - 1, y, mk): mask |= 8
			return GFX["path_%d" % mask]
		"water", "deepwater", "stones":
			return -1
		"roof", "roof_edge":
			var rk := ["roof", "roof_edge"]
			var v := 0
			if x > 0 and D.tiles[world.map[y][x - 1]] in rk: v |= 1
			if x < world.w - 1 and D.tiles[world.map[y][x + 1]] in rk: v |= 2
			return GFX["%s_%d" % [tname, v]]
		"chest", "chest_open":
			return -1
	return GFX[tname]


func _water_gfx(x: int, y: int) -> int:
	var mask := 0
	var wk := ["water", "deepwater", "stones"]
	if _is(x, y - 1, wk): mask |= 1
	if _is(x + 1, y, wk): mask |= 2
	if _is(x, y + 1, wk): mask |= 4
	if _is(x - 1, y, wk): mask |= 8
	var ph := (frame / 32) % 2
	return GFX["water%d_%d" % [ph, mask]]


func npc(id: String) -> Dictionary:
	for n in world.npcs:
		if n.id == id:
			return n
	return {}


func tile_at(x: int, y: int) -> int:
	if y < 0 or y >= world.h or x < 0 or x >= world.w:
		return TID.tree
	return world.map[y][x]


func npc_at(x: int, y: int):
	for n in world.npcs:
		if n.hidden:
			continue
		if (n.x == x and n.y == y) or (n.has("mv") and n.tx == x and n.ty == y):
			return n
	return null


func walkable(x: int, y: int) -> bool:
	return not (tile_at(x, y) in D.solid) and npc_at(x, y) == null


func region_info(y: int) -> Dictionary:
	var regs: Array = world.def.regions
	var best: Dictionary = regs[0]
	for r in regs:
		if y >= int(r.from):
			best = r
	return best


func region_at(y: int) -> String:
	return region_info(y).name


# ------------------------------------------------------------------ drawing helpers
func box(x: int, y: int, w: int, h: int) -> void:
	draw_rect(Rect2(x + 1, y + 1, w - 2, h - 2), PAPER)
	# rounded ink border
	draw_rect(Rect2(x + 2, y, w - 4, 1), INK)
	draw_rect(Rect2(x + 2, y + h - 1, w - 4, 1), INK)
	draw_rect(Rect2(x, y + 2, 1, h - 4), INK)
	draw_rect(Rect2(x + w - 1, y + 2, 1, h - 4), INK)
	draw_rect(Rect2(x + 1, y + 1, 1, 1), INK)
	draw_rect(Rect2(x + w - 2, y + 1, 1, 1), INK)
	draw_rect(Rect2(x + 1, y + h - 2, 1, 1), INK)
	draw_rect(Rect2(x + w - 2, y + h - 2, 1, 1), INK)
	# inner accent line and a soft shade
	draw_rect(Rect2(x + 3, y + 2, w - 6, 1), RED)
	draw_rect(Rect2(x + 3, y + h - 3, w - 6, 1), RED)
	draw_rect(Rect2(x + 2, y + 3, 1, h - 6), RED)
	draw_rect(Rect2(x + w - 3, y + 3, 1, h - 6), RED)
	draw_rect(Rect2(x + 3, y + h - 4, w - 6, 1), CREAM)


func glyph_index(ch: String) -> int:
	if ch == "~":
		ch = "x"
	elif ch == "^":
		ch = "v"
	else:
		ch = ch.to_upper()
	var i: int = D.font.find(ch)
	return i if i >= 0 else D.font.find("?")


func text(s, x: int, y: int, col: Color = INK, scale: int = 1) -> void:
	var t := str(s)
	for i in t.length():
		var gi := glyph_index(t[i])
		draw_texture_rect_region(TEX_FONT, Rect2(x + i * 6 * scale, y, 6 * scale, 8 * scale), Rect2(gi * 6, 0, 6, 8), col)


func text_shadow(s, x: int, y: int, col: Color, shadow: Color) -> void:
	text(s, x + 1, y + 1, shadow)
	text(s, x, y, col)


func tile_draw(idx: int, x: int, y: int) -> void:
	draw_texture_rect_region(TEX_TILES, Rect2(x, y, 16, 16), Rect2(idx * 16, 0, 16, 16))


func sprite_draw(idx: int, x: int, y: int, flip := false) -> void:
	if flip:
		draw_set_transform(Vector2(x + 16, y), 0, Vector2(-1, 1))
		draw_texture_rect_region(TEX_SPRITES, Rect2(0, 0, 16, 16), Rect2(idx * 16, 0, 16, 16))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(TEX_SPRITES, Rect2(x, y, 16, 16), Rect2(idx * 16, 0, 16, 16))


func sprite_index(who: String, fr: String) -> int:
	return D.people.find(who) * D.frames.size() + D.frames.find(fr)


func spirit_draw(id: String, x: int, y: int, flip := false, sink := 0, col := Color.WHITE) -> void:
	var i: int = D.spirit_order.find(id)
	var hgt := 40 - sink
	if hgt <= 0:
		return
	if flip:
		draw_set_transform(Vector2(x + 40, y + sink), 0, Vector2(-1, 1))
		draw_texture_rect_region(TEX_SPIRITS, Rect2(0, 0, 40, hgt), Rect2(i * 40, 0, 40, hgt), col)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(TEX_SPIRITS, Rect2(x, y + sink, 40, hgt), Rect2(i * 40, 0, 40, hgt), col)


func ring_tag(ring: String, x: int, y: int) -> void:
	var label := ring.to_upper()
	var w := label.length() * 6 + 5
	draw_rect(Rect2(x, y, w, 10), RING_COLORS.get(ring, SLATE))
	text(label, x + 3, y + 1, PAPER)


# ------------------------------------------------------------------ rendering
func _draw() -> void:
	if not (mode == "world" and use_3d()):
		draw_rect(Rect2(0, 0, W, H), INK if mode == "world" else PAPER)
	match mode:
		"world":
			draw_world()
		"battle":
			draw_battle()
		"title":
			draw_title()
		"boot":
			draw_rect(Rect2(0, 0, W, H), INK)
	if ending != null:
		draw_ending()
	if summary != null:
		draw_summary()
	draw_glow()
	draw_menus()
	draw_text_box()
	if show_mon and G.has("mon"):
		var ms: String = str(G.mon) + " MON"
		var mw: int = ms.length() * 6 + 14
		box(0, 0, mw, 18)
		text(ms, 7, 5)
	if toast != null and frame < toast.until:
		var tw: int = toast.text.length() * 6 + 14
		box(W - tw, 0, tw, 18)
		text(toast.text, W - tw + 7, 5)
	if wipe > 0.0:
		var bh := int(ceil(H / 2.0 * wipe))
		draw_rect(Rect2(0, 0, W, bh), INK)
		draw_rect(Rect2(0, H - bh, W, bh), INK)
	if flash > 0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, 0.85 * clampf(flash / 4.0, 0.0, 1.0)))
	if fade > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(INK, clampf(fade, 0.0, 1.0)))


func player_frame() -> Dictionary:
	var off: int = abs(player.ox + player.oy)
	var step: bool = player.moving and off >= 4 and off <= 12
	match player.facing:
		"down":
			return {"f": "down1" if step else "down0", "flip": step and player.parity}
		"up":
			return {"f": "up1" if step else "up0", "flip": step and player.parity}
		"left":
			return {"f": "left1" if step else "left0", "flip": false}
	return {"f": "left1" if step else "left0", "flip": true}


func npc_frame(n: Dictionary) -> Dictionary:
	var off: int = abs(n.ox + n.oy)
	var step: bool = off >= 4 and off <= 12
	match n.facing:
		"up":
			return {"f": "up1" if step else "up0", "flip": false}
		"left":
			return {"f": "left1" if step else "left0", "flip": false}
		"right":
			return {"f": "left1" if step else "left0", "flip": true}
	return {"f": "down1" if step else "down0", "flip": false}


func draw_night() -> void:
	if not night:
		return
	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.03, 0.2, 0.7))
	if not use_3d():
		return
	# the village shrine on fire
	var c: Vector2 = w3d.cell_screen(11, 53, w3d_scale)
	draw_circle(c + Vector2(0, -4), 26.0 + sin(frame * 0.2) * 2.0, Color(1.0, 0.5, 0.2, 0.18))
	draw_circle(c + Vector2(0, -4), 14.0 + sin(frame * 0.33) * 1.5, Color(1.0, 0.6, 0.25, 0.28))
	for k in 9:
		var t := fmod(frame * 0.7 + k * 17.0, 40.0)
		var fx := c.x + sin(k * 2.1 + frame * 0.05) * 7.0
		var fy := c.y - t
		var col := Color(1.0, 0.85, 0.35) if k % 3 == 0 else Color(1.0, 0.45, 0.15)
		col.a = 1.0 - t / 40.0
		draw_rect(Rect2(int(fx), int(fy), 2, 2), col)


func use_3d() -> bool:
	return w3d != null and not world.is_empty() and not world.indoor


# Where a map cell shows on screen (its top-left corner).
func cell_pos(x: int, y: int) -> Vector2i:
	if use_3d():
		var sp: Vector2 = w3d.cell_screen(x, y, w3d_scale)
		return Vector2i(int(sp.x) - 8, int(sp.y) - 8)
	return Vector2i(64 + (x - player.x) * 16, 60 + (y - player.y) * 16)


func draw_world() -> void:
	if use_3d():
		draw_night()
		draw_popup()
		return
	var px: int = player.x * T + player.ox
	var py: int = player.y * T + player.oy
	var cx := px - 64
	var cy := py - 64
	var tx0 := int(floor(cx / float(T)))
	var ty0 := int(floor(cy / float(T)))
	for ty in range(ty0, ty0 + 10):
		for tx in range(tx0, tx0 + 11):
			var sx := tx * T - cx
			var sy := ty * T - cy
			if ty < 0 or ty >= world.h or tx < 0 or tx >= world.w:
				if world.indoor:
					draw_rect(Rect2(sx, sy, T, T), INK)
				else:
					tile_draw(GFX.tree, sx, sy)
				continue
			var g: int = cell_gfx[ty][tx]
			if g < 0:
				var t: int = world.map[ty][tx]
				if t == TID.water or t == TID.deepwater or t == TID.stones:
					g = _water_gfx(tx, ty)
				elif t == TID.chest:
					g = GFX.chest
				else:
					g = GFX.chest_open
			tile_draw(g, sx, sy)
	# people, back to front
	var actors := []
	for n in world.npcs:
		if not n.hidden:
			actors.append({"y": n.y * T + n.oy, "n": n})
	actors.append({"y": py, "n": null})
	actors.sort_custom(func(a, b): return a.y < b.y)
	var tall_src := Rect2(GFX.tallgrass * 16, 8, 16, 8)
	for a in actors:
		if a.n == null:
			var f := player_frame()
			draw_rect(Rect2(66, 74, 12, 2), Color(0, 0, 0, 0.18))
			sprite_draw(sprite_index("player", f.f), 64, 60, f.flip)
			if not player.moving and tile_at(player.x, player.y) == TID.tallgrass:
				draw_texture_rect_region(TEX_TILES, Rect2(64, 72, 16, 8), tall_src)
		else:
			var n: Dictionary = a.n
			var sx: int = n.x * T + n.ox - cx
			var sy: int = n.y * T + n.oy - cy - 4
			if sx < -16 or sy < -20 or sx > W or sy > H:
				continue
			draw_rect(Rect2(sx + 2, sy + 14, 12, 2), Color(0, 0, 0, 0.18))
			if n.has("spirit"):
				var si: int = D.spirit_order.find(n.spirit)
				draw_texture_rect_region(TEX_SPIRITS, Rect2(sx - 2, sy - 4, 20, 20), Rect2(si * 40, 0, 40, 40), BLIGHT_TINT if n.get("blighted", false) else Color.WHITE)
			else:
				var nf := npc_frame(n)
				sprite_draw(sprite_index(n.sprite, nf.f), sx, sy, nf.flip)
			if n.bubble:
				box(sx + 1, sy - 15, 14, 14)
				text("!", sx + 5, sy - 11, RED)
	draw_night()
	draw_popup()


func draw_popup() -> void:
	if popup != null and frame < popup.until:
		var k: int = min(frame - popup.start, popup.until - frame)
		var slide: int = min(0, -20 + k * 2)
		var tw: int = popup.text.length() * 6 + 16
		box(2, 2 + slide, tw, 18)
		text(popup.text, 10, 7 + slide)


func bar(x: int, y: int, frac: float, bw: int, col: Color, hi: Color) -> void:
	draw_rect(Rect2(x - 1, y - 1, bw + 2, 5), INK)
	draw_rect(Rect2(x, y, bw, 3), SLATE)
	var w := int(round(bw * clampf(frac, 0.0, 1.0)))
	if w > 0:
		draw_rect(Rect2(x, y, w, 3), col)
		draw_rect(Rect2(x, y, w, 1), hi)


func life_bar(x: int, y: int, hp: float, mx: int, bw: int) -> void:
	var frac := clampf(hp / float(max(1, mx)), 0.0, 1.0)
	if frac < 0.2:
		bar(x, y, frac, bw, RED, Color8(250, 146, 112))
	elif frac < 0.5:
		bar(x, y, frac, bw, GOLD, GOLD_LIGHT)
	else:
		bar(x, y, frac, bw, GREEN, GREEN_LIGHT)


func draw_battle() -> void:
	draw_texture(TEX_BATTLE, Vector2.ZERO)
	draw_rect(Rect2(0, 96, W, 48), PAPER)
	if B == null:
		return
	var shake := 0
	if B.shake > 0:
		shake = (B.shake % 4) - 2
	var e: Dictionary = B.enemy
	var me = null
	if B.me >= 0:
		me = B.party[B.me]
	if B.show_foe and not (B.foe_blink and (frame / 4) % 2 == 1):
		var tint: Color = BLIGHT_TINT if (B.blighted and not B.calm) else Color.WHITE
		spirit_draw(e.id, int(B.foe_x) + shake + B.foe_lunge, 16, false, B.foe_sink, tint)
		if B.blighted and not B.calm and B.foe_sink == 0:
			for k in 4:
				var t := fmod(frame * 0.6 + k * 11.0, 30.0)
				var c := PURPLE
				c.a = 1.0 - t / 30.0
				draw_rect(Rect2(int(B.foe_x) + 8 + k * 7, 46 - int(t), 2, 2), c)
	if B.show_sam and not (B.sam_blink and (frame / 4) % 2 == 1):
		draw_texture(TEX_SAMURAI, Vector2(int(B.sam_x) + B.sam_lunge + shake, 56))
	if B.show_me and me != null and not (B.me_blink and (frame / 4) % 2 == 1):
		spirit_draw(me.id, int(B.me_x) + shake + B.me_lunge, 54, true, B.me_sink)
	if B.show_aim and (frame / 10) % 3 != 2:
		var ax: int = int(B.sam_x) + 12 if B.aim == "you" else int(B.me_x) + 16
		box(ax - 2, 38, 13, 14)
		text("!", ax + 2, 41, RED)
	if B.hud_foe:
		box(2, 2, 84, 30)
		text(name_of(e), 8, 7, PURPLE if (B.blighted and not B.calm) else INK)
		text("L" + str(e.lv), 8, 18, SLATE)
		ring_dot(e, 26, 19)
		text_shadow("HP", 34, 18, GOLD, INK)
		life_bar(48, 20, B.foe_hp, max_hp(e), 32)
	if B.hud_me and me != null:
		box(76, 52, 84, 44)
		text(name_of(me), 81, 57)
		ring_dot(me, 148, 58)
		text("L" + str(me.lv), 81, 67, SLATE)
		life_bar(104, 69, B.me_hp, max_hp(me), 50)
		text("YOU", 81, 76, SLATE)
		life_bar(104, 78, B.sam_hp, sam_max(), 50)
		var full: bool = B.bond >= 100
		text("BOND", 81, 85, RED if full and (frame / 8) % 2 == 0 else SLATE)
		bar(108, 87, B.bond_show / 100.0, 46, GOLD if not full else RED, GOLD_LIGHT)


func ring_dot(s: Dictionary, x: int, y: int) -> void:
	var ring: String = SP(s.id).ring
	draw_rect(Rect2(x, y, 5, 5), INK)
	draw_rect(Rect2(x + 1, y + 1, 3, 3), RING_COLORS.get(ring, SLATE))


func draw_title() -> void:
	draw_texture(TEX_TITLE, Vector2.ZERO)
	text_shadow("SPIRIT SAMURAI", 38, 44, PAPER, INK)
	if TITLE.items.size() > 0:
		for i in TITLE.items.size():
			var y: int = 132 - TITLE.items.size() * 11 + i * 11
			var sel: bool = i == TITLE.cur
			text_shadow(TITLE.items[i], 60, y, GOLD_LIGHT if sel else PAPER, INK)
			if sel and (frame / 16) % 2 == 0:
				text(">", 51, y, GOLD_LIGHT)
	elif (frame / 30) % 2 == 0:
		text_shadow("PRESS START", 47, 112, GOLD_LIGHT, INK)
	if TITLE.items.size() == 0:
		text("(C) 2026 PRISINISIM", 23, 134, SLATE_LIGHT)


func draw_ending() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(INK, 0.92))
	if ending == "credits":
		text_shadow("THE END", 59, 14, GOLD_LIGHT, INK)
		var i := 0
		for r in D.rings:
			var c: Color = RING_COLORS.get(r, SLATE)
			var x := 42 + i * 16
			draw_arc(Vector2(x + 4, 38), 5.0, 0, TAU, 16, c, 2.0)
			i += 1
		text("THE FIVE RINGS SHINE AGAIN", 2, 52, PAPER)
		text("KIZUNA - SPIRIT SAMURAI", 11, 74, GOLD_LIGHT)
		text("A GAME BY PRISINISIM", 20, 86, PAPER)
		text("STORY, ART, MUSIC, CODE", 11, 98, SLATE_LIGHT)
		text("PRISINISIM", 50, 108, SLATE_LIGHT)
		text("THANK YOU FOR PLAYING", 17, 128, GOLD_LIGHT)
		return
	text_shadow("WATER RING SHARD", 32, 26, Color8(184, 232, 248), INK)
	draw_rect(Rect2(74, 42, 12, 12), Color8(60, 120, 192))
	draw_rect(Rect2(76, 44, 8, 8), Color8(184, 232, 248))
	text("1 OF 5 FOUND", 44, 62, PAPER)
	text_shadow("CHAPTER 1 COMPLETE", 26, 88, GOLD_LIGHT, INK)
	text("THE EAST ROAD IS OPEN", 17, 108, SLATE_LIGHT)


func draw_summary() -> void:
	var s: Dictionary = summary
	box(0, 0, W, H)
	draw_rect(Rect2(6, 6, 48, 48), CREAM)
	spirit_draw(s.id, 10, 10)
	text(name_of(s), 60, 8)
	text("L" + str(s.lv), 60, 18, SLATE)
	ring_tag(SP(s.id).ring, 84, 17)
	text("HP  " + str(s.hp) + "/" + str(max_hp(s)), 60, 30)
	text("ATK " + str(stat_of(s, "atk")) + "  DEF " + str(stat_of(s, "def")), 60, 40)
	text("SPD " + str(stat_of(s, "spd")), 60, 50)
	var bl := bond_level(s)
	text("BOND " + str(bl), 112, 50)
	text("NEXT LEVEL: " + str(max(0, exp_for(s.lv + 1) - s.exp)) + " EXP", 8, 62)
	for i in s.moves.size():
		var mv: Dictionary = D.moves[s.moves[i]]
		text("- " + mv.name, 8, 74 + i * 10)
		draw_rect(Rect2(140, 75 + i * 10, 6, 6), RING_COLORS.get(mv.ring, SLATE))
	text("FIELD: " + D.field[SP(s.id).ring].about, 8, 116)
	text("LIKES: " + D.items[SP(s.id).likes].name, 8, 126, SLATE)
	text("B: BACK", 116, 134, SLATE)


func draw_glow() -> void:
	if glow == null:
		return
	var t: int = frame - glow.start
	var c := Vector2(glow.x + 8, glow.y + 8)
	var base: Color = glow.get("col", GOLD_LIGHT)
	for r in 6:
		var size: float = fmod(t * 2.5 + r * 12.0, 72.0)
		var col := base if r % 2 == 0 else Color8(255, 248, 230)
		col.a = 1.0 - size / 72.0
		draw_arc(c, size, 0, TAU, 32, col, 2.0)
	for k in 8:
		var a := k * TAU / 8 + t * 0.03
		var ln := 10.0 + 6 * sin(t * 0.2 + k)
		draw_line(c + Vector2(cos(a), sin(a)) * 6, c + Vector2(cos(a), sin(a)) * (6 + ln), base, 1.0)


func draw_menus() -> void:
	for m in menus:
		box(m.x, m.y, m.w, m.h)
		for i in m.items.size():
			var c: int = i % m.cols
			var r: int = i / m.cols
			var ix: int = m.x + 13 + c * m.col_w
			var iy: int = m.y + 7 + r * m.row_h
			text(m.items[i], ix, iy)
			if i == m.cur:
				text(">", ix - 7, iy, RED)
		if m.footer != null:
			text(m.footer.call(m.cur), m.x + 13, m.y + m.h - 14, SLATE)


func draw_text_box() -> void:
	if tb == null:
		return
	box(0, 96, W, 48)
	var left: int = tb.chars
	for i in tb.lines.size():
		var l: String = tb.lines[i]
		var part := l.substr(0, max(0, left))
		left -= l.length()
		text(part, 9, 107 + i * 15)
	if tb.arrow and (frame / 16) % 2 == 0:
		text("^", 145, 131, RED)


# ------------------------------------------------------------------ world logic
func walk(dx: int, dy: int, speed: int) -> void:
	player.moving = true
	player.parity = not player.parity
	var steps := 16 / speed
	for i in steps:
		player.ox += dx * speed
		player.oy += dy * speed
		await tick
	player.x += dx
	player.y += dy
	player.ox = 0
	player.oy = 0
	player.moving = false
	player.last_move = frame


func npc_walk(n: Dictionary, dir: String, steps: int, speed := 1) -> void:
	var d: Vector2i = DIRS[dir]
	n.facing = dir
	for s in steps:
		for i in 16 / speed:
			n.ox += d.x * speed
			n.oy += d.y * speed
			await tick
		n.x += d.x
		n.y += d.y
		n.ox = 0
		n.oy = 0


func world_loop() -> void:
	mode = "world"
	while true:
		await tick
		if G.get("return_to_title", false):
			G.erase("return_to_title")
			return
		if roam_hit != null:
			var rn: Dictionary = roam_hit
			roam_hit = null
			if not rn.hidden:
				await roam_battle(rn)
			continue
		if is_pressed("start"):
			await pause_menu()
			continue
		if is_pressed("a"):
			await interact()
			continue
		var dir := ""
		for d in ["up", "down", "left", "right"]:
			if held.get(d, false):
				dir = d
				break
		if dir == "":
			player.turn_wait = 0
			continue
		if player.facing != dir:
			player.facing = dir
			player.turn_wait = 0 if frame - player.last_move <= 2 else 6
			if player.turn_wait > 0:
				continue
		if player.turn_wait > 0:
			player.turn_wait -= 1
			continue
		var dv: Vector2i = DIRS[dir]
		var tx: int = player.x + dv.x
		var ty: int = player.y + dv.y
		if not walkable(tx, ty):
			var door = door_at(tx, ty)
			if door != null:
				sfx("select")
				await change_area(door.to, int(door.x), int(door.y), door.facing)
				continue
			var bn = npc_at(tx, ty)
			if bn != null and bn.get("roam", false):
				await roam_battle(bn)
				continue
			if frame - int(player.get("bumped", -99)) > 20:
				player.bumped = frame
				sfx("bump")
			continue
		await walk(dv.x, dv.y, 2 if held.get("b", false) else 1)
		await after_step()


# ------------------------------------------------------------------ places and flags
func flag_on(f: String) -> bool:
	if f.begins_with("crest_"):
		return G.flags.crests.has(f.trim_prefix("crest_"))
	return bool(G.flags.get(f, false))


# An NPC's words can change with the story: "texts" holds [flag, lines] pairs, first match wins.
func npc_lines(n: Dictionary) -> Array:
	for pair in n.get("texts", []):
		var f: String = pair[0]
		var neg := f.begins_with("!")
		if flag_on(f.trim_prefix("!")) != neg:
			return pair[1]
	return n.text


func door_at(x: int, y: int):
	var d = world.def.get("doors", {}).get("%d,%d" % [x, y])
	if d is Dictionary:
		return d
	return null


func region_music() -> String:
	return region_info(player.y).get("music", "village")


func shards_count() -> int:
	var c := 0
	for r in D.rings:
		if G.flags.shards.has(r):
			c += 1
	return c


func change_area(to: String, x: int, y: int, facing: String) -> void:
	busy = true
	for i in 12:
		fade = (i + 1) / 12.0
		await tick
	G.area = to
	G.player = {"x": x, "y": y, "facing": facing}
	setup_world()
	var town: String = world.def.get("town", "")
	if town != "" and not world.indoor and not (town in G.flags.visited):
		G.flags.visited.append(town)
	bgm(region_music())
	await tick
	await tick
	for i in 12:
		fade = 1.0 - (i + 1) / 12.0
		await tick
	fade = 0.0
	popup = {"text": region, "start": frame, "until": frame + 150}
	busy = false
	await trainer_check()


func after_step() -> void:
	var key := "%d,%d" % [player.x, player.y]
	var wp = world.def.get("warps", {}).get(key)
	if wp != null:
		if wp.has("need") and not flag_on(wp.need):
			busy = true
			await say(wp.block)
			var back: String = OPPOSITE[player.facing]
			player.facing = back
			await walk(DIRS[back].x, DIRS[back].y, 1)
			busy = false
			return
		await change_area(wp.to, int(wp.x), int(wp.y), wp.facing)
		return
	var r := region_at(player.y)
	if r != region:
		region = r
		popup = {"text": r, "start": frame, "until": frame + 150}
		bgm(region_music())
	var kaito := npc("rival")
	if world.area == D.start_area and not G.flags.kaito_beaten and not kaito.is_empty() and not kaito.hidden \
			and player.y == 5 and (player.x == 11 or player.x == 12):
		await kaito_event()
		return
	if await trainer_check():
		return
	var wild: String = region_info(player.y).wild
	if wild != "" and tile_at(player.x, player.y) == TID.tallgrass and randf() < float(D.encounter_chance):
		await wild_battle(wild)


func interact() -> void:
	var dv: Vector2i = DIRS[player.facing]
	var fx: int = player.x + dv.x
	var fy: int = player.y + dv.y
	var key := "%d,%d" % [fx, fy]
	var n = npc_at(fx, fy)
	if n != null:
		await talk(n)
		return
	var t := tile_at(fx, fy)
	var tname: String = D.tiles[t]
	if tname == "counter":
		var across = npc_at(fx + dv.x, fy + dv.y)
		if across != null:
			await talk(across)
			return
	var signs: Dictionary = world.def.get("signs", {})
	var doors: Dictionary = world.def.get("doors", {})
	if signs.has(key):
		await say(signs[key])
	elif doors.has(key):
		if doors[key] is Dictionary:
			await change_area(doors[key].to, int(doors[key].x), int(doors[key].y), doors[key].facing)
		else:
			await say(doors[key])
	elif t == TID.shrine:
		await shrine()
	elif t == TID.chest:
		await open_chest(fx, fy)
	elif t == TID.chest_open:
		await say("The chest is empty.")
	elif tname in ["bramble", "boulder", "mist", "deepwater"]:
		await field_use(fx, fy, tname)
	elif t == TID.water:
		await say("The water is calm and clear.")
	elif t == TID.lantern:
		await say("A stone lantern. A small flame flickers inside.")
	elif tname == "pool":
		await say("The hot spring steams gently. It smells of minerals.")
	elif tname == "shelf":
		await say("Shelves of jars, herbs and folded cloth.")
	elif tname == "scroll":
		await say("A hanging scroll. The brush strokes say: BOND.")


func talk(n: Dictionary) -> void:
	var before: String = n.facing
	if not n.has("spirit"):
		n.facing = OPPOSITE[player.facing]
	busy = true
	if n.id == "rival" and not G.flags.kaito_beaten:
		await kaito_event()
	elif n.get("roam", false):
		await roam_battle(n)
	elif n.id.begins_with("g_"):
		await guardian_event(n)
	elif n.has("trainer") and not G.flags.beaten.has(n.id):
		await trainer_battle(n)
	elif n.has("master"):
		await master_event(n)
	elif n.get("onsen", false):
		await onsen_menu(n)
	elif n.has("shop"):
		await shop_menu(n)
	else:
		await say(npc_lines(n))
	n.facing = before
	busy = false


# ------------------------------------------------------------------ people who want to duel
func trainer_check() -> bool:
	for n in world.npcs:
		if n.hidden or not n.has("trainer") or G.flags.beaten.has(n.id):
			continue
		var d: Vector2i = DIRS.get(n.facing, Vector2i(0, 1))
		var sight := int(n.trainer.get("sight", 3))
		for k in range(1, sight + 1):
			var cx: int = n.x + d.x * k
			var cy: int = n.y + d.y * k
			if cx == player.x and cy == player.y:
				busy = true
				n.bubble = true
				sfx("encounter")
				await wait(40)
				n.bubble = false
				if k > 1:
					await npc_walk(n, n.facing, k - 1, 2)
				player.facing = OPPOSITE[n.facing]
				await trainer_battle(n)
				busy = false
				return true
			if tile_at(cx, cy) in D.solid or npc_at(cx, cy) != null:
				break
	return false


func make_team(pairs: Array) -> Array:
	var team := []
	for pair in pairs:
		team.append(make_spirit(pair[0], int(pair[1])))
	return team


func win_mon(base: int) -> int:
	var m := int(round(base * gear_mul("mon")))
	G.mon += m
	return m


func trainer_battle(n: Dictionary) -> bool:
	await say(n.trainer.before)
	var res := await battle({"team": make_team(n.trainer.team), "kind": "duel", "name": n.name, "trainer": true})
	if res != "win":
		return false
	G.flags.beaten[n.id] = true
	var m := win_mon(int(n.trainer.mon))
	await say(n.trainer.after)
	sfx("chest")
	await say("You got " + str(m) + " MON for winning.")
	if n.id == "t5_kaito":
		await npc_walk(n, "up", 2, 2)
		n.hidden = true
	return true


func master_event(n: Dictionary) -> void:
	var M: Dictionary = n.master
	if G.flags.crests.has(M.town):
		await say(npc_lines(n))
		if shards_count() >= 5 and not G.flags.story_done:
			await say(n.name + ": Take the five shards to the RING SHRINE ISLE in KOMORI.")
		return
	await say([n.name + ": You walked in with your spirits at your side, not behind you. Good.",
		n.name + ": Show me what that bond is worth!"])
	var res := await battle({"team": make_team(M.team), "kind": "duel", "name": n.name, "trainer": true})
	if res != "win":
		return
	G.flags.crests[M.town] = true
	G.flags.beaten[n.id] = true
	await say(n.name + ": ...Well fought. Your bond is real.")
	sfx("catch")
	flash = 6
	await say("You earned the " + M.crest + "!")
	if M.shard != "":
		G.flags.shards[M.shard] = true
		sfx("chest")
		await say([n.name + ": Take this too. The Blight has been hunting it.",
			"You got the " + M.ring.to_upper() + " RING SHARD!", str(shards_count()) + " of the 5 rings are safe."])
	else:
		await say(n.name + ": KAITO stole our shard, but I hear you already won it back. Keep it close.")
	var g: Dictionary = D.gear[M.reward]
	if not (M.reward in G.gear):
		G.gear.append(M.reward)
	await say(["You got the " + g.name + "!", g.about])
	if await yes_no("Equip the " + g.name + " now?"):
		G.equip[g.slot] = M.reward
		await say("You equipped the " + g.name + ".")
	sfx("chest")
	await say("You got " + str(win_mon(int(M.mon))) + " MON.")
	if shards_count() >= 5:
		await say([n.name + ": That makes all five shards.",
			n.name + ": The Blight began on the RING SHRINE ISLE in KOMORI. End it there."])
	elif M.town != "tenku":
		await say(n.name + ": The guards will open the road north for you now.")


# ------------------------------------------------------------------ wild spirits you can see
func pick_wild(table: String) -> Dictionary:
	var list: Array = D.wild[table]
	var total := 0
	for w in list:
		total += int(w.weight)
	var roll := randf() * total
	var pick: Dictionary = list[0]
	for w in list:
		roll -= int(w.weight)
		if roll < 0:
			pick = w
			break
	return {"spirit": pick.spirit, "lv": randi_range(int(pick.min), int(pick.max))}


func spawn_roamers() -> void:
	var k := 0
	var px := int(G.player.x)
	var py := int(G.player.y)
	for r in world.def.get("roam", []):
		var cells := []
		for y in world.h:
			if region_info(y).wild != r.wild:
				continue
			for x in world.w:
				if world.map[y][x] == TID.tallgrass and absi(x - px) + absi(y - py) > 3 and npc_at(x, y) == null:
					cells.append(Vector2i(x, y))
		cells.shuffle()
		for i in min(int(r.n), cells.size()):
			var w := pick_wild(r.wild)
			world.npcs.append({"id": "roam%d" % k, "name": SP(w.spirit).name, "x": cells[i].x, "y": cells[i].y,
				"spirit": w.spirit, "lv": w.lv, "roam": true, "blighted": not G.flags.story_done,
				"facing": "down", "text": [], "hidden": false, "ox": 0, "oy": 0, "bubble": false})
			k += 1


# Wild spirits wander through the tall grass. Walk into one, or let it walk into you, to fight.
func roam_update() -> void:
	for n in world.npcs:
		if not n.get("roam", false) or n.hidden:
			continue
		if n.has("mv"):
			var d: Vector2i = DIRS[n.mv]
			n.ox += d.x
			n.oy += d.y
			if absi(n.ox) >= 16 or absi(n.oy) >= 16:
				n.x += d.x
				n.y += d.y
				n.ox = 0
				n.oy = 0
				n.erase("mv")
				n.erase("tx")
				n.erase("ty")
			continue
		if randi() % 90 != 0:
			continue
		var dir: String = ["up", "down", "left", "right"][randi() % 4]
		var dv: Vector2i = DIRS[dir]
		var tx: int = n.x + dv.x
		var ty: int = n.y + dv.y
		if tx == player.x and ty == player.y:
			if not player.moving and roam_hit == null:
				roam_hit = n
			continue
		var dest := Vector2i(player.x + signi(player.ox), player.y + signi(player.oy))
		if dest == Vector2i(tx, ty):
			continue
		if tile_at(tx, ty) != TID.tallgrass or npc_at(tx, ty) != null:
			continue
		n.mv = dir
		n.tx = tx
		n.ty = ty


func roam_battle(n: Dictionary) -> void:
	busy = true
	n.bubble = true
	await wait(24)
	n.bubble = false
	await battle({"enemy": make_spirit(n.spirit, int(n.lv)), "kind": "wild"})
	n.hidden = true
	busy = false


# Spirits help on the road: each ring clears one kind of obstacle.
func field_ring(tname: String) -> String:
	for r in D.field:
		if D.field[r].tile == tname:
			return r
	return ""


func field_use(fx: int, fy: int, tname: String) -> void:
	var ring := field_ring(tname)
	var f: Dictionary = D.field[ring]
	var helper = null
	for s in G.party:
		if SP(s.id).ring == ring and s.hp > 0:
			helper = s
			break
	if helper == null:
		await say(f.hint)
		return
	var cells := []
	var seen := {Vector2i(fx, fy): true}
	var todo := [Vector2i(fx, fy)]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		cells.append(c)
		for d in DIRS.values():
			var nb: Vector2i = c + d
			if not seen.has(nb) and nb.x >= 0 and nb.y >= 0 and nb.x < world.w and nb.y < world.h and world.map[nb.y][nb.x] == TID[tname]:
				seen[nb] = true
				todo.append(nb)
	var gp := cell_pos(fx, fy)
	glow = {"x": gp.x, "y": gp.y, "start": frame, "col": RING_COLORS[ring]}
	sfx("heal")
	await wait(40)
	for c in cells:
		world.map[c.y][c.x] = TID.stones if tname == "deepwater" else TID.grass
		G.flags.cleared["%s:%d,%d" % [world.area, c.x, c.y]] = true
	_build_cell_gfx()
	flash = 4
	await wait(30)
	glow = null
	await say(name_of(helper) + " " + f.use)


func heal_all() -> void:
	for s in G.party:
		s.hp = max_hp(s)
	G.sam.hp = sam_max()


func shrine() -> void:
	if world.area == D.start_area and player.y <= 4 and shards_count() >= 5 and not G.flags.story_done:
		await finale()
		return
	await say("You bow at the shrine and ring the small bell.")
	heal_all()
	sfx("heal")
	flash = 8
	await wait(8)
	G.flags.respawn = [world.area, player.x, player.y]
	await say("You and your spirits feel rested.")
	if world.area == D.start_area and player.y <= 4 and G.flags.kaito_beaten and not G.flags.story_done:
		await say("The shrine hums softly. " + str(shards_count()) + " of the 5 ring shards are with you.")
	if save_game():
		await say("The shrine recorded your journey.")


func open_chest(x: int, y: int) -> void:
	var key := "%d,%d" % [x, y]
	var chests: Dictionary = world.def.get("chests", {})
	if not chests.has(key):
		return
	var c: Dictionary = chests[key]
	world.map[y][x] = TID.chest_open
	var gp := cell_pos(x, y)
	glow = {"x": gp.x, "y": gp.y, "start": frame}
	sfx("chest")
	await wait(80)
	glow = null
	G.flags.chests[world.area + ":" + key] = true
	if c.has("gear"):
		var g: Dictionary = D.gear[c.gear]
		if not (c.gear in G.gear):
			G.gear.append(c.gear)
		await say([g.rarity + "! You found a " + g.name + "!", g.about])
		if not G.equip.has(g.slot):
			G.equip[g.slot] = c.gear
			await say("You equipped it. Change gear any time from the menu.")
	elif c.has("mon"):
		G.mon += int(c.mon)
		await say("You found " + str(c.mon) + " MON!")
	else:
		var n := int(c.get("n", 1))
		G.bag[c.item] = int(G.bag.get(c.item, 0)) + n
		await say("You found " + str(n) + " " + D.items[c.item].name + "!")


func add_spirit(s: Dictionary) -> void:
	s.hp = max_hp(s)
	if G.party.size() < 6:
		G.party.append(s)
	else:
		G.storage.append(s)


func guardian_event(n: Dictionary) -> void:
	await say(n.text)
	var foe := make_spirit(n.spirit, int(n.lv))
	var res := await battle({"enemy": foe, "kind": "guardian"})
	if res != "win":
		return
	n.hidden = true
	G.flags.guardians[n.id] = true
	add_spirit(foe)
	sfx("catch")
	var f: Dictionary = D.field[SP(foe.id).ring]
	if f.use != "":
		await say([name_of(foe) + " joined you!", "It can help on the road: it " + f.use.trim_suffix("!") + "."])
	else:
		await say([name_of(foe) + " joined you!", "It stays close, watching the sky."])
	if not (foe in G.party):
		await say(name_of(foe) + " went to the SPIRIT BOX. Visit any SPIRIT ONSEN to swap.")


func kaito_event() -> void:
	busy = true
	var k := npc("rival")
	k.facing = "down"
	k.bubble = true
	await wait(40)
	k.bubble = false
	await say(["KAITO: You followed me all the way here?",
		"KAITO: The Blight showed me real power. I'm keeping this ring.",
		"KAITO: Go home, or my serpent will send you there."])
	var t: Dictionary = D.kaito_team[0]
	var res := await battle({"enemy": make_spirit(t.spirit, int(t.lv)), "kind": "duel", "name": "KAITO"})
	if res != "win":
		busy = false
		return
	G.flags.kaito_beaten = true
	G.flags.shard = true
	G.flags.shards["water"] = true
	await say(["KAITO: How... I had the Blight on my side.",
		"KAITO: Keep your shard. There are four more rings out there, and I'll get them first!"])
	await npc_walk(k, "up", 1)
	k.hidden = true
	sfx("chest")
	await say(["You got the WATER RING SHARD!", "One of the five rings is safe again."])
	ending = "chapter1"
	await wait(30)
	await wait_press(["a", "b", "start"])
	ending = null
	await say(["The guard on the east road out of KOMORI will let you through now.",
		"Five towns lie east, each with a dojo. Pray at a shrine to rest."])
	busy = false


# The last scene: five shards, one last duel, and the heart of the Blight.
func finale() -> void:
	busy = true
	await say(["You set the five ring shards before the shrine.", "They begin to glow..."])
	sfx("heal")
	flash = 10
	await wait(40)
	if not G.flags.get("kaito_final", false):
		var k := npc("rival")
		k.hidden = false
		k.x = player.x
		k.y = player.y + 3
		k.facing = "up"
		await npc_walk(k, "up", 1)
		player.facing = "down"
		await say(["KAITO: Wait! You found all five?",
			"KAITO: The Blight told me whoever holds every ring holds every spirit.",
			"KAITO: Hand them over!"])
		var res := await battle({"team": make_team(D.kaito_final), "kind": "duel", "name": "KAITO", "trainer": true})
		if res != "win":
			busy = false
			return
		G.flags.kaito_final = true
		await say(["KAITO: I... lost again.", "KAITO: Why does the Blight feel so cold now? Something's pulling at me!"])
		sfx("encounter")
		flash = 10
		await wait(20)
		await say("Purple fire pours out of KAITO and gathers above the shrine!")
		k.hidden = true
	bgm("boss")
	await say(["MAGATSU, the heart of the Blight, takes shape!", "MAGATSU: THE RINGS... ARE... MINE..."])
	var boss := make_spirit(D.boss.spirit, int(D.boss.lv))
	var res2 := await battle({"enemy": boss, "kind": "boss", "name": "MAGATSU"})
	if res2 != "win":
		busy = false
		return
	sfx("catch")
	flash = 10
	await wait(30)
	await say(["The five shards rise and join into five shining rings.", "The Blight burns away like mist in the sun."])
	var k2 := npc("rival")
	k2.hidden = false
	k2.x = player.x
	k2.y = player.y + 2
	k2.facing = "up"
	player.facing = "down"
	await say(["KAITO: ...I'm sorry. I wanted to be as strong as you.",
		"KAITO: I'm going to make it right. Every spirit I hurt, I'll help.",
		"KAITO: And next time we duel, it'll be fair. Count on it!"])
	await npc_walk(k2, "down", 3, 2)
	k2.hidden = true
	G.flags.story_done = true
	G.flags.respawn = [world.area, player.x, player.y]
	bgm("village")
	ending = "credits"
	await wait(60)
	await wait_press(["a", "b", "start"])
	ending = null
	await say(["Wild spirits all over the land trust people again.",
		"Calm a wild spirit in battle, then offer it food it likes, and it may join you!"])
	setup_world()
	save_game()
	busy = false


func wild_battle(table: String) -> void:
	var w := pick_wild(table)
	await battle({"enemy": make_spirit(w.spirit, int(w.lv)), "kind": "wild"})


func white_out() -> void:
	await say(["You can't fight any more...", "You stumble back to where you last rested."])
	heal_all()
	for i in 20:
		fade = i / 20.0
		await tick
	var rs: Array = G.flags.respawn
	G.area = str(rs[0])
	G.player = {"x": int(rs[1]), "y": int(rs[2]), "facing": "down"}
	setup_world()
	mode = "world"
	bgm(region_music())
	for i in 20:
		fade = 1.0 - i / 20.0
		await tick
	fade = 0.0
	save_game()


# ------------------------------------------------------------------ menus
func team_line(s: Dictionary) -> String:
	return pad(name_of(s), 10) + " L" + pad(s.lv, 2) + pad_l(s.hp, 3) + "/" + pad_l(max_hp(s), 3)


func pause_menu() -> void:
	var cur := 0
	show_mon = true
	while true:
		var c := await choose(["TEAM", "BAG", "GEAR", "SAVE", "OPTIONS", "EXIT"], {"x": 94, "y": 20, "w": 66, "start": cur})
		if c < 0 or c == 5:
			break
		cur = c
		show_mon = false
		if c == 0:
			await team_view()
		elif c == 1:
			await bag_view(false)
		elif c == 2:
			await gear_view()
		elif c == 3:
			if save_game():
				await say("Your journey was recorded.")
			else:
				await say("Saving is not available here.")
		elif c == 4:
			await options_menu()
		show_mon = true
	show_mon = false


func team_view() -> void:
	while true:
		var lines := [pad("YOU", 10) + " L" + pad(sam_lv(), 2) + pad_l(G.sam.hp, 3) + "/" + pad_l(sam_max(), 3)]
		for s in G.party:
			lines.append(team_line(s))
		var c := await choose(lines, {"x": 0, "y": 0, "w": W})
		if c < 0:
			return
		if c == 0:
			await say(["That's you. You fight beside your spirits.", "Your level matches your strongest spirit.",
				"CRESTS: " + str(G.flags.crests.size()) + " of 5.  RING SHARDS: " + str(shards_count()) + " of 5."])
			continue
		summary = G.party[c - 1]
		await wait_press(["a", "b"])
		summary = null


func bag_items(in_battle: bool) -> Array:
	var list := []
	for k in D.items:
		if int(G.bag.get(k, 0)) > 0:
			if in_battle and D.items[k].get("offer", false):
				continue
			list.append({"kind": "item", "id": k, "label": pad(D.items[k].name, 11) + " x" + str(G.bag[k])})
	return list


func bag_view(in_battle: bool) -> String:
	var cur := 0
	while true:
		var list := bag_items(in_battle)
		if list.is_empty():
			await say("There's nothing in your bag you can use now." if in_battle else "Your bag is empty.")
			return ""
		var labels := []
		for l in list:
			labels.append(l.label)
		var c := await choose(labels, {"x": 34, "y": 0, "w": 126, "start": min(cur, list.size() - 1)})
		if c < 0:
			return ""
		cur = c
		var id: String = list[c].id
		if in_battle:
			return id
		var it: Dictionary = D.items[id]
		if it.has("heal") or it.get("revive", false):
			await use_item(id, false)
		elif it.get("offer", false):
			await share_food(id)
		else:
			await say(it.about)
	return ""


# Sharing food outside battle grows a spirit's bond. Food it likes counts double.
func share_food(id: String) -> void:
	var it: Dictionary = D.items[id]
	var labels := []
	for s in G.party:
		labels.append(pad(name_of(s), 10) + " BOND " + str(bond_level(s)))
	set_text(["Share the " + it.name + " with?"])
	var c := await choose(labels, {"x": 34, "y": 0, "w": 126})
	set_text(null)
	if c < 0:
		return
	var s: Dictionary = G.party[c]
	G.bag[id] -= 1
	if int(G.bag[id]) <= 0:
		G.bag.erase(id)
	var loves: bool = SP(s.id).likes == id
	sfx("chest")
	if loves:
		await say(name_of(s) + " gobbles the " + it.name + " happily!")
	else:
		await say(name_of(s) + " eats the " + it.name + ".")
	var before := int(s.get("bp", 0))
	await bond_gain(s, 6 if loves else 3)
	if bond_level(s) < BOND_STEPS.size() and bond_level({"bp": before, "id": s.id}) == bond_level(s):
		await say("You feel a little closer.")


# Herbs, salves and bells work in the field and in battle.
func use_item(id: String, in_battle: bool) -> bool:
	var it: Dictionary = D.items[id]
	var targets := []
	var labels := []
	if it.get("revive", false):
		for s in G.party:
			if s.hp <= 0:
				targets.append(s)
				labels.append(team_line(s))
		if targets.is_empty():
			await say("None of your spirits needs waking.")
			return false
	elif in_battle:
		targets = [B.party[B.me], "you"]
		labels = [name_of(B.party[B.me]), "YOU"]
	else:
		for s in G.party:
			if s.hp > 0:
				targets.append(s)
				labels.append(team_line(s))
		targets.append("you")
		labels.append(pad("YOU", 10) + "   " + pad_l(G.sam.hp, 3) + "/" + pad_l(sam_max(), 3))
	var c := await choose(labels, {"x": 0 if not in_battle else 70, "y": 0 if not in_battle else 50, "w": W if not in_battle else 90})
	if c < 0:
		return false
	var t = targets[c]
	if it.get("revive", false):
		t.hp = max(1, max_hp(t) / 2)
		G.bag[id] -= 1
		sfx("heal")
		await say(name_of(t) + " woke up!")
		return true
	if t is String:
		if G.sam.hp >= sam_max():
			await say("You're already in top shape.")
			return false
		G.sam.hp = min(sam_max(), G.sam.hp + int(it.heal))
		G.bag[id] -= 1
		sfx("heal")
		await say("You used a " + it.name + " on yourself.")
		if in_battle:
			await animate_hp("sam")
		return true
	if t.hp >= max_hp(t):
		await say(name_of(t) + " is already healthy.")
		return false
	t.hp = min(max_hp(t), t.hp + int(it.heal))
	G.bag[id] -= 1
	sfx("heal")
	await say("You used a " + it.name + " on " + name_of(t) + ".")
	if in_battle:
		await animate_hp("me")
	return true


func gear_view() -> void:
	var cur := 0
	while true:
		var lines := []
		for slot in D.slots:
			lines.append(pad(slot.to_upper(), 6) + " " + (D.gear[G.equip[slot]].name if G.equip.has(slot) else "-"))
		var c := await choose(lines, {"x": 0, "y": 0, "w": W, "start": cur})
		if c < 0:
			return
		cur = c
		var slot: String = D.slots[c]
		var ids := []
		var labels := []
		for g in G.gear:
			if D.gear[g].slot == slot and not (g in ids):
				ids.append(g)
				labels.append(D.gear[g].name + (" (ON)" if G.equip.get(slot, "") == g else ""))
		if ids.is_empty():
			await say("You have no " + slot.to_upper() + " gear yet. Town shops sell some.")
			continue
		labels.append("TAKE OFF")
		var g := await choose(labels, {"x": 10, "y": 20, "w": 150})
		if g < 0:
			continue
		if g == ids.size():
			G.equip.erase(slot)
			await say("You took off your " + slot.to_upper() + " gear.")
		else:
			G.equip[slot] = ids[g]
			await say(["You equipped the " + D.gear[ids[g]].name + ".", D.gear[ids[g]].about])


func options_menu() -> void:
	var m := {"items": [], "cols": 1, "row_h": 14, "cur": 0, "footer": func(_i): return "LEFT/RIGHT: CHANGE",
		"col_w": 0, "x": 0, "y": 0, "w": W, "h": 12 + 4 * 14 + 14}
	menus.append(m)
	while true:
		m.items = ["MUSIC   - " + pad_l(music_level, 2) + " +", "SOUND   - " + pad_l(sound_level, 2) + " +",
			"TEXT    " + ("FAST" if fast_text else "NORMAL"), "DONE"]
		await tick
		var before: int = m.cur
		if is_pressed("up") and m.cur > 0:
			m.cur -= 1
		if is_pressed("down") and m.cur < 3:
			m.cur += 1
		if m.cur != before:
			sfx("blip")
		var step := 0
		if is_pressed("left"):
			step = -1
		elif is_pressed("right") or (is_pressed("a") and m.cur < 3):
			step = 1
		if step != 0:
			if m.cur == 0:
				music_level = clampi(music_level + step, 0, 10) if not is_pressed("a") else (music_level + 1) % 11
			elif m.cur == 1:
				sound_level = clampi(sound_level + step, 0, 10) if not is_pressed("a") else (sound_level + 1) % 11
			elif m.cur == 2:
				fast_text = not fast_text
			snd.set_levels(music_level, sound_level)
			sfx("blip")
			_save_settings()
		if is_pressed("b") or (is_pressed("a") and m.cur == 3):
			sfx("select")
			break
	menus.erase(m)


# ------------------------------------------------------------------ the spirit onsen
func onsen_menu(n: Dictionary) -> void:
	await say(n.name + ": Welcome to the SPIRIT ONSEN! Fallen spirits recover in our hot springs.")
	var cur := 0
	while true:
		set_text(["How can I help you?"])
		var c := await choose(["REST", "SPIRIT BOX", "TRAVEL", "LEAVE"], {"x": 76, "y": 30, "w": 84, "start": cur})
		set_text(null)
		if c < 0 or c == 3:
			break
		cur = c
		if c == 0:
			await say("Your spirits soak in the warm water...")
			for i in 16:
				fade = (i + 1) / 16.0
				await tick
			heal_all()
			sfx("heal")
			await wait(30)
			for i in 16:
				fade = 1.0 - (i + 1) / 16.0
				await tick
			fade = 0.0
			G.flags.respawn = [world.area, player.x, player.y]
			save_game()
			await say(["Your spirits are full of energy again!", "Your journey was recorded."])
		elif c == 1:
			await box_menu()
		elif c == 2:
			if await travel_menu():
				return
	await say(n.name + ": Come back any time!")


func pick_spirit(list: Array, title: String) -> int:
	var page := 0
	while true:
		var lines := []
		var start := page * 5
		for i in range(start, min(start + 5, list.size())):
			lines.append(team_line(list[i]))
		var more := list.size() > 5
		if more:
			lines.append("MORE...")
		set_text([title])
		var c := await choose(lines, {"x": 0, "y": 0, "w": W})
		set_text(null)
		if c < 0:
			return -1
		if more and c == lines.size() - 1:
			page = 0 if start + 5 >= list.size() else page + 1
			continue
		return start + c
	return -1


func box_menu() -> void:
	while true:
		set_text(["SPIRIT BOX: " + str(G.storage.size()) + " resting here."])
		var c := await choose(["LEAVE ONE", "TAKE ONE", "DONE"], {"x": 70, "y": 30, "w": 90})
		set_text(null)
		if c < 0 or c == 2:
			return
		if c == 0:
			if G.party.size() <= 1:
				await say("You need at least one spirit with you.")
				continue
			var i := await pick_spirit(G.party, "Which spirit will rest here?")
			if i < 0:
				continue
			var alive := 0
			for s in G.party:
				if s.hp > 0 and s != G.party[i]:
					alive += 1
			if alive == 0:
				await say("Keep at least one spirit that can still fight.")
				continue
			var s: Dictionary = G.party[i]
			G.party.remove_at(i)
			G.storage.append(s)
			await say(name_of(s) + " settled into the warm water.")
		else:
			if G.storage.is_empty():
				await say("No spirits are resting here.")
				continue
			if G.party.size() >= 6:
				await say("Six spirits already travel with you. Leave one first.")
				continue
			var i := await pick_spirit(G.storage, "Which spirit will come with you?")
			if i < 0:
				continue
			var s: Dictionary = G.storage[i]
			G.storage.remove_at(i)
			s.hp = max_hp(s)
			G.party.append(s)
			await say(name_of(s) + " joined your team!")


func travel_menu() -> bool:
	var ids := []
	var labels := []
	for t in G.flags.visited:
		if D.areas.has(t) and D.areas[t].has("travel"):
			ids.append(t)
			labels.append(D.areas[t].travel.name)
	if ids.size() <= 1:
		await say("Once you've visited other towns, I can send you there in a blink.")
		return false
	set_text(["Where would you like to go?"])
	var c := await choose(labels, {"x": 40, "y": 0, "w": 120})
	set_text(null)
	if c < 0:
		return false
	var to: String = ids[c]
	if to == world.def.get("town", "") or (to == D.start_area and world.area == D.start_area):
		await say("You're already here!")
		return false
	await say("Hold on to your spirits...")
	sfx("heal")
	var tr: Dictionary = D.areas[to].travel
	await change_area(to, int(tr.x), int(tr.y), "down")
	return true


# ------------------------------------------------------------------ shops
func price_of(kind: String, id: String) -> int:
	if kind == "item":
		return int(D.items[id].get("price", 50))
	if D.gear_price.has(id):
		return int(D.gear_price[id])
	return {"COMMON": 600, "RARE": 1600, "LEGEND": 4000}.get(D.gear[id].rarity, 600)


func shop_menu(n: Dictionary) -> void:
	show_mon = true
	await say(n.name + ": Welcome! Gear, medicine and offerings. I buy too.")
	var cur := 0
	while true:
		set_text(["What can I do for you?"])
		var c := await choose(["BUY", "SELL", "LEAVE"], {"x": 96, "y": 30, "w": 64, "start": cur})
		set_text(null)
		if c < 0 or c == 2:
			break
		cur = c
		if c == 0:
			await shop_buy(n.shop)
		else:
			await shop_sell()
	show_mon = false
	await say(n.name + ": Thank you! Come again.")


func shop_buy(stock: Array) -> void:
	var cur := 0
	while true:
		var labels := []
		var kinds := []
		for id in stock:
			var kind := "gear" if D.gear.has(id) else "item"
			kinds.append(kind)
			var nm: String = D.gear[id].name if kind == "gear" else D.items[id].name
			labels.append(pad(nm, 13) + pad_l(price_of(kind, id), 5))
		var c := await choose(labels, {"x": 0, "y": 20, "w": W, "start": cur})
		if c < 0:
			return
		cur = c
		var id: String = stock[c]
		var kind: String = kinds[c]
		var price := price_of(kind, id)
		if kind == "gear":
			var g: Dictionary = D.gear[id]
			if id in G.gear:
				await say("You already have a " + g.name + ".")
				continue
			await say(g.about)
			if G.mon < price:
				await say("You don't have enough MON.")
				continue
			if not await yes_no("Buy the " + g.name + " for " + str(price) + " MON?"):
				continue
			G.mon -= price
			G.gear.append(id)
			sfx("chest")
			await say("You bought the " + g.name + "!")
			if await yes_no("Equip it now?"):
				G.equip[g.slot] = id
				await say("You equipped the " + g.name + ".")
			continue
		var it: Dictionary = D.items[id]
		await say(it.about)
		var counts := []
		var cl := []
		for q in [1, 5, 10]:
			if q * price <= G.mon:
				counts.append(q)
				cl.append(pad(str(q), 3) + pad_l(q * price, 5) + " MON")
		if counts.is_empty():
			await say("You don't have enough MON.")
			continue
		set_text(["How many " + it.name + "?"])
		var q := await choose(cl, {"x": 60, "y": 30, "w": 100})
		set_text(null)
		if q < 0:
			continue
		G.mon -= counts[q] * price
		G.bag[id] = int(G.bag.get(id, 0)) + counts[q]
		sfx("select")
		await say("You bought " + str(counts[q]) + " " + it.name + ".")


func shop_sell() -> void:
	var cur := 0
	while true:
		var list := []
		var labels := []
		for k in D.items:
			if int(G.bag.get(k, 0)) > 0:
				list.append({"kind": "item", "id": k})
				labels.append(pad(D.items[k].name + " x" + str(G.bag[k]), 15) + pad_l(price_of("item", k) / 2, 5))
		for g in G.gear:
			list.append({"kind": "gear", "id": g})
			var on: bool = G.equip.get(D.gear[g].slot, "") == g
			labels.append(pad(D.gear[g].name + ("*" if on else ""), 15) + pad_l(price_of("gear", g) / 2, 5))
		if list.is_empty():
			await say("You have nothing to sell.")
			return
		var page: int = cur / 6
		if page * 6 >= list.size():
			page = 0
		var start := page * 6
		var shown: Array = labels.slice(start, start + 6)
		var more: bool = list.size() > 6
		if more:
			shown.append("MORE...")
		var c := await choose(shown, {"x": 0, "y": 20, "w": W, "start": clampi(cur - start, 0, shown.size() - 1)})
		if c < 0:
			return
		if more and c == shown.size() - 1:
			cur = 0 if start + 6 >= list.size() else start + 6
			continue
		c += start
		cur = c
		var e: Dictionary = list[c]
		var value: int = price_of(e.kind, e.id) / 2
		if e.kind == "gear":
			var g: Dictionary = D.gear[e.id]
			if G.equip.get(g.slot, "") == e.id:
				await say("You're wearing that. Take it off in the GEAR menu first.")
				continue
			if not await yes_no("Sell the " + g.name + " for " + str(value) + " MON?"):
				continue
			G.gear.erase(e.id)
		else:
			if not await yes_no("Sell one " + D.items[e.id].name + " for " + str(value) + " MON?"):
				continue
			G.bag[e.id] -= 1
		G.mon += value
		sfx("select")


# ------------------------------------------------------------------ you, the samurai
func sam_lv() -> int:
	var lv := 1
	for s in G.party:
		lv = max(lv, int(s.lv))
	return lv


func sam_max() -> int:
	return int(D.samurai.hp) + int(D.samurai.hp_per_lv) * sam_lv()


func sam_def() -> float:
	return float(D.samurai.def) + float(D.samurai.def_per_lv) * sam_lv()


func strike_power() -> float:
	return (float(D.samurai.strike) + float(D.samurai.strike_per_lv) * sam_lv()) * gear_mul("strike")


func gear_mul(k: String) -> float:
	var m := 1.0
	for slot in G.get("equip", {}):
		m *= float(D.gear[G.equip[slot]].get(k, 1))
	return m


# ------------------------------------------------------------------ battle
func stage_mul(s: int) -> float:
	return (2.0 + s) / 2.0 if s >= 0 else 2.0 / (2.0 - s)


func base_damage(lv: int, atk: float, power: int, def: float) -> float:
	return float(floor(floor((floor(2 * lv / 5.0) + 2) * power * atk / def) / 50.0) + 2)


func battle_intro() -> void:
	sfx("encounter")
	bgm("battle")
	for i in 3:
		flash = 6
		await wait(6)
		await wait(4)
	for i in 24:
		wipe = (i + 1) / 24.0
		await tick


func animate_hp(side: String) -> void:
	var target: float
	var key: String
	if side == "foe":
		target = B.enemy.hp
		key = "foe_hp"
	elif side == "sam":
		target = G.sam.hp
		key = "sam_hp"
	else:
		target = B.party[B.me].hp
		key = "me_hp"
	while B[key] != target:
		var diff: float = target - B[key]
		var stepv: float = clampf(absf(diff), 0.0, 1.0)
		B[key] += stepv * sign(diff)
		if absf(B[key] - target) < 0.01:
			B[key] = target
		await tick


func foe_label() -> String:
	return "Foe " + name_of(B.enemy)


func battle(opts: Dictionary) -> String:
	var prev_mode := mode
	var team: Array = opts.get("team", [])
	if not team.is_empty():
		opts.enemy = team[0]
	else:
		team = [opts.enemy]
	var first := 0
	for i in G.party.size():
		if G.party[i].hp > 0:
			first = i
			break
	if G.sam.hp <= 0:
		G.sam.hp = sam_max()
	var kind: String = opts.kind
	B = {
		"enemy": opts.enemy, "kind": kind, "party": G.party, "me": first,
		"blighted": (kind != "duel" and not (kind == "wild" and G.flags.story_done)) or opts.enemy.id in ["kurohebi", "magatsu"],
		"calm": false, "team": team, "foe_i": 0, "name": opts.get("name", ""), "trainer": opts.get("trainer", false),
		"foe_stage": {"atk": 0, "def": 0}, "me_stage": {"atk": 0, "def": 0},
		"foe_x": 170.0, "me_x": -50.0, "sam_x": -40.0, "show_foe": true, "show_me": false, "show_sam": false,
		"hud_foe": false, "hud_me": false, "foe_hp": float(opts.enemy.hp), "me_hp": float(G.party[first].hp),
		"sam_hp": float(G.sam.hp), "bond": 0, "bond_show": 0.0, "bond_told": false,
		"aim": "spirit", "show_aim": false, "turn": 0,
		"last_action": 0, "last_move": 0, "last_stance": 0, "foe_blink": false, "me_blink": false, "sam_blink": false,
		"shake": 0, "foe_lunge": 0, "me_lunge": 0, "sam_lunge": 0, "foe_sink": 0, "me_sink": 0,
	}
	var bl0 := bond_level(G.party[first])
	B.bond = bl0 * 4
	B.bond_show = float(B.bond)
	await battle_intro()
	mode = "battle"
	for i in 24:
		wipe = 1.0 - (i + 1) / 24.0
		await tick
	wipe = 0.0
	for i in 30:
		B.foe_x = lerpf(170.0, 98.0, (i + 1) / 30.0)
		await tick
	B.hud_foe = true
	match kind:
		"duel":
			await say(opts.name + " sent out " + name_of(opts.enemy) + "!")
		"guardian":
			await say("The Blighted " + name_of(opts.enemy) + " won't let you pass!")
		"boss":
			await say(name_of(opts.enemy) + " looms over the shrine!")
		_:
			if B.blighted:
				await say("A Blighted " + name_of(opts.enemy) + " attacks!")
			else:
				await say("A wild " + name_of(opts.enemy) + " appears!")
	await send_out(B.me, false)
	var result := await battle_turns()
	if result == "lose" and kind != "intro":
		B = null
		await white_out()
		return "lose"
	if result == "win" and kind == "wild" and G.flags.story_done:
		await befriend()
	elif result == "win" and kind == "wild":
		await calm_up()
		await say(["The Blight fades from " + name_of(B.enemy) + ".", "It darts back into the tall grass."])
	elif result == "win" and kind == "guardian":
		await calm_up()
		await say("The Blight fades from " + name_of(B.enemy) + ". Its eyes clear.")
	for i in 16:
		fade = (i + 1) / 16.0
		await tick
	B = null
	mode = "world" if prev_mode == "battle" else prev_mode
	if not world.is_empty() and kind != "intro":
		bgm(region_music())
	else:
		bgm("village")
	for i in 16:
		fade = 1.0 - (i + 1) / 16.0
		await tick
	fade = 0.0
	return result


func send_out(idx: int, recall: bool) -> void:
	if recall:
		var old: Dictionary = B.party[B.me]
		if old.hp > 0:
			await say(name_of(old) + ", come back!")
		for i in 12:
			B.me_x = lerpf(40.0, -50.0, (i + 1) / 12.0)
			await tick
	B.me = idx
	B.me_stage = {"atk": 0, "def": 0}
	B.me_hp = float(B.party[idx].hp)
	B.me_sink = 0
	B.show_me = true
	var with_sam: bool = not B.show_sam
	B.show_sam = true
	B.hud_me = false
	set_text(["Go, " + name_of(B.party[idx]) + "!"])
	for i in 16:
		var t := (i + 1) / 16.0
		B.me_x = lerpf(-50.0, 40.0, t)
		if with_sam:
			B.sam_x = lerpf(-40.0, 4.0, t)
		await tick
	B.hud_me = true
	await wait(20)
	set_text(null)


func pick_aim() -> void:
	var p: float = float(D.aim_at_you.get(B.kind, D.aim_at_you.wild))
	B.aim = "you" if randf() < p else "spirit"
	if B.kind == "intro":
		B.aim = "you" if B.turn == 1 else "spirit"


func aim_line() -> String:
	return "It's eyeing YOU!" if B.aim == "you" else "It's eyeing " + name_of(B.party[B.me]) + "!"


func add_bond(n: float) -> void:
	B.bond = min(100, B.bond + int(round(n * gear_mul("bond"))))
	while B.bond_show < B.bond:
		B.bond_show = minf(float(B.bond), B.bond_show + 2.0)
		await tick


func choose_action() -> Dictionary:
	while true:
		var me: Dictionary = B.party[B.me]
		B.show_aim = true
		set_text([aim_line(), "WHAT NOW?"])
		var c := await choose(["FIGHT", "TEAM", "BAG", "RUN"], {"x": 72, "y": 96, "w": 88, "h": 48, "cols": 2, "col_w": 38, "row_h": 16, "cancel": false, "start": B.last_action})
		B.last_action = c
		if c == 0:
			set_text(null)
			var ids := []
			var names := []
			if B.bond >= 100:
				ids.append("kizuna")
				names.append("KIZUNA STRIKE")
			for m in me.moves:
				ids.append(m)
				names.append(D.moves[m].name)
			var footer := func(i: int) -> String:
				if ids[i] == "kizuna":
					return "SPIRIT + BLADE  POW 90"
				var mv: Dictionary = D.moves[ids[i]]
				return mv.ring.to_upper() + ("  POW " + str(mv.power) if int(mv.power) > 0 else "  SKILL")
			var start: int = 0 if B.bond >= 100 else min(B.last_move, ids.size() - 1)
			var m := await choose(names, {"x": 0, "y": 80, "w": W, "h": 64, "row_h": 10, "footer": footer, "start": start})
			if m < 0:
				continue
			if ids[m] == "kizuna":
				return {"type": "move", "move": "kizuna", "stance": ""}
			B.last_move = m
			var stance_help := func(i: int) -> String:
				return ["YOU SLASH THE FOE TOO", "HALVE DAMAGE THIS TURN", "IF IT EYES YOU, HIT BACK"][i]
			set_text(null)
			var st := await choose(["STRIKE", "GUARD", "COUNTER"], {"x": 0, "y": 80, "w": W, "h": 64, "row_h": 10, "footer": stance_help, "start": B.last_stance})
			if st < 0:
				continue
			B.last_stance = st
			return {"type": "move", "move": ids[m], "stance": ["strike", "guard", "counter"][st]}
		elif c == 1:
			set_text(null)
			var idx := await choose_team(false)
			if idx >= 0:
				return {"type": "switch", "idx": idx}
		elif c == 2:
			set_text(null)
			var item := await bag_view(true)
			if item != "":
				return {"type": "item", "item": item}
		else:
			return {"type": "run"}
	return {}


func choose_team(forced: bool) -> int:
	var start := 0
	for i in B.party.size():
		if i != B.me and B.party[i].hp > 0:
			start = i
			break
	while true:
		var lines := []
		for s in B.party:
			lines.append(team_line(s))
		var c := await choose(lines, {"x": 0, "y": 0, "w": W, "cancel": not forced, "start": start})
		if c < 0:
			return -1
		var s: Dictionary = B.party[c]
		if c == B.me and s.hp > 0:
			await say(name_of(s) + " is already out!")
			continue
		if s.hp <= 0:
			await say(name_of(s) + " has no strength left!")
			continue
		return c
	return -1


func lunge(side: String) -> void:
	var key: String = {"me": "me_lunge", "foe": "foe_lunge", "sam": "sam_lunge"}[side]
	var dirv := -1 if side == "foe" else 1
	for i in [3, 6, 8, 6, 3, 0]:
		B[key] = i * dirv
		await tick


func blink(key: String, big: bool) -> void:
	B[key] = true
	if big:
		B.shake = 20
	sfx("hit")
	for i in 24:
		if B.shake > 0:
			B.shake -= 1
		await tick
	B.shake = 0
	B[key] = false


func status_move(mv: Dictionary, side: String) -> void:
	var eff: String = mv.effect
	var on_foe_of_user := eff.begins_with("foe")
	var mine := (side == "me") != on_foe_of_user
	var target: Dictionary = B.me_stage if mine else B.foe_stage
	var who: String = name_of(B.party[B.me]) if mine else foe_label()
	var stat := "atk" if "atk" in eff else "def"
	var delta := 1 if eff.ends_with("up") else -1
	if abs(target[stat] + delta) > 6:
		await say("Nothing happened.")
		return
	target[stat] += delta
	await say(who + "'s " + stat.to_upper() + (" rose!" if delta > 0 else " fell!"))


func hit_foe(dmg: int, big: bool) -> void:
	await blink("foe_blink", big)
	B.enemy.hp = max(0, B.enemy.hp - dmg)
	await animate_hp("foe")


func my_attack(move_id: String) -> void:
	var me: Dictionary = B.party[B.me]
	var kizuna := move_id == "kizuna"
	var mv: Dictionary
	if kizuna:
		mv = {"name": "KIZUNA STRIKE", "ring": SP(me.id).ring, "power": 90, "acc": 100}
		B.bond = 0
		B.bond_show = 0.0
		B.bond_told = false
		await bond_gain(me, 4, true)
		await say(name_of(me) + " fuses into your blade!")
		for i in 3:
			flash = 6
			sfx("select")
			await wait(10)
	else:
		mv = D.moves[move_id]
		await say(name_of(me) + " used " + mv.name + "!")
	if randf() * 100.0 >= float(mv.acc):
		await say("The attack missed!")
		return
	if int(mv.power) == 0:
		await status_move(mv, "me")
		return
	if kizuna:
		await lunge("sam")
	else:
		await lunge("me")
	# Sky techniques ignore the attacker's own stat drops.
	var atk_stage: int = max(0, B.me_stage.atk) if mv.ring == "sky" else B.me_stage.atk
	var dmg := base_damage(me.lv, stat_of(me, "atk") * stage_mul(atk_stage), int(mv.power), stat_of(B.enemy, "def") * stage_mul(B.foe_stage.def))
	if mv.ring == SP(me.id).ring:
		dmg *= 1.5
	var mult := float(D.chart.get(mv.ring, {}).get(SP(B.enemy.id).ring, 1))
	dmg *= mult
	if kizuna:
		dmg *= 1.3
	dmg *= 0.85 + randf() * 0.15
	await hit_foe(max(1, int(floor(dmg))), mult > 1 or kizuna)
	if mult > 1:
		await say("It's very strong!")
	elif mult < 1:
		await say("It's not very strong...")
	if not kizuna:
		await add_bond(20)


func sam_strike() -> void:
	if B.enemy.hp <= 0:
		return
	await say("You slash with your blade!")
	await lunge("sam")
	var dmg := strike_power() * (0.9 + randf() * 0.2)
	await hit_foe(max(1, int(round(dmg))), false)
	await add_bond(15)


func enemy_move() -> String:
	var ms: Array = B.enemy.moves
	return ms[randi() % ms.size()]


func foe_attack(stance: String) -> void:
	var mv: Dictionary = D.moves[enemy_move()]
	var e: Dictionary = B.enemy
	var me: Dictionary = B.party[B.me]
	await say(foe_label() + " used " + mv.name + "!")
	if randf() * 100.0 >= float(mv.acc):
		await say("The attack missed!")
		return
	if int(mv.power) == 0:
		await status_move(mv, "foe")
		return
	await lunge("foe")
	var atk := stat_of(e, "atk") * stage_mul(B.foe_stage.atk)
	var rnd := 0.85 + randf() * 0.15
	if B.aim == "you":
		var dmg := base_damage(e.lv, atk, int(mv.power), sam_def()) * rnd / gear_mul("guard")
		if stance == "counter":
			await say("You read the attack and counter!")
			await lunge("sam")
			await hit_foe(max(1, int(round(dmg * 0.6 + strike_power() * 1.5))), true)
			await add_bond(25)
			return
		if stance == "guard":
			dmg *= 0.5
		var dmg_i: int = max(1, int(floor(dmg)))
		G.sam.hp = max(1 if B.kind == "intro" else 0, G.sam.hp - dmg_i)
		await blink("sam_blink", false)
		await animate_hp("sam")
		if stance == "guard":
			await say("Your guard softened the blow.")
			await add_bond(10)
		return
	var dd := stat_of(me, "def") * stage_mul(B.me_stage.def)
	var d2 := base_damage(e.lv, atk, int(mv.power), dd)
	if mv.ring == SP(e.id).ring:
		d2 *= 1.5
	var mult := float(D.chart.get(mv.ring, {}).get(SP(me.id).ring, 1))
	d2 *= mult * rnd
	if stance == "guard":
		d2 *= 0.5
	var di: int = max(1, int(floor(d2)))
	me.hp = max(1 if B.kind == "intro" else 0, me.hp - di)
	await blink("me_blink", mult > 1)
	await animate_hp("me")
	if mult > 1:
		await say("It's very strong!")
	elif mult < 1:
		await say("It's not very strong...")
	if stance == "guard":
		await say("You shielded " + name_of(me) + ".")
		await add_bond(10)


func sink(side: String) -> void:
	sfx("faint")
	var key := "foe_sink" if side == "foe" else "me_sink"
	for i in 20:
		B[key] = (i + 1) * 2
		await tick


func after_hit() -> String:
	if B.enemy.hp <= 0:
		B.show_aim = false
		await sink("foe")
		B.show_foe = false
		await say(foe_label() + " was beaten!")
		B.hud_foe = false
		await gain_exp()
		var fighter: Dictionary = B.party[B.me]
		for s2 in B.party:
			if s2 != fighter and s2.hp > 0:
				await bond_gain(s2, 1, true)
		await bond_gain(fighter, 3)
		if B.foe_i + 1 < B.team.size():
			await next_foe()
			return "fainted"
		return "win"
	if G.sam.hp <= 0:
		B.show_aim = false
		B.sam_blink = true
		await say("You fall to one knee...")
		return "lose"
	var me: Dictionary = B.party[B.me]
	if me.hp <= 0:
		B.show_aim = false
		await sink("me")
		B.show_me = false
		B.hud_me = false
		await say(name_of(me) + " is out of strength!")
		var any_left := false
		for s in B.party:
			if s.hp > 0:
				any_left = true
		if not any_left:
			return "lose"
		var idx := await choose_team(true)
		await send_out(idx, false)
		return "fainted"
	return ""


func next_foe() -> void:
	B.foe_i += 1
	B.enemy = B.team[B.foe_i]
	B.foe_stage = {"atk": 0, "def": 0}
	B.foe_hp = float(B.enemy.hp)
	B.foe_sink = 0
	B.foe_x = 170.0
	B.show_foe = true
	B.blighted = B.enemy.id in ["kurohebi", "magatsu"]
	await say(B.name + " sent out " + name_of(B.enemy) + "!")
	for i in 24:
		B.foe_x = lerpf(170.0, 98.0, (i + 1) / 24.0)
		await tick
	B.hud_foe = true


func intro_hint() -> void:
	if B.kind != "intro":
		return
	if B.turn == 1:
		await say(["KOHAKU fights, and so do you.", "Each turn, watch who the foe is eyeing.",
			"It's eyeing YOU. Pick a technique, then COUNTER to hit back."])
	elif B.turn == 2:
		await say(["Now it's eyeing KOHAKU.", "Pick STRIKE, and your blade attacks after KOHAKU."])


func battle_turns() -> String:
	while true:
		B.turn += 1
		pick_aim()
		B.show_aim = true
		await intro_hint()
		if B.bond >= 100 and not B.bond_told:
			B.bond_told = true
			await say(["Your BOND is full!", "KIZUNA STRIKE is ready in your technique list."])
		var act := await choose_action()
		set_text(null)
		var r := ""
		if act.type == "run":
			if B.kind == "duel":
				await say("There's no running from a duel!")
				B.turn -= 1
				continue
			if B.kind != "wild":
				await say("It blocks the way!")
				B.turn -= 1
				continue
			var me: Dictionary = B.party[B.me]
			if stat_of(me, "spd") >= stat_of(B.enemy, "spd") or randf() < 0.5:
				await say("You got away safely!")
				return "run"
			await say("Couldn't get away!")
			await foe_attack("")
			r = await after_hit()
		elif act.type == "switch":
			await send_out(act.idx, true)
			await foe_attack("")
			r = await after_hit()
		elif act.type == "item":
			if D.items[act.item].get("offer", false):
				await say("Save offerings for after the battle.")
				B.turn -= 1
				continue
			if not await use_item(act.item, true):
				B.turn -= 1
				continue
			await foe_attack("")
			r = await after_hit()
		else:
			B.show_aim = false
			var me: Dictionary = B.party[B.me]
			var ms := stat_of(me, "spd")
			var fs := stat_of(B.enemy, "spd")
			var me_first := ms > fs or (ms == fs and randf() < 0.5)
			var order := ["me", "foe"] if me_first else ["foe", "me"]
			for side in order:
				if side == "me":
					await my_attack(act.move)
					r = await after_hit()
					if r != "":
						break
					if act.stance == "strike":
						await sam_strike()
						r = await after_hit()
						if r != "":
							break
				else:
					await foe_attack(act.stance)
					r = await after_hit()
					if r != "":
						break
		if r == "win" or r == "lose":
			return r
	return ""


func calm_up() -> void:
	B.calm = true
	B.foe_sink = 40
	B.show_foe = true
	sfx("heal")
	for i in 20:
		B.foe_sink = 40 - (i + 1) * 2
		await tick
	B.foe_sink = 0


func befriend() -> void:
	var e: Dictionary = B.enemy
	await calm_up()
	await say(["The Blight fades from " + name_of(e) + ".", name_of(e) + " looks at you, curious."])
	var offers := []
	for k in D.items:
		if D.items[k].get("offer", false) and int(G.bag.get(k, 0)) > 0:
			offers.append(k)
	if offers.is_empty():
		await say(["You have nothing to offer it.", name_of(e) + " drifts away."])
		return
	var labels := []
	for k in offers:
		labels.append(pad(D.items[k].name, 8) + " ~" + str(G.bag[k]))
	labels.append("LEAVE")
	set_text(["Offer it something?"])
	var c := await choose(labels, {"x": 70, "y": 30, "w": 90})
	set_text(null)
	if c < 0 or c >= offers.size():
		await say(name_of(e) + " drifts away.")
		return
	var item: String = offers[c]
	G.bag[item] -= 1
	await say("You offered " + D.items[item].name + ".")
	var loves: bool = SP(e.id).likes == item
	if loves or randf() < float(D.befriend_chance):
		sfx("catch")
		flash = 6
		await wait(6)
		await say(name_of(e) + (" loves it!" if loves else " nibbles it."))
		add_spirit(e)
		await say(name_of(e) + " joined you!")
		if not (e in G.party):
			await say(name_of(e) + " went to the SPIRIT BOX. Visit any SPIRIT ONSEN to swap.")
	else:
		await say([name_of(e) + " sniffs it...", "It drifts away into the trees."])


func gain_exp() -> void:
	var base: int = int(SP(B.enemy.id).exp)
	var mult := 1.0 if B.kind == "wild" else 1.5
	if B.trainer:
		mult = 2.0
	var gain := int(floor(base * B.enemy.lv / 7.0 * mult * gear_mul("exp")))
	var active: Dictionary = B.party[B.me]
	await say(name_of(active) + " gained " + str(gain) + " EXP!")
	# the rest of the team learns by watching
	for s in B.party:
		if s != active and s.hp > 0:
			s.exp += gain / 2
			while s.exp >= exp_for(s.lv + 1) and s.lv < 100:
				await level_up(s)
	var target: int = active.exp + gain
	while active.exp < target:
		var stepv: int = max(1, int((target - active.exp) / 12))
		active.exp = min(target, active.exp + stepv)
		await tick
		if active.exp >= exp_for(active.lv + 1) and active.lv < 100:
			await level_up(active)


func level_up(s: Dictionary) -> void:
	var old_max := max_hp(s)
	var old_sam := sam_max()
	s.lv += 1
	s.hp += max_hp(s) - old_max
	G.sam.hp += sam_max() - old_sam
	if B != null and B.party[B.me] == s:
		B.me_hp = float(s.hp)
	if B != null:
		B.sam_hp = float(G.sam.hp)
	flash = 4
	sfx("levelup")
	await say(name_of(s) + " grew to level " + str(s.lv) + "!")
	for pair in SP(s.id).learn:
		if int(pair[0]) == s.lv:
			await learn_move(s, pair[1])


func learn_move(s: Dictionary, mid: String) -> void:
	var mv: Dictionary = D.moves[mid]
	if mid in s.moves:
		return
	if s.moves.size() < 4:
		s.moves.append(mid)
		await say(name_of(s) + " learned " + mv.name + "!")
		return
	await say(name_of(s) + " wants to learn " + mv.name + ", but already knows 4 techniques.")
	if await yes_no("Forget a technique for " + mv.name + "?"):
		var names := []
		for m in s.moves:
			names.append(D.moves[m].name)
		var c := await choose(names, {"x": 30, "y": 8})
		if c >= 0:
			var old: String = D.moves[s.moves[c]].name
			s.moves[c] = mid
			await say(name_of(s) + " forgot " + old + " and learned " + mv.name + "!")
			return
	await say(name_of(s) + " did not learn " + mv.name + ".")


# ------------------------------------------------------------------ title and intro
func title_screen() -> String:
	bgm("village")
	mode = "title"
	TITLE.items = []
	TITLE.cur = 0
	for i in 20:
		fade = 1.0 - (i + 1) / 20.0
		await tick
	fade = 0.0
	await wait_press(["a", "start"])
	TITLE.items = ["CONTINUE", "NEW GAME", "OPTIONS"] if has_save() else ["NEW GAME", "OPTIONS"]
	while true:
		await tick
		if menus.size() > 0:
			continue
		if is_pressed("up"):
			TITLE.cur = max(0, TITLE.cur - 1)
		if is_pressed("down"):
			TITLE.cur = min(TITLE.items.size() - 1, TITLE.cur + 1)
		if any_pressed(["a", "start"]):
			var choice: String = TITLE.items[TITLE.cur]
			if choice == "OPTIONS":
				await options_menu()
				continue
			for i in 16:
				fade = (i + 1) / 16.0
				await tick
			TITLE.items = []
			return choice
	return ""


# The night the Blight came: a short scene you play, not a speech.
func intro() -> void:
	night = true
	mode = "world"
	bgm("")
	region = region_at(player.y)
	for i in 30:
		fade = 1.0 - (i + 1) / 30.0
		await tick
	fade = 0.0
	var hana := npc("villager")
	var hx: int = hana.x
	var hy: int = hana.y
	await say("HANA: Wake up! The shrine is on fire!")
	await npc_walk(hana, "right", 18 - hana.x, 2)
	player.facing = "left"
	await say("HANA: Purple fire fell from the sky. The elder says it's the Blight!")
	await say("ELDER SORA: Stay back from the shrine! The five rings are broken!")
	var bl := npc("blight")
	sfx("bump")
	await npc_walk(bl, "up", 1)
	player.facing = "down"
	sfx("encounter")
	await say(["A Blighted lantern spirit drifts out of the smoke!", "You have no spirit to fight with..."])
	flash = 10
	sfx("catch")
	await wait(20)
	G.party.append(make_spirit(D.partner, int(D.partner_level)))
	G.sam.hp = sam_max()
	await say(["An amber fox leaps out of the flames!", "KOHAKU: Kon! Kon!"])
	await battle({"enemy": make_spirit("chochinbo", 3), "kind": "intro"})
	bl.hidden = true
	heal_all()
	await say("The lantern's purple glow fades. It floats away, calm again.")
	await say(["ELDER SORA: That fox chose you. Its name is KOHAKU.",
		"ELDER SORA: The Blight broke the five rings, and KAITO ran north with one.",
		"ELDER SORA: Bring it back before the Blight takes hold of him."])
	await say("HANA: Take these for the road!")
	for k in D.gift_items:
		G.bag[k] = int(G.bag.get(k, 0)) + int(D.gift_items[k])
	sfx("chest")
	await say(["You got 3 ONIGIRI, 2 INCENSE and 1 MOCHI.",
		"HANA: Keep them. Once the Blight is gone, calmed spirits may join you for food they like."])
	for i in 30:
		fade = (i + 1) / 30.0
		await tick
	night = false
	hana.x = hx
	hana.y = hy
	hana.facing = "down"
	player.x = int(D.start.x)
	player.y = int(D.start.y)
	player.facing = "down"
	region = region_at(player.y)
	G.flags.intro_done = true
	G.flags.respawn = [D.start_area, player.x, player.y]
	G.player = {"x": player.x, "y": player.y, "facing": "down"}
	setup_world()
	bgm("village")
	await wait(20)


func main_loop() -> void:
	await wait(10)
	fade = 1.0
	while true:
		var choice := await title_screen()
		if not (choice == "CONTINUE" and load_game()):
			new_game()
			setup_world()
			await intro()
			save_game()
		else:
			setup_world()
		mode = "world"
		bgm(region_music())
		for i in 16:
			fade = 1.0 - (i + 1) / 16.0
			await tick
		fade = 0.0
		popup = {"text": region, "start": frame, "until": frame + 150}
		if G.party.size() == 1 and G.flags.guardians.is_empty() and not G.flags.has("told_start"):
			G.flags.told_start = true
			await say(["KOHAKU sniffs the air.", "The road north starts past the fence. Talk to people for tips."])
		await world_loop()
