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
var ending = null      # "to be continued" card


func _ready() -> void:
	for i in D.tiles.size():
		TID[D.tiles[i]] = i
	for i in D.tile_gfx.size():
		GFX[D.tile_gfx[i]] = i
	_load_settings()
	snd = preload("res://sound.gd").new()
	add_child(snd)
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
			while tb.chars < total:
				await tick
				if any_pressed(["a", "b"]):
					tb.chars = total
				else:
					tb.chars += 3 if fast_text else 1
			tb.arrow = true
			await wait_press(["a", "b"])
			sfx("blip")
			i += 2
	if not keep:
		tb = null
	else:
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
	if k == "hp":
		return int(floor(b * 2 * lv / 100.0)) + lv + 10
	return int(floor(b * 2 * lv / 100.0)) + 5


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
func new_game() -> void:
	G = {
		"player": {"x": int(D.intro_start.x), "y": int(D.intro_start.y), "facing": D.intro_start.facing},
		"party": [], "storage": [], "bag": D.start_items.duplicate(true), "gear": [],
		"sam": {"hp": 1},
		"flags": {"chests": {}, "cleared": {}, "guardians": {}, "kaito_beaten": false,
			"shard": false, "intro_done": false, "respawn": [int(D.start.x), int(D.start.y)]},
	}


func save_game() -> bool:
	G.player = {"x": player.x, "y": player.y, "facing": player.facing}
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
	var fresh := {"chests": {}, "cleared": {}, "guardians": {}, "kaito_beaten": false, "shard": false,
		"intro_done": true, "respawn": [int(D.start.x), int(D.start.y)]}
	for k in fresh:
		if not G.flags.has(k):
			G.flags[k] = fresh[k]
	return true


func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		var p = JSON.parse_string(f.get_as_text())
		if p is Dictionary:
			fast_text = bool(p.get("fast_text", false))


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"fast_text": fast_text}))


# ------------------------------------------------------------------ world
func setup_world() -> void:
	var m := []
	for row in D.map:
		m.append(row.duplicate())
	var npcs := []
	for n in D.npcs:
		var c: Dictionary = n.duplicate(true)
		c.x = int(c.x)
		c.y = int(c.y)
		c.hidden = false
		c.ox = 0
		c.oy = 0
		c.bubble = false
		npcs.append(c)
	world = {"map": m, "npcs": npcs, "w": m[0].size(), "h": m.size()}
	for key in G.flags.chests:
		var parts: PackedStringArray = key.split(",")
		world.map[int(parts[1])][int(parts[0])] = TID.chest_open
	for key in G.flags.cleared:
		var parts: PackedStringArray = key.split(",")
		var cx := int(parts[0])
		var cy := int(parts[1])
		world.map[cy][cx] = TID.stones if world.map[cy][cx] == TID.deepwater else TID.grass
	for n in world.npcs:
		if G.flags.guardians.has(n.id):
			n.hidden = true
	if G.flags.kaito_beaten:
		npc("rival").hidden = true
	if G.flags.intro_done:
		npc("blight").hidden = true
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
		if not n.hidden and n.x == x and n.y == y:
			return n
	return null


func walkable(x: int, y: int) -> bool:
	return not (tile_at(x, y) in D.solid) and npc_at(x, y) == null


func region_info(y: int) -> Dictionary:
	var best: Dictionary = D.regions[0]
	for r in D.regions:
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
	if not (mode == "world" and w3d != null):
		draw_rect(Rect2(0, 0, W, H), PAPER)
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
	if toast != null and frame < toast.until:
		var tw: int = toast.text.length() * 6 + 14
		box(W - tw, 0, tw, 18)
		text(toast.text, W - tw + 7, 5)
	if wipe > 0.0:
		var bh := int(ceil(H / 2.0 * wipe))
		draw_rect(Rect2(0, 0, W, bh), INK)
		draw_rect(Rect2(0, H - bh, W, bh), INK)
	if flash > 0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, 0.85) if flash % 8 < 4 else Color(0, 0, 0, 0))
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
	if w3d == null:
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


func draw_world() -> void:
	if w3d != null:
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
			var y: int = 108 + i * 11
			var sel: bool = i == TITLE.cur
			text_shadow(TITLE.items[i], 60, y, GOLD_LIGHT if sel else PAPER, INK)
			if sel and (frame / 16) % 2 == 0:
				text(">", 51, y, GOLD_LIGHT)
	elif (frame / 30) % 2 == 0:
		text_shadow("PRESS START", 47, 112, GOLD_LIGHT, INK)
	text("(C) 2026 PRISINISIM", 23, 134, SLATE_LIGHT)


func draw_ending() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(INK, 0.92))
	text_shadow("WATER RING SHARD", 32, 30, Color8(184, 232, 248), INK)
	draw_rect(Rect2(74, 46, 12, 12), Color8(60, 120, 192))
	draw_rect(Rect2(76, 48, 8, 8), Color8(184, 232, 248))
	text("1 OF 5 FOUND", 44, 66, PAPER)
	text_shadow("TO BE CONTINUED", 35, 92, GOLD_LIGHT, INK)
	text("THANK YOU FOR PLAYING", 17, 112, SLATE_LIGHT)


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
		if not walkable(player.x + dv.x, player.y + dv.y):
			if frame - int(player.get("bumped", -99)) > 20:
				player.bumped = frame
				sfx("bump")
			continue
		await walk(dv.x, dv.y, 2 if held.get("b", false) else 1)
		await after_step()


