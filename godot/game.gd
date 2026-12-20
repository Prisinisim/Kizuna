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

const W := 160
const H := 144
const T := 16
const SAVE_PATH := "user://kizuna_save.json"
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
const RING_COLORS := {
	"fire": Color8(222, 74, 60), "water": Color8(60, 120, 192), "wind": Color8(40, 140, 120),
	"earth": Color8(156, 100, 60), "void": Color8(134, 92, 172),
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
var STARTER := {"cur": 0}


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
		"player": {"x": int(D.start.x), "y": int(D.start.y), "facing": D.start.facing},
		"party": [], "storage": [], "bag": D.start_items.duplicate(true), "gear": [],
		"flags": {"rival_beaten": false, "chests": {}, "starter": ""},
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
	if G.flags.rival_beaten:
		npc("rival").hidden = true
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
		"water":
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
	if _is(x, y - 1, ["water"]): mask |= 1
	if _is(x + 1, y, ["water"]): mask |= 2
	if _is(x, y + 1, ["water"]): mask |= 4
	if _is(x - 1, y, ["water"]): mask |= 8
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


func region_at(y: int) -> String:
	return "ROUTE 1" if y <= int(D.route_last_row) else "KOMORI VILLAGE"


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
		"starter":
			draw_starter()
		"intro":
			draw_intro()
		"boot":
			draw_rect(Rect2(0, 0, W, H), INK)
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


func draw_world() -> void:
	if w3d != null:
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
				if t == TID.water:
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
			var nf := npc_frame(n)
			draw_rect(Rect2(sx + 2, sy + 14, 12, 2), Color(0, 0, 0, 0.18))
			sprite_draw(sprite_index(n.sprite, nf.f), sx, sy, nf.flip)
			if n.bubble:
				box(sx + 1, sy - 15, 14, 14)
				text("!", sx + 5, sy - 11, RED)
	draw_popup()


func draw_popup() -> void:
	if popup != null and frame < popup.until:
		var k: int = min(frame - popup.start, popup.until - frame)
		var slide: int = min(0, -20 + k * 2)
		var tw: int = popup.text.length() * 6 + 16
		box(2, 2 + slide, tw, 18)
		text(popup.text, 10, 7 + slide)


func hp_bar(x: int, y: int, hp: float, mx: int, bw: int = 50) -> void:
	text_shadow("HP", x - 14, y - 2, GOLD, INK)
	draw_rect(Rect2(x - 1, y - 1, bw + 2, 6), INK)
	draw_rect(Rect2(x, y, bw, 4), SLATE)
	var frac := clampf(hp / float(mx), 0.0, 1.0)
	var w := int(round(bw * frac))
	if w > 0:
		var col := GREEN
		var hi := GREEN_LIGHT
		if frac < 0.2:
			col = RED
			hi = Color8(250, 146, 112)
		elif frac < 0.5:
			col = GOLD
			hi = GOLD_LIGHT
		draw_rect(Rect2(x, y, w, 4), col)
		draw_rect(Rect2(x, y, w, 1), hi)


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
		if B.ofuda:
			var wob := 0
			if B.ofuda_shake:
				wob = int(round(sin(frame / 2.0) * 2))
			_draw_ofuda(int(B.foe_x) + 16 + wob, 30)
		else:
			spirit_draw(e.id, int(B.foe_x) + shake + B.foe_lunge, 16, false, B.foe_sink)
	if B.throw_t >= 0:
		var t: float = B.throw_t / 24.0
		var tx := lerpf(40, 114, t)
		var ty := lerpf(70, 36, t) - sin(t * PI) * 26
		_draw_ofuda(int(tx), int(ty))
	if B.show_me and me != null and not (B.me_blink and (frame / 4) % 2 == 1):
		spirit_draw(me.id, int(B.me_x) + shake + B.me_lunge, 54, true, B.me_sink)
	if B.hud_foe:
		box(2, 2, 84, 30)
		text(name_of(e), 8, 7)
		text("L" + str(e.lv), 8, 18, SLATE)
		ring_dot(e, 24, 19)
		hp_bar(44, 20, B.foe_hp, max_hp(e), 36)
	if B.hud_me and me != null:
		box(80, 58, 78, 38)
		text(name_of(me), 86, 63)
		text("L" + str(me.lv), 86, 73, SLATE)
		ring_dot(me, 102, 74)
		hp_bar(118, 75, B.me_hp, max_hp(me), 34)
		text(pad_l(int(ceil(B.me_hp)), 3) + "/" + pad_l(max_hp(me), 3), 110, 82)
		# exp bar
		var lo := exp_for(me.lv)
		var hi := exp_for(me.lv + 1)
		var frac := clampf(float(me.exp - lo) / float(max(1, hi - lo)), 0.0, 1.0)
		draw_rect(Rect2(86, 92, 66, 2), SLATE_LIGHT)
		draw_rect(Rect2(86, 92, int(66 * frac), 2), BLUE)


func ring_dot(s: Dictionary, x: int, y: int) -> void:
	var ring: String = SP(s.id).ring
	draw_rect(Rect2(x, y, 5, 5), INK)
	draw_rect(Rect2(x + 1, y + 1, 3, 3), RING_COLORS.get(ring, SLATE))


func _draw_ofuda(x: int, y: int) -> void:
	draw_rect(Rect2(x - 1, y - 1, 10, 18), INK)
	draw_rect(Rect2(x, y, 8, 16), PAPER)
	draw_rect(Rect2(x + 3, y + 2, 2, 11), RED)
	draw_rect(Rect2(x + 1, y + 5, 6, 1), RED)
	draw_rect(Rect2(x + 1, y + 9, 6, 1), RED)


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


func draw_starter() -> void:
	draw_rect(Rect2(0, 0, W, H), CREAM)
	for i in range(0, W, 8):
		draw_rect(Rect2(i, 0, 4, H), Color(1, 1, 1, 0.12))
	text_shadow("CHOOSE YOUR PARTNER", 23, 6, INK, GOLD_LIGHT)
	for i in D.starters.size():
		var id: String = D.starters[i]
		var x: int = 4 + i * 52
		var sel: bool = i == STARTER.cur
		box(x, 18, 50, 74)
		if sel:
			draw_rect(Rect2(x + 3, 21, 44, 68), Color(GOLD_LIGHT, 0.45))
		var bob := 0
		if sel:
			bob = -((frame / 12) % 2)
		spirit_draw(id, x + 5, 24 + bob)
		var nm: String = SP(id).name
		if nm.length() > 7:
			nm = nm.substr(0, 7)
		text(nm, x + 25 - nm.length() * 3, 68)
		var ring: String = SP(id).ring
		var lw := ring.length() * 6 + 5
		ring_tag(ring, x + 25 - lw / 2, 78)


func draw_intro() -> void:
	draw_rect(Rect2(0, 0, W, H), CREAM)
	draw_rect(Rect2(0, 76, W, 20), Color8(236, 206, 146))
	# the elder, drawn big
	var idx := sprite_index("elder", "down0")
	draw_texture_rect_region(TEX_SPRITES, Rect2(56, 28, 48, 48), Rect2(idx * 16, 0, 16, 16))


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
		text("- " + mv.name, 8, 76 + i * 10)
		draw_rect(Rect2(140, 77 + i * 10, 6, 6), RING_COLORS.get(mv.ring, SLATE))
	text("AWAKENS: " + SP(s.id).awakens, 8, 120)
	text("B: BACK", 110, 132, SLATE)


func draw_glow() -> void:
	if glow == null:
		return
	var t: int = frame - glow.start
	var c := Vector2(glow.x + 8, glow.y + 8)
	for r in 6:
		var size: float = fmod(t * 2.5 + r * 12.0, 72.0)
		var col := GOLD_LIGHT if r % 2 == 0 else Color8(255, 248, 230)
		col.a = 1.0 - size / 72.0
		draw_arc(c, size, 0, TAU, 32, col, 2.0)
	for k in 8:
		var a := k * TAU / 8 + t * 0.03
		var ln := 10.0 + 6 * sin(t * 0.2 + k)
		draw_line(c + Vector2(cos(a), sin(a)) * 6, c + Vector2(cos(a), sin(a)) * (6 + ln), GOLD_LIGHT, 1.0)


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


func npc_walk(n: Dictionary, dir: String, steps: int) -> void:
	var d: Vector2i = DIRS[dir]
	n.facing = dir
	for s in steps:
		for i in 16:
			n.ox += d.x
			n.oy += d.y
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
	var rival := npc("rival")
	if not G.flags.rival_beaten and not rival.hidden and player.y == 6 and (player.x == 11 or player.x == 12):
		await rival_event()
		return
	if tile_at(player.x, player.y) == TID.tallgrass and randf() < float(D.encounter_chance):
		await wild_battle()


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
	elif t == TID.water:
		await say("The water is calm and clear.")
	elif t == TID.lantern:
		await say("A stone lantern. A small flame flickers inside.")


func talk(n: Dictionary) -> void:
	var before: String = n.facing
	n.facing = OPPOSITE[player.facing]
	if n.id == "rival" and not G.flags.rival_beaten:
		await rival_event()
		return
	await say(n.text)
	if n.id != "rival":
		n.facing = before


func heal_all() -> void:
	for s in G.party:
		s.hp = max_hp(s)


func shrine() -> void:
	await say("You bow at the shrine and ring the small bell.")
	heal_all()
	sfx("heal")
	flash = 8
	await wait(8)
	await say("Your spirits feel rested and at peace.")
	if save_game():
		await say("The shrine recorded your journey.")


func open_chest(x: int, y: int) -> void:
	var key := "%d,%d" % [x, y]
	if not D.chests.has(key):
		return
	var c: Dictionary = D.chests[key]
	var g: Dictionary = D.gear[c.gear]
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
	G.gear.append(c.gear)
	await say([g.rarity + "! You found a " + g.name + "!", g.about])


func rival_event() -> void:
	var r := npc("rival")
	r.facing = "down"
	r.bubble = true
	await wait(40)
	r.bubble = false
	await say(r.text)
	var mine: String = G.flags.starter if G.flags.starter != "" else G.party[0].id
	var foe := make_spirit(D.rival_team.get(mine, "kappachi"), int(D.rival_level))
	var res := await battle({"enemy": foe, "trainer": {"name": "KAITO", "rank": int(D.rival_rank)}})
	if res == "win":
		await say(["KAITO: Tch... not bad at all.", "KAITO: I'm heading north to train. Next time, I win!"])
		await npc_walk(r, "up", 4)
		r.hidden = true
		G.flags.rival_beaten = true


func wild_battle() -> void:
	var total := 0
	for w in D.wild:
		total += int(w.weight)
	var roll := randf() * total
	var pick: Dictionary = D.wild[0]
	for w in D.wild:
		roll -= int(w.weight)
		if roll < 0:
			pick = w
			break
	var lv := randi_range(int(pick.min), int(pick.max))
	await battle({"enemy": make_spirit(pick.spirit, lv), "trainer": null})


func white_out() -> void:
	await say(["You have no spirits left who can fight...", "You hurry back to the shrine."])
	heal_all()
	for i in 20:
		fade = i / 20.0
		await tick
	player.x = int(D.start.x)
	player.y = int(D.start.y)
	player.facing = "down"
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
		var lines := []
		for s in G.party:
			lines.append(team_line(s))
		var c := await choose(lines, {"x": 0, "y": 0, "w": W})
		if c < 0:
			return
		summary = G.party[c]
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


# ------------------------------------------------------------------ battle
func stage_mul(s: int) -> float:
	return (2.0 + s) / 2.0 if s >= 0 else 2.0 / (2.0 - s)


func gear_damage() -> float:
	var m := 1.0
	for g in G.gear:
		m *= float(D.gear[g].get("damage", 1))
	return m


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
	var target: int = B.enemy.hp if side == "foe" else B.party[B.me].hp
	var key := "foe_hp" if side == "foe" else "me_hp"
	while B[key] != target:
		var diff: float = target - B[key]
		var stepv: float = clampf(absf(diff), 0.0, 1.0)
		B[key] += stepv * sign(diff)
		if absf(B[key] - target) < 0.01:
			B[key] = float(target)
		await tick


func foe_label() -> String:
	return ("Foe " if B.trainer != null else "Wild ") + name_of(B.enemy)


func battle(opts: Dictionary) -> String:
	var prev_mode := mode
	var first := 0
	for i in G.party.size():
		if G.party[i].hp > 0:
			first = i
			break
	B = {
		"enemy": opts.enemy, "trainer": opts.trainer, "party": G.party, "me": first,
		"foe_stage": {"atk": 0, "def": 0}, "me_stage": {"atk": 0, "def": 0},
		"foe_x": 170.0, "me_x": -50.0, "show_foe": true, "show_me": false,
		"hud_foe": false, "hud_me": false, "foe_hp": float(opts.enemy.hp), "me_hp": float(G.party[first].hp),
		"last_action": 0, "foe_blink": false, "me_blink": false, "shake": 0,
		"foe_lunge": 0, "me_lunge": 0, "foe_sink": 0, "me_sink": 0,
		"ofuda": false, "ofuda_shake": false, "throw_t": -1,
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
	if opts.trainer != null:
		await say(opts.trainer.name + " wants to duel! RANK " + str(opts.trainer.rank) + ", POWER " + str(power_of(opts.enemy)) + ".")
		B.hud_foe = true
		await say(opts.trainer.name + " sent out " + name_of(opts.enemy) + "!")
	else:
		B.hud_foe = true
		await say("A wild " + name_of(opts.enemy) + " appeared!")
	await send_out(B.me, false)
	var result := await battle_turns()
	if result == "lose":
		B = null
		bgm("village")
		await white_out()
		return "lose"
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
			B.me_x = lerpf(24.0, -50.0, (i + 1) / 12.0)
			await tick
	B.me = idx
	B.me_stage = {"atk": 0, "def": 0}
	B.me_hp = float(B.party[idx].hp)
	B.me_sink = 0
	B.show_me = true
	B.hud_me = false
	set_text(["Go, " + name_of(B.party[idx]) + "!"])
	for i in 16:
		B.me_x = lerpf(-50.0, 24.0, (i + 1) / 16.0)
		await tick
	B.hud_me = true
	await wait(20)
	set_text(null)


func choose_action() -> Dictionary:
	while true:
		var me: Dictionary = B.party[B.me]
		set_text([name_of(me), "WHAT NOW?"])
		var c := await choose(["FIGHT", "TEAM", "BAG", "RUN"], {"x": 72, "y": 96, "w": 88, "h": 48, "cols": 2, "col_w": 38, "row_h": 16, "cancel": false, "start": B.last_action})
		B.last_action = c
		if c == 0:
			set_text(null)
			var names := []
			for m in me.moves:
				names.append(D.moves[m].name)
			var footer := func(i: int) -> String:
				var mv: Dictionary = D.moves[me.moves[i]]
				return mv.ring.to_upper() + ("  POW " + str(mv.power) if int(mv.power) > 0 else "  SKILL")
			var m := await choose(names, {"x": 0, "y": 80, "w": W, "h": 64, "row_h": 10, "footer": footer})
			if m >= 0:
				return {"type": "move", "move": me.moves[m]}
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
	while true:
		var lines := []
		for s in B.party:
			lines.append(team_line(s))
		var c := await choose(lines, {"x": 0, "y": 0, "w": W, "cancel": not forced})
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
	var key := "me_lunge" if side == "me" else "foe_lunge"
	var dirv := 1 if side == "me" else -1
	for i in [3, 6, 8, 6, 3, 0]:
		B[key] = i * dirv
		await tick


func attack(side: String, move_id: String) -> void:
	var mv: Dictionary = D.moves[move_id]
	var att: Dictionary = B.party[B.me] if side == "me" else B.enemy
	var tgt: Dictionary = B.enemy if side == "me" else B.party[B.me]
	var a_st: Dictionary = B.me_stage if side == "me" else B.foe_stage
	var d_st: Dictionary = B.foe_stage if side == "me" else B.me_stage
	var att_name: String = name_of(att) if side == "me" else foe_label()
	var def_name: String = foe_label() if side == "me" else name_of(tgt)
	await say(att_name + " used " + mv.name + "!")
	if randf() * 100.0 >= float(mv.acc):
		await say("The attack missed!")
		return
	if int(mv.power) == 0:
		var eff: String = mv.effect
		var target: Dictionary = d_st if eff.begins_with("foe") else a_st
		var who: String = def_name if eff.begins_with("foe") else att_name
		var stat := "atk" if "atk" in eff else "def"
		var delta := 1 if eff.ends_with("up") else -1
		if abs(target[stat] + delta) > 6:
			await say("Nothing happened.")
			return
		target[stat] += delta
		await say(who + "'s " + stat.to_upper() + (" rose!" if delta > 0 else " fell!"))
		return
	await lunge(side)
	# Void techniques ignore the attacker's own stat drops.
	var atk_stage: int = max(0, a_st.atk) if mv.ring == "void" else a_st.atk
	var A := stat_of(att, "atk") * stage_mul(atk_stage)
	var Dd := stat_of(tgt, "def") * stage_mul(d_st.def)
	var dmg := float(floor(floor((floor(2 * att.lv / 5.0) + 2) * int(mv.power) * A / Dd) / 50.0) + 2)
	if mv.ring == SP(att.id).ring:
		dmg *= 1.5
	var mult := float(D.chart.get(mv.ring, {}).get(SP(tgt.id).ring, 1))
	dmg *= mult
	if side == "me":
		dmg *= gear_damage()
	dmg *= 0.85 + randf() * 0.15
	var dmg_i: int = max(1, int(floor(dmg)))
	if side == "me":
		B.foe_blink = true
	else:
		B.me_blink = true
	if mult > 1:
		B.shake = 20
	sfx("hit")
	for i in 24:
		if B.shake > 0:
			B.shake -= 1
		await tick
	B.shake = 0
	B.foe_blink = false
	B.me_blink = false
	tgt.hp = max(0, tgt.hp - dmg_i)
	await animate_hp("foe" if side == "me" else "me")
	if mult > 1:
		await say("It's very strong!")
	elif mult < 1:
		await say("It's not very strong...")


func sink(side: String) -> void:
	sfx("faint")
	var key := "foe_sink" if side == "foe" else "me_sink"
	for i in 20:
		B[key] = (i + 1) * 2
		await tick


func after_hit() -> String:
	if B.enemy.hp <= 0:
		await sink("foe")
		B.show_foe = false
		await say(foe_label() + " fainted!")
		B.hud_foe = false
		await gain_exp(B.party[B.me])
		return "win"
	var me: Dictionary = B.party[B.me]
	if me.hp <= 0:
		await sink("me")
		B.show_me = false
		B.hud_me = false
		await say(name_of(me) + " fainted!")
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


func enemy_move() -> String:
	var ms: Array = B.enemy.moves
	return ms[randi() % ms.size()]


func enemy_turn() -> String:
	await attack("foe", enemy_move())
	return await after_hit()


func battle_turns() -> String:
	while true:
		var act := await choose_action()
		set_text(null)
		var r := ""
		if act.type == "run":
			if B.trainer != null:
				await say("There's no running from a duel!")
				continue
			var me: Dictionary = B.party[B.me]
			if stat_of(me, "spd") >= stat_of(B.enemy, "spd") or randf() < 0.5:
				await say("You got away safely!")
				return "run"
			await say("Couldn't get away!")
			r = await enemy_turn()
		elif act.type == "switch":
			await send_out(act.idx, true)
			r = await enemy_turn()
		elif act.type == "item":
			if act.item == "ofuda":
				if B.trainer != null:
					await say("You can't bond with another samurai's spirit!")
					continue
				if await throw_ofuda():
					return "caught"
				r = await enemy_turn()
			elif act.item == "herb":
				var me: Dictionary = B.party[B.me]
				G.bag.herb -= 1
				me.hp = min(max_hp(me), me.hp + 20)
				await say("You used a HERB on " + name_of(me) + ".")
				await animate_hp("me")
				r = await enemy_turn()
		else:
			var me: Dictionary = B.party[B.me]
			var ms := stat_of(me, "spd")
			var fs := stat_of(B.enemy, "spd")
			var me_first := ms > fs or (ms == fs and randf() < 0.5)
			var order := ["me", "foe"] if me_first else ["foe", "me"]
			for side in order:
				await attack(side, act.move if side == "me" else enemy_move())
				r = await after_hit()
				if r != "":
					break
		if r == "win" or r == "lose":
			return r
	return ""


func throw_ofuda() -> bool:
	G.bag.ofuda -= 1
	await say("You threw an OFUDA!")
	for i in 25:
		B.throw_t = i
		await tick
	B.throw_t = -1
	var e: Dictionary = B.enemy
	var p: float = float(SP(e.id).catch) * (1.25 - float(e.hp) / max_hp(e))
	var ok := randf() < p
	var shakes := 3 if ok else randi() % 3
	B.ofuda = true
	B.hud_foe = true
	await wait(20)
	for i in shakes:
		B.ofuda_shake = true
		sfx("shake")
		await wait(20)
		B.ofuda_shake = false
		await wait(16)
	if ok:
		sfx("catch")
		flash = 6
		await wait(6)
		await say("You bonded with " + name_of(e) + "!")
		e.hp = max(1, e.hp)
		if G.party.size() < 6:
			G.party.append(e)
		else:
			G.storage.append(e)
			await say(name_of(e) + " went to rest at the shrine.")
		return true
	B.ofuda = false
	await say(["Oh no! It broke free!", "Almost had it!", "So close!"][shakes])
	return false


func gain_exp(s: Dictionary) -> void:
	var base: int = int(SP(B.enemy.id).exp)
	var gain := int(floor(base * B.enemy.lv / 7.0 * (1.5 if B.trainer != null else 1.0)))
	await say(name_of(s) + " gained " + str(gain) + " EXP!")
	var target: int = s.exp + gain
	while s.exp < target:
		var stepv: int = max(1, int((target - s.exp) / 12))
		s.exp = min(target, s.exp + stepv)
		await tick
		if s.exp >= exp_for(s.lv + 1) and s.lv < 100:
			var old_max := max_hp(s)
			s.lv += 1
			s.hp += max_hp(s) - old_max
			if B != null and B.party[B.me] == s:
				B.me_hp = float(s.hp)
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


func intro() -> void:
	mode = "intro"
	for i in 16:
		fade = 1.0 - (i + 1) / 16.0
		await tick
	fade = 0.0
	await say([
		"ELDER SORA: Welcome, young samurai. I keep the shrine of KOMORI VILLAGE.",
		"Spirits called yokai wander these lands. Bond with them, and walk the path of the five rings.",
		"WATER beats FIRE, FIRE beats WIND, WIND beats EARTH, and EARTH beats WATER. VOID stands apart.",
		"Three spirits rest at the shrine today. Choose one to walk beside you.",
	])
	mode = "starter"
	STARTER.cur = 0
	while true:
		await tick
		if is_pressed("left"):
			STARTER.cur = (STARTER.cur + 2) % 3
		if is_pressed("right"):
			STARTER.cur = (STARTER.cur + 1) % 3
		if is_pressed("a"):
			var id: String = D.starters[STARTER.cur]
			await say(SP(id).name + ". " + SP(id).about)
			if await yes_no("Walk with " + SP(id).name + "?"):
				G.party.append(make_spirit(id, 5))
				G.flags.starter = id
				break
	mode = "intro"
	await say([
		name_of(G.party[0]) + " is now your partner!",
		"ELDER SORA: Take these OFUDA talismans. Throw one at a weakened wild spirit to bond with it.",
		"You received 5 OFUDA and 2 HERBS.",
		"Your old friend KAITO already left for the north road. Go after him, and rest here whenever you need.",
	])
	for i in 16:
		fade = (i + 1) / 16.0
		await tick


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
		await world_loop()