func after_step() -> void:
	var r := region_at(player.y)
	if r != region:
		region = r
		popup = {"text": r, "start": frame, "until": frame + 150}
	var kaito := npc("rival")
	if not G.flags.kaito_beaten and not kaito.hidden and player.y == 5 and (player.x == 11 or player.x == 12):
		await kaito_event()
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
	if D.signs.has(key):
		await say(D.signs[key])
	elif D.doors.has(key):
		await say(D.doors[key])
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


func talk(n: Dictionary) -> void:
	var before: String = n.facing
	if not n.has("spirit"):
		n.facing = OPPOSITE[player.facing]
	if n.id == "rival" and not G.flags.kaito_beaten:
		await kaito_event()
		return
	if n.id.begins_with("g_"):
		await guardian_event(n)
		return
	await say(n.text)
	n.facing = before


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
	glow = {"x": 64 + (fx - player.x) * 16, "y": 64 + (fy - player.y) * 16, "start": frame, "col": RING_COLORS[ring]}
	if w3d != null:
		var sp: Vector2 = w3d.cell_screen(fx, fy, w3d_scale)
		glow.x = int(sp.x) - 8
		glow.y = int(sp.y) - 8
	sfx("heal")
	await wait(40)
	for c in cells:
		world.map[c.y][c.x] = TID.stones if tname == "deepwater" else TID.grass
		G.flags.cleared["%d,%d" % [c.x, c.y]] = true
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
	await say("You bow at the shrine and ring the small bell.")
	heal_all()
	sfx("heal")
	flash = 8
	await wait(8)
	G.flags.respawn = [player.x, player.y]
	await say("You and your spirits feel rested.")
	if not G.storage.is_empty():
		await say(str(G.storage.size()) + " more spirits rest here. Six can travel with you.")
	if save_game():
		await say("The shrine recorded your journey.")


func open_chest(x: int, y: int) -> void:
	var key := "%d,%d" % [x, y]
	if not D.chests.has(key):
		return
	var c: Dictionary = D.chests[key]
	world.map[y][x] = TID.chest_open
	glow = {"x": 64 + (x - player.x) * 16, "y": 64 + (y - player.y) * 16, "start": frame}
	if w3d != null:
		var sp: Vector2 = w3d.cell_screen(x, y, w3d_scale)
		glow.x = int(sp.x) - 8
		glow.y = int(sp.y) - 8
	sfx("chest")
	await wait(80)
	glow = null
	G.flags.chests[key] = true
	if c.has("gear"):
		var g: Dictionary = D.gear[c.gear]
		G.gear.append(c.gear)
		await say([g.rarity + "! You found a " + g.name + "!", g.about])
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
	await say([name_of(foe) + " joined you!", "It can help on the road: it " + f.use.trim_suffix("!") + "."])
	if G.party.size() >= 6 and not (foe in G.party):
		await say(name_of(foe) + " went to rest at the shrine.")


func kaito_event() -> void:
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
		return
	G.flags.kaito_beaten = true
	G.flags.shard = true
	await say(["KAITO: How... I had the Blight on my side.",
		"KAITO: Keep your shard. There are four more rings out there, and I'll get them first!"])
	await npc_walk(k, "up", 1)
	k.hidden = true
	sfx("chest")
	await say(["You got the WATER RING SHARD!", "One of the five rings is safe again."])
	ending = true
	await wait(30)
	await wait_press(["a", "b", "start"])
	ending = null
	await say("You can keep exploring. Pray at the isle shrine to rest.")


func wild_battle(table: String) -> void:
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
	var lv := randi_range(int(pick.min), int(pick.max))
	await battle({"enemy": make_spirit(pick.spirit, lv), "kind": "wild"})


func white_out() -> void:
	await say(["You can't fight any more...", "You stumble back to the shrine."])
	heal_all()
	for i in 20:
		fade = i / 20.0
		await tick
	player.x = int(G.flags.respawn[0])
	player.y = int(G.flags.respawn[1])
	player.facing = "up"
	region = region_at(player.y)
	mode = "world"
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
	while true:
		var c := await choose(["TEAM", "BAG", "SAVE", "EXIT"], {"x": 94, "y": 0, "w": 66, "start": cur})
		if c < 0 or c == 3:
			return
		cur = c
		if c == 0:
			await team_view()
		elif c == 1:
			await bag_view(false)
		elif c == 2:
			if save_game():
				await say("Your journey was recorded.")
			else:
				await say("Saving is not available here.")


func team_view() -> void:
	while true:
		var lines := [pad("YOU", 10) + " L" + pad(sam_lv(), 2) + pad_l(G.sam.hp, 3) + "/" + pad_l(sam_max(), 3)]
		for s in G.party:
			lines.append(team_line(s))
		var c := await choose(lines, {"x": 0, "y": 0, "w": W})
		if c < 0:
			return
		if c == 0:
			await say(["That's you. You fight beside your spirits.", "Your level matches your strongest spirit."])
			continue
		summary = G.party[c - 1]
		await wait_press(["a", "b"])
		summary = null


func bag_items() -> Array:
	var list := []
	for k in D.items:
		if int(G.bag.get(k, 0)) > 0:
			list.append({"kind": "item", "id": k, "label": pad(D.items[k].name, 8) + " ~" + str(G.bag[k])})
	for g in G.gear:
		list.append({"kind": "gear", "id": g, "label": D.gear[g].name})
	return list


func bag_view(in_battle: bool) -> String:
	while true:
		var list := bag_items()
		if list.is_empty():
			await say("Your bag is empty.")
			return ""
		var labels := []
		for l in list:
			labels.append(l.label)
		var c := await choose(labels, {"x": 34, "y": 0, "w": 126})
		if c < 0:
			return ""
		var it: Dictionary = list[c]
		if in_battle and it.kind == "item":
			return it.id
		if it.kind == "gear":
			await say([D.gear[it.id].rarity + " GEAR", D.gear[it.id].about])
		else:
			await say(D.items[it.id].about)
	return ""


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
	for g in G.gear:
		m *= float(D.gear[g].get(k, 1))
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
		"blighted": kind != "duel" or opts.enemy.id == "kurohebi", "calm": false,
		"foe_stage": {"atk": 0, "def": 0}, "me_stage": {"atk": 0, "def": 0},
		"foe_x": 170.0, "me_x": -50.0, "sam_x": -40.0, "show_foe": true, "show_me": false, "show_sam": false,
		"hud_foe": false, "hud_me": false, "foe_hp": float(opts.enemy.hp), "me_hp": float(G.party[first].hp),
		"sam_hp": float(G.sam.hp), "bond": 0, "bond_show": 0.0, "bond_told": false,
		"aim": "spirit", "show_aim": false, "turn": 0,
		"last_action": 0, "last_move": 0, "last_stance": 0, "foe_blink": false, "me_blink": false, "sam_blink": false,
		"shake": 0, "foe_lunge": 0, "me_lunge": 0, "sam_lunge": 0, "foe_sink": 0, "me_sink": 0,
	}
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
		_:
			await say("A Blighted " + name_of(opts.enemy) + " attacks!")
	await send_out(B.me, false)
	var result := await battle_turns()
	if result == "lose" and kind != "intro":
		B = null
		bgm("village")
		await white_out()
		return "lose"
	if result == "win" and kind == "wild":
		await befriend()
	elif result == "win" and kind == "guardian":
		await calm_up()
		await say("The Blight fades from " + name_of(B.enemy) + ". Its eyes clear.")
	for i in 16:
		fade = (i + 1) / 16.0
		await tick
	B = null
	bgm("village")
	mode = "world" if prev_mode == "battle" else prev_mode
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
		var dmg := base_damage(e.lv, atk, int(mv.power), sam_def()) * rnd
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
			if act.item == "herb":
				var me: Dictionary = B.party[B.me]
				var who := await choose([name_of(me), "YOU"], {"x": 70, "y": 50, "w": 90})
				if who < 0:
					B.turn -= 1
					continue
				G.bag.herb -= 1
				if who == 0:
					me.hp = min(max_hp(me), me.hp + 20)
					await say("You used a HERB on " + name_of(me) + ".")
					await animate_hp("me")
				else:
					G.sam.hp = min(sam_max(), G.sam.hp + 20)
					await say("You ate a HERB.")
					await animate_hp("sam")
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
			await say(name_of(e) + " went to rest at the shrine.")
	else:
		await say([name_of(e) + " sniffs it...", "It drifts away into the trees."])


func gain_exp() -> void:
	var base: int = int(SP(B.enemy.id).exp)
	var gain := int(floor(base * B.enemy.lv / 7.0 * (1.5 if B.kind != "wild" else 1.0)))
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
	TITLE.items = ["CONTINUE", "NEW GAME"] if has_save() else ["NEW GAME"]
	while true:
		await tick
		if is_pressed("up"):
			TITLE.cur = max(0, TITLE.cur - 1)
		if is_pressed("down"):
			TITLE.cur = min(TITLE.items.size() - 1, TITLE.cur + 1)
		if any_pressed(["a", "start"]):
			var choice: String = TITLE.items[TITLE.cur]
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
		"HANA: Calmed spirits may join you if you offer food they like."])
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
	G.flags.respawn = [player.x, player.y]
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
		for i in 16:
			fade = 1.0 - (i + 1) / 16.0
			await tick
		fade = 0.0
		popup = {"text": region, "start": frame, "until": frame + 150}
		if G.party.size() == 1 and G.flags.guardians.is_empty() and not G.flags.has("told_start"):
			G.flags.told_start = true
			await say(["KOHAKU sniffs the air.", "The road north starts past the fence. Talk to people for tips."])
		await world_loop()
