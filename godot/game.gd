# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# The rules and the story. Everything runs as coroutines that wait on the
# 60 per second "tick" signal; world3d.gd, battle3d.gd and ui.gd show it.
extends Node

signal tick

var hold := false         # the clock waits while a new place is being built

const Data = preload("res://data.gd")
const SETTINGS_PATH := "user://kizuna_settings.json"
const DIRS := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const OPPOSITE := {"up": "down", "down": "up", "left": "right", "right": "left"}

const RING_COLORS := {
	"fire": Color8(238, 92, 56), "water": Color8(72, 146, 232), "wind": Color8(64, 190, 156),
	"earth": Color8(196, 140, 84), "sky": Color8(160, 120, 232),
}

var D: Dictionary = Data.DATA
var guide               # knows the way: guide.gd
var tales               # how spirits grow: tales.gd
var masks               # spirit masks: masks.gd
var photo               # photo mode: photo.gd
var maker             # choosing how you look: see maker.gd
var blades              # swords forged from two spirits: blades.gd
var forge = null        # the forging scene, while it plays
var tale_card = null    # a page of a spirit's tale {s, head, big, verse, foot, form, born}
var TID := {}          # tile name -> logical id

# input
var held := {}
var queued := {}
var pressed := {}

var frame := 0
var mode := "boot"
var tb = null          # text box {name, text, chars, arrow, ask}
var card = null        # the last full menu card, kept on screen while you read a message about it
var menus := []
var toast = null
var popup = null
var flash := 0
var fade := 0.0
var wipe := 0.0
var glow = null        # a burst of light over a cell {cx, cy, start, col}
var summary = null
var fast_text := false
var snd = null
var w3d = null
var ui = null
var goal := []         # where a click or tap told you to walk: the bends of the way still to come
var goal_act := ""     # what to do when you get there: talk or look, facing this way...
var goal_push := ""    # ...or walk on into it, for a door or a wild spirit
var push_left := 0
var running := false   # Shift is down
var steer := Vector2.ZERO   # the thumb stick: which way and how far
var since := {}        # when each key went down, so the newest one wins
var presses := 0
var pal_happy := -999  # when you last called your spirit
var party_wave := 0

var G := {}            # saved state
var world := {}
var player := {}
var region := ""
var B = null           # battle state
var TITLE := {"items": [], "cur": 0}
var night := false     # the intro happens at night
var day               # what time it is, and who is out
var weather           # clear, rain or mist
var calm              # the last calm day, before the Blight
var skip_calm := false # go straight to the night
var later             # the second half of the download
var saves             # your journeys, and the code to carry one
var kept := -999       # when your place was last kept without asking
var tracks            # prints that lead to hidden spirits
var ending = null      # a full-screen card: "chapter1" or "credits"
var music_level := 7
var sound_level := 7
var picture := -1      # picture quality you picked, or -1 to let the game choose
var show_mon := false  # your money in the corner, in shops
var roam_hit = null    # a wild spirit that walked into you
var busy := false      # a scene is playing; wild spirits hold still


func _ready() -> void:
	for i in D.tiles.size():
		TID[D.tiles[i]] = i
	guide = load("res://guide.gd").new(self)
	tales = load("res://tales.gd").new()
	tales.g = self
	blades = load("res://blades.gd").new()
	blades.g = self
	masks = load("res://masks.gd").new(self)
	day = load("res://day.gd").new(self)
	weather = load("res://weather.gd").new(self)
	tracks = load("res://tracks.gd").new(self)
	calm = load("res://prologue.gd").new(self)
	photo = load("res://photo.gd").new()
	photo.g = self
	maker = load("res://maker.gd").new()
	maker.g = self
	saves = load("res://saves.gd").new(self)
	later = load("res://later.gd").new(self)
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
		presses += 1
		since[b] = presses
	held[b] = on


func _physics_process(_delta: float) -> void:
	if hold: return
	frame += 1
	if G.has("played") and mode in ["world", "battle", "forge"]: G.played += _delta
	pressed = queued
	queued = {}
	if flash > 0:
		flash -= 1
	if not world.is_empty():   # where everyone was, so the picture can glide between ticks
		player.was = at_px(player)
		for n in world.npcs:
			n.was = at_px(n)
	if mode == "world" and not night and not calm.on and menus.is_empty() and (not busy or day.racing) and roam_hit == null:
		roam_change()
	if mode == "world" and not busy and not night and not calm.on and tb == null and menus.is_empty() and ending == null \
			and summary == null and fade <= 0.0 and not world.is_empty():
		roam_update()
		day.pass_time()
		weather.pass_time()
		tracks.watch()
	if not G.is_empty(): weather.ease(1.0 / 60.0)
	tick.emit()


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
# The story is written with NAMES IN CAPITALS. On screen they read as Names.
const KEEP_CAPS := ["HP", "EXP", "MAX", "OK", "II", "TV"]
const SMALL := {"OF": "of", "AND": "and", "MON": "mon", "BOND": "bond", "ON": "on", "TO": "to", "IN": "in", "TO:": "to"}
static var caps: RegEx


static func nice(t) -> String:
	var st := str(t)
	if caps == null:
		caps = RegEx.new()
		caps.compile("[A-Z][A-Z]+")
	var out := ""
	var at := 0
	for m in caps.search_all(st):
		var w := m.get_string()
		var i := m.get_start()
		out += st.substr(at, i - at)
		at = m.get_end()
		if w in KEEP_CAPS or (i > 0 and st[i - 1] == "'"):
			out += w
			continue
		var before := st.substr(0, i).strip_edges()
		var first := before == "" or before[-1] in [".", "!", "?", ":", "-"]
		if w == "YOU":
			out += "You" if first else "you"
		elif SMALL.has(w) and not first:
			out += SMALL[w]
		else:
			out += w[0] + w.substr(1).to_lower()
	return out + st.substr(at)


func one_line(t: String) -> String:
	return nice(t)


# ------------------------------------------------------------------ text box and menus
func say(paras, keep := false) -> void:
	if paras is String:
		paras = [paras]
	goal = []
	goal_act = ""
	for p in paras:
		var who := ""
		var body: String = p
		var c := body.find(": ")
		if c > 1 and c < 20 and body.substr(0, c) == body.substr(0, c).to_upper() and not body.substr(0, c) in ["CRESTS", "SPIRIT BOX"]:
			who = nice(body.substr(0, c))
			body = body.substr(c + 2)
		if who != "Magatsu":
			body = nice(body)
		for page in ui.pages(body, who):
			var total: int = page.length()
			tb = {"name": who, "text": page, "chars": 0, "arrow": false, "ask": false}
			while tb != null and tb.chars < total:
				await tick
				if tb == null:
					break
				if any_pressed(["a", "b"]):
					tb.chars = total
				else:
					tb.chars += 4 if fast_text else 2
			if tb == null:
				tb = {"name": who, "text": page, "chars": total, "arrow": true, "ask": false}
			tb.chars = total
			tb.arrow = true
			await wait_press(["a", "b"])
			sfx("blip")
	if not keep:
		tb = null
	elif tb != null:
		tb.arrow = false
		tb.ask = true


# A question or note that stays up while you choose.
func set_text(lines) -> void:
	tb = null if lines == null else {"name": "", "text": nice(" ".join(lines)), "chars": 9999, "arrow": false, "ask": true}


# Shows a menu and waits for a pick. kind says how ui.gd lays it out:
# "buttons" (a few big buttons), "list" (a card with a title and rows), "pause" or "title".
# rows can hold pictures, bars and notes; without them the plain labels are used.
func choose(items: Array, o := {}) -> int:
	var cols: int = o.get("cols", 1)
	var rows: Array = o.get("rows", [])
	if rows.is_empty():
		for it in items:
			rows.append({"t": nice(it)})
	var m := {
		"items": items, "rows": rows, "cols": cols, "cur": o.get("start", 0), "kind": o.get("kind", "buttons"),
		"title": nice(o.get("title", "")), "note": o.get("note", ""), "cancel": o.get("cancel", true),
		"mon": o.get("mon", false), "pick": -1, "scroll": 0.0, "born": frame, "look": -1,
	}
	if m.cur >= items.size():
		m.cur = 0
	if m.kind != "buttons":
		card = null
	menus.append(m)
	var result := -1
	while true:
		await tick
		if menus[-1] != m:
			continue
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
		if m.pick >= 0:
			m.cur = m.pick
			m.pick = -1
			result = m.cur
			sfx("select")
			break
		if is_pressed("a") and n > 0:
			result = m.cur
			sfx("select")
			break
		if m.cancel and is_pressed("b"):
			result = -1
			sfx("blip")
			break
	menus.erase(m)
	if m.kind == "list" and result >= 0:
		card = m
	return result


func yes_no(question: String, yes := "Yes", no := "No") -> bool:
	await say(question, true)
	var c := await choose([yes, no], {"rows": [{"t": yes, "i": "check"}, {"t": no, "i": "x"}], "cols": 2})
	tb = null
	return c == 0


# ------------------------------------------------------------------ rows for the menus
func spirit_row(sp: Dictionary) -> Dictionary:
	return {"who": sp.id, "t": nice(name_of(sp)), "lv": int(sp.lv), "hp": int(sp.hp), "max": max_hp(sp),
		"ring": SP(sp.id).ring, "dim": sp.hp <= 0, "form": tales.form(sp)}


func you_row() -> Dictionary:
	return {"who": "player", "t": "You", "lv": sam_lv(), "hp": int(G.sam.hp), "max": sam_max()}


func item_row(id: String, right := "") -> Dictionary:
	return {"item": id, "t": nice(D.items[id].name), "sub": nice(D.items[id].about), "right": right}


func GR(id: String) -> Dictionary:   # any piece of gear, a paired blade too
	return blades.gear(id) if "+" in id else D.gear[id]


func gear_row(id: String, right := "") -> Dictionary:
	var gr := GR(id)
	return {"item": id, "t": nice(gr.name), "sub": nice(gr.about), "right": right, "rare": gr.rarity,
		"on": G.equip.get(gr.slot, "") == id}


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
	var tb_: float = tales.boost(s, k)
	return v if tb_ == 1.0 else int(ceil(v * tb_))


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
	return s.get("nick", SP(s.id).name)


func power_of(s: Dictionary) -> int:
	return max_hp(s) + stat_of(s, "atk") + stat_of(s, "def") + stat_of(s, "spd")


# ------------------------------------------------------------------ saving
func fresh_flags(intro_done: bool) -> Dictionary:
	return {"chests": {}, "cleared": {}, "guardians": {}, "kaito_beaten": false, "shard": false,
		"intro_done": intro_done, "respawn": [D.start_area, int(D.start.x), int(D.start.y)],
		"beaten": {}, "crests": {}, "shards": {}, "visited": [D.start_area], "story_done": false, "seen": {}, "friends": {}, "lands": {D.start_area: true}, "woken": {}}


func new_game() -> void:
	G = {
		"look": Hero.clean(G.get("look")),
		"area": D.start_area,
		"player": {"x": int(D.intro_start.x), "y": int(D.intro_start.y), "facing": D.intro_start.facing},
		"party": [], "storage": [], "bag": D.start_items.duplicate(true), "gear": [], "equip": {},
		"mon": int(D.start_mon), "sam": {"hp": 1}, "flags": fresh_flags(false), "masks": [], "mask": "", "hour": 6.4, "played": 0.0,
	}


func save_game() -> bool:
	G.player = {"x": player.x, "y": player.y, "facing": player.facing}
	G.area = world.area
	G.saved = Time.get_unix_time_from_system()
	return saves.write(saves.slot, G)


# The look you last saved, for the title picture.
func peek_look() -> Dictionary:
	return Hero.clean(saves.peek(saves.latest()).get("look") if has_save() else null)


func _wear(look: Dictionary) -> void:
	G.look = look
	maker.show_()


func has_save() -> bool:
	return saves.latest() >= 0


func _fix_spirit(s: Dictionary) -> void:
	for k in ["lv", "exp", "hp"]:
		s[k] = int(s[k])
	s.bp = int(s.get("bp", 0))
	tales.fix(s)


func load_game(i := -1) -> bool:
	if i < 0: i = saves.slot if saves.has(saves.slot) else saves.latest()
	if i < 0: return false
	var parsed: Dictionary = saves.read(i)
	if parsed.is_empty():
		return false
	saves.slot = i
	G = parsed
	G.look = Hero.clean(G.get("look"))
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
	for s in G.party + G.storage:   # saves from before the spirit book and the map
		G.flags.seen[s.id] = true
		G.flags.friends[s.id] = true
	for gid in G.flags.guardians:
		for a in D.areas:
			for n in D.areas[a].npcs:
				if n.id == gid:
					G.flags.lands[a] = true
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
		if D.gear.has(g) or blades.real(g):
			known.append(g)
	G.gear = known
	if not G.has("equip"):
		G.equip = {}
		for g in G.gear:
			if not G.equip.has(GR(g).slot):
				G.equip[GR(g).slot] = g
	blades.fix_save()
	masks.fix_save()
	G.played = float(G.get("played", 0.0))
	tracks.fix_save()
	return true


func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		var p = JSON.parse_string(f.get_as_text())
		if p is Dictionary:
			fast_text = bool(p.get("fast_text", false))
			music_level = int(p.get("music", 7))
			sound_level = int(p.get("sound", 7))
			picture = int(p.get("picture", -1))


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"fast_text": fast_text, "music": music_level, "sound": sound_level, "picture": picture}))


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
		if parts.size() == 2 and in_map(int(parts[0]), int(parts[1])): world.map[int(parts[1])][int(parts[0])] = TID.chest_open
	for key in G.flags.cleared:
		if not key.begins_with(pre):
			continue
		var parts: PackedStringArray = key.trim_prefix(pre).split(",")
		var cx := int(parts[0])
		var cy := int(parts[-1])
		if in_map(cx, cy): world.map[cy][cx] = _under(cx, cy)
	for n in world.npcs:
		if G.flags.guardians.has(n.id):
			n.hidden = true
		if n.id == "t5_kaito" and G.flags.beaten.has(n.id):
			n.hidden = true
		if n.id == "rematch" and (not G.flags.story_done or G.flags.get("kaito_free", false)):
			n.hidden = true
		if n.id == "lastlight" and (not G.flags.story_done or not G.flags.get("kaito_free", false) or G.flags.get("naobi_free", false) or blades.legends_made() < 3):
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
		"moving": false, "vel": Vector2.ZERO, "look": Vector2.ZERO, "look_for": "", "from": Vector2i(int(G.player.x), int(G.player.y)),
		"walked": 99.0, "bumped": false}
	goal = []
	goal_act = ""
	goal_push = ""
	masks.sleepers()
	tracks.setup()
	region = region_at(player.y)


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
		if n.hidden or n.get("soft", false):
			continue
		if (n.x == x and n.y == y) or (n.has("mv") and n.tx == x and n.ty == y):
			return n
	return null


func walkable(x: int, y: int) -> bool:
	if calm.on and not calm.inside(x, y):
		return false
	var t := tile_at(x, y)
	return (not (t in D.solid) or masks.opens(t)) and npc_at(x, y) == null and not tracks.den_at(x, y)


func in_map(x: int, y: int) -> bool: return x >= 0 and y >= 0 and y < world.map.size() and x < world.map[y].size()


func region_info(y: int) -> Dictionary:
	var regs: Array = world.def.regions
	var best: Dictionary = regs[0]
	for r in regs:
		if y >= int(r.from):
			best = r
	return best


func region_at(y: int) -> String:
	return region_info(y).name


# ------------------------------------------------------------------ world logic
# You walk freely: x and y are the square your feet are in, ox and oy how far they are from its
# middle, in sixteenths of a square. Doors, people, chests and wild grass still go by the square.
const WALK := 1.25       # sixteenths of a square per tick
const RUN := 2.15
const BODY := 5.5        # half as wide as you are


func at_px(o: Dictionary) -> Vector2:
	return Vector2(o.x * 16 + 8 + o.ox, o.y * 16 + 8 + o.oy)


func put_px(p: Vector2) -> void:
	player.x = int(floor(p.x / 16.0))
	player.y = int(floor(p.y / 16.0))
	player.ox = p.x - player.x * 16 - 8
	player.oy = p.y - player.y * 16 - 8


# The way you are asked to go right now, from the stick or the keys. Two keys go
# diagonally; of two opposite keys the newest wins.
func wish() -> Vector2:
	if steer.length() > 0.22:
		return steer.normalized()
	return Vector2(_pull("left", "right"), _pull("up", "down")).normalized()


func _pull(a: String, b: String) -> float:
	var on_a: bool = held.get(a, false) or pressed.has(a)
	var on_b: bool = held.get(b, false) or pressed.has(b)
	if on_a and on_b:
		return -1.0 if since.get(a, 0) > since.get(b, 0) else 1.0
	return float(on_b) - float(on_a)


func pace() -> float:
	return _pace() * (0.86 if masks.swimming() else 1.0)


func _pace() -> float:
	if steer.length() > 0.22:
		return lerpf(0.7, RUN, clampf((steer.length() - 0.25) / 0.65, 0.0, 1.0))
	return RUN if held.get("b", false) or running else WALK


# Look where you are going. For talking and opening things there are still four ways to face.
func look_to(v: Vector2) -> void:
	var ax := absf(v.x)
	var ay := absf(v.y)
	var h := "right" if v.x > 0 else "left"
	var u := "down" if v.y > 0 else "up"
	if absf(ax - ay) < 0.16 and ax > 0.1:
		if player.facing != h and player.facing != u:
			player.facing = h if since.get(h, 0) > since.get(u, 0) else u
	else:
		player.facing = h if ax > ay else u
	player.look = v
	player.look_for = player.facing


# Moves you along one axis (0 across, 1 up and down) until something is in the way.
# Gives back the squares that stopped you.
func slide(ax: int, d: float) -> Array:
	var hits := []
	if d == 0.0:
		return hits
	var p := at_px(player)
	var sd := signf(d)
	var ot := 1 - ax
	var here := Vector2i(player.x, player.y)
	var edge := p[ax] + d + sd * BODY
	var lead := int(floor((edge - sd * 0.001) / 16.0))
	var go := d
	for c in range(int(floor((p[ot] - BODY + 0.001) / 16.0)), int(floor((p[ot] + BODY - 0.001) / 16.0)) + 1):
		var cell := Vector2i(lead, c) if ax == 0 else Vector2i(c, lead)
		if cell == here or walkable(cell.x, cell.y):
			continue
		var wall := lead * 16.0 if sd > 0 else lead * 16.0 + 16.0
		var room := (wall - sd * BODY - p[ax]) * sd
		if room < -0.01 and c != here[ot]:
			# someone stepped up beside you: you may still walk along them
			var over := (p[ot] + BODY) - c * 16.0 if c > here[ot] else c * 16.0 + 16.0 - (p[ot] - BODY)
			if over < -room:
				continue
		hits.append(cell)
		if maxf(room, 0.0) < absf(go):
			go = maxf(room, 0.0) * sd
	p[ax] += go
	put_px(p)
	return hits


# Stand still, in the middle of a square, before a scene starts.
func settle(cx := -1, cy := -1) -> void:
	goal = []
	goal_act = ""
	goal_push = ""
	player.vel = Vector2.ZERO
	player.look = Vector2.ZERO
	var to := Vector2((player.x if cx < 0 else cx) * 16 + 8, (player.y if cy < 0 else cy) * 16 + 8)
	while at_px(player).distance_to(to) > 0.01:
		player.moving = true
		put_px(at_px(player).move_toward(to, WALK))
		await tick
	player.moving = false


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
		if saves.due or frame % 5400 == 0: saves.quietly()
		if is_pressed("start"):
			await pause_menu()
			continue
		if is_pressed("bag"):
			await bag_view(false)
			card = null
			continue
		if is_pressed("map"):
			goal = []
			await map_view()
			continue
		if is_pressed("rest") and G.flags.intro_done:
			await day.rest()
			continue
		if is_pressed("photo"):
			goal = []
			await photo.open()
			continue
		if is_pressed("mask"):
			masks.swap()
			continue
		if frame % 20 == 0 and G.flags.intro_done and not masks.swimming():
			var gift: Dictionary = masks.due()
			if not gift.is_empty():
				await masks.give(gift.s, gift.m)
				continue
		if is_pressed("a"):
			goal = []
			goal_act = ""
			goal_push = ""
			player.moving = false
			var f0 := frame
			await interact()
			if frame != f0:
				player.vel = Vector2.ZERO
			continue
		await move_you()


# One tick of walking.
func move_you() -> void:
	var v := wish()
	var speed := pace()
	var led := false
	if v != Vector2.ZERO:
		goal = []
		goal_act = ""
		goal_push = ""
	else:
		var p := at_px(player)
		while not goal.is_empty() and p.distance_to(goal[0]) < 0.05:
			goal.pop_front()
		if not goal.is_empty():
			v = (goal[0] - p).normalized()
			speed = minf(speed, p.distance_to(goal[0]))
			led = true
		elif goal_act != "":
			player.moving = false
			player.vel = Vector2.ZERO
			player.facing = goal_act
			player.look = Vector2.ZERO
			var dv: Vector2i = DIRS[goal_act]
			goal_act = ""
			await wait(4)
			await interact(Vector2i(player.x, player.y) + dv)
			return
		elif goal_push != "":
			v = Vector2(DIRS[goal_push])
			push_left -= 1
			if push_left <= 0:
				goal_push = ""
	if v == Vector2.ZERO:
		player.vel = player.vel.move_toward(Vector2.ZERO, maxf(player.vel.length() * 0.45, 0.35))
	else:
		look_to(v)
		player.vel = v * speed if led else player.vel.move_toward(v * speed, speed * 0.4)
	if player.vel == Vector2.ZERO:
		player.moving = false
		player.bumped = false
		return
	var start := at_px(player)
	var w: Dictionary = world
	for ax in 2:
		var was := Vector2i(player.x, player.y)
		var hits := slide(ax, player.vel[ax])
		if not hits.is_empty():
			player.vel[ax] = 0.0
			# only what you walk straight at counts: brushing past a door doesn't open it
			if v[ax] != 0.0 and absf(v[ax]) > absf(v[1 - ax]) * 1.3:
				if await walk_into(ax, v, hits):
					player.vel = Vector2.ZERO
					return
				_round_corner(ax, v, hits, speed)
		if await _entered(was):
			if is_same(w, world):
				player.vel = Vector2.ZERO
			return
	var went := at_px(player).distance_to(start)
	player.walked += went
	player.moving = went > 0.05
	if player.moving:
		player.bumped = false
	elif v != Vector2.ZERO:
		if led:
			goal = []
			goal_act = ""
			goal_push = ""
		if not player.bumped:
			player.bumped = true
			sfx("bump")


# After a move: did your feet reach another square, and did something start there?
func _entered(was: Vector2i) -> bool:
	if Vector2i(player.x, player.y) == was:
		return false
	player.from = was
	var f0 := frame
	await after_step()
	return frame != f0


# You walked straight at something: a door opens, a wild spirit fights.
func walk_into(ax: int, v: Vector2, hits: Array) -> bool:
	var here := Vector2i(player.x, player.y)
	var ot := 1 - ax
	var off: float = player.ox if ot == 0 else player.oy
	for c in hits:
		var door = door_at(c.x, c.y)
		if door != null and c[ot] == here[ot] and absf(off) < 7.0:
			player.moving = false
			sfx("select")
			await change_area(door.to, int(door.x), int(door.y), door.facing)
			return true
		var n = npc_at(c.x, c.y)
		if n != null and n.get("roam", false) and (c[ot] == here[ot] or absf(off) > 6.0):
			player.moving = false
			await roam_battle(n)
			return true
		if c[ot] == here[ot] and await masks.walk_at(c, DIRS.find_key(c - here)):
			return true
	return false


# Caught on a corner while walking straight: slip sideways around it.
func _round_corner(ax: int, v: Vector2, hits: Array, speed: float) -> void:
	var ot := 1 - ax
	if absf(v[ot]) > 0.35:
		return
	var here := Vector2i(player.x, player.y)
	var ahead := here
	ahead[ax] += int(signf(v[ax]))
	var off: float = player.ox if ot == 0 else player.oy
	var to := 0.0
	if not (ahead in hits):
		to = -off   # the way ahead is open, only a shoulder is caught
	elif absf(off) > 3.0 and not interesting(ahead.x, ahead.y):
		var next := here
		next[ot] += int(signf(off))
		var past := ahead
		past[ot] += int(signf(off))
		if walkable(next.x, next.y) and walkable(past.x, past.y):
			to = signf(off) * 8.0
	if to != 0.0:
		slide(ot, clampf(to, -speed * 0.75, speed * 0.75))


# Calls your spirit over: it answers with a happy hop.
func call_pal() -> void:
	if frame - pal_happy > 70:
		pal_happy = frame
		sfx("blip")


# A click or tap on the ground: find the way there, around whatever is in between.
# If something you can talk to or look at is there, stop next to it and do that.
func walk_to(cx: int, cy: int) -> bool:
	if mode != "world" or busy or tb != null or not menus.is_empty():
		return false
	var here := Vector2i(player.x, player.y)
	var to := Vector2i(cx, cy)
	var act := false
	var n = npc_at(cx, cy)
	if n != null and n.get("roam", false):
		act = true
	elif not walkable(cx, cy):
		act = true
	if to == here:
		return false
	var from := {here: here}
	var q := [here]
	var end := here
	var found := false
	var best := here
	var near := 1e9
	while not q.is_empty() and not found:
		var c: Vector2i = q.pop_front()
		var dd := Vector2(c - to).length()
		if dd < near:
			near = dd
			best = c
		for d in DIRS.values():
			var nb: Vector2i = c + d
			if act and nb == to:
				end = c
				found = true
				break
			if from.has(nb) or absi(nb.x - here.x) > 26 or absi(nb.y - here.y) > 26 or not walkable(nb.x, nb.y):
				continue
			from[nb] = c
			q.append(nb)
			if nb == to:
				end = nb
				found = true
				break
	# a shop counter is talked across
	if act and D.tiles[tile_at(cx, cy)] != "counter" and n != null and not found and tile_at(cx, cy + 1) == TID.get("counter", -1):
		return walk_to(cx, cy + 1)
	var leap := ""
	if not found and masks.worn() == "kite":   # the leap that lands nearest to it
		for f in from:
			for k in DIRS:
				if absi(f.x - to.x) + absi(f.y - to.y) > 24 or tile_at(f.x + DIRS[k].x, f.y + DIRS[k].y) != TID.gap:
					continue
				var over: Dictionary = masks.landing(f, k)
				if over.has("cell") and Vector2(over.cell - to).length() < near - 0.5:
					near = Vector2(over.cell - to).length()
					best = f
					leap = k
	if not found:
		if near > 3.0 and leap == "":
			return false
		end = best
		act = false
	var cells := []
	var c := end
	while c != here:
		cells.push_front(c)
		c = from[c]
	# straight lines wherever there is room, instead of a staircase of squares
	goal = []
	_open = {here: true}
	var p := at_px(player)
	var i := 0
	while i < cells.size():
		var j := mini(cells.size() - 1, i + 14)
		while j > i and not clear_way(p, _mid(cells[j])):
			j -= 1
		if j == i and not clear_way(p, _mid(cells[i])):   # step to the middle of this square first
			goal.append(_mid(here if i == 0 else cells[i - 1]))
		p = _mid(cells[j])
		goal.append(p)
		i = j + 1
	goal_act = leap
	goal_push = ""
	if act:
		var last: String = DIRS.find_key(to - end)
		if door_at(cx, cy) != null or (n != null and n.get("roam", false)):
			if cells.is_empty():
				goal.append(_mid(here))
			goal_push = last
			push_left = 30
		elif n != null or interesting(cx, cy):
			goal_act = last
	return not goal.is_empty() or goal_act != "" or goal_push != ""


func _mid(c: Vector2i) -> Vector2:
	return Vector2(c.x * 16 + 8, c.y * 16 + 8)


var _open := {}          # squares already looked at while finding this way


# Can you walk from a to b in a straight line?
func clear_way(a: Vector2, b: Vector2) -> bool:
	var n := int(ceil(a.distance_to(b) / 2.0))
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var q: Vector2 = (p + k * (BODY + 0.3)) / 16.0
			var c := Vector2i(int(floor(q.x)), int(floor(q.y)))
			if not _open.has(c):
				_open[c] = walkable(c.x, c.y)
			if not _open[c]:
				return false
	return true


func interesting(x: int, y: int) -> bool:
	var key := "%d,%d" % [x, y]
	if npc_at(x, y) != null or tracks.den_at(x, y) or world.def.get("signs", {}).has(key) or world.def.get("doors", {}).has(key):
		return true
	var t: String = D.tiles[tile_at(x, y)]
	if masks.verb(t) != "":
		return true
	return not masks.opens(tile_at(x, y)) and t in ["gap", "shrine", "chest", "bramble", "boulder", "mist", "deepwater", "lantern", "pool", "shelf", "scroll", "counter"]


# The square the action button works on: the one before you, or, when you stand well to one
# side, the one next to it. People come before things.
func facing_cell() -> Vector2i:
	var dv: Vector2i = DIRS[player.facing]
	var front := Vector2i(player.x, player.y) + dv
	var off: float = player.oy if dv.y == 0 else player.ox
	var best := front
	var top := _worth(front, dv) + 0.5
	if absf(off) > 1.5:
		var side := front + (Vector2i(0, int(signf(off))) if dv.y == 0 else Vector2i(int(signf(off)), 0))
		if _worth(side, dv) > top:
			best = side
	return best


func _worth(c: Vector2i, dv: Vector2i) -> float:
	if npc_at(c.x, c.y) != null:
		return 2.0
	if D.tiles[tile_at(c.x, c.y)] == "counter" and npc_at(c.x + dv.x, c.y + dv.y) != null:
		return 2.0
	return 1.0 if interesting(c.x, c.y) else 0.0


# What pressing the action button would do right now, for the button and the hint over it.
func action_name() -> String:
	if world.is_empty() or player.is_empty():
		return ""
	var dv: Vector2i = DIRS[player.facing]
	var at := facing_cell()
	var fx := at.x
	var fy := at.y
	if calm.on:
		var does = calm.verb(at)
		if does != null:
			return does
	var n = npc_at(fx, fy)
	var t: String = D.tiles[tile_at(fx, fy)]
	if n == null and t == "counter":
		n = npc_at(fx + dv.x, fy + dv.y)
	if n != null:
		return "Battle" if n.get("roam", false) or n.id.begins_with("g_") else "Talk"
	if tracks.den_at(fx, fy):
		return "Look"
	var key := "%d,%d" % [fx, fy]
	if world.def.get("signs", {}).has(key):
		return "Read"
	if world.def.get("doors", {}).has(key):
		return "Enter" if world.def.doors[key] is Dictionary else "Knock"
	if masks.verb(t) != "":
		return masks.verb(t)
	return {"gap": "Look", "shrine": "Pray", "chest": "Open", "bramble": "Look", "boulder": "Look", "mist": "Look", "deepwater": "Look",
		"lantern": "Look", "scroll": "Read", "shelf": "Look", "pool": "Look"}.get(t, "")


# The line under the place's name: what the story asks of you next.
func objective() -> String:
	return guide.quest().text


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
	player.moving = false
	player.vel = Vector2.ZERO
	for i in 12:
		fade = (i + 1) / 12.0
		await tick
	G.area = to
	G.player = {"x": x, "y": y, "facing": facing}
	setup_world()
	masks.fly_in_start()
	G.flags.lands[to] = true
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
	saves.due = true
	await masks.fly_in()
	busy = false
	await trainer_check()


func after_step() -> void:
	if calm.on:
		region = region_at(player.y)
		return
	var key := "%d,%d" % [player.x, player.y]
	var wp = world.def.get("warps", {}).get(key)
	if wp != null:
		if wp.has("need") and not flag_on(wp.need):
			busy = true
			player.moving = false
			await say(wp.block)
			var back = DIRS.find_key(player.from - Vector2i(player.x, player.y))
			if back != null:
				player.facing = back
				await settle(player.from.x, player.from.y)
			busy = false
			return
		await change_area(wp.to, int(wp.x), int(wp.y), wp.facing)
		return
	masks.stepped()
	var r := region_at(player.y)
	if r != region:
		region = r
		popup = {"text": r, "start": frame, "until": frame + 150}
		bgm(region_music())
	var kaito := npc("rival")
	if world.area == D.start_area and not G.flags.kaito_beaten and not kaito.is_empty() and not kaito.hidden \
			and player.y == 5 and (player.x == 11 or player.x == 12):
		busy = true
		await settle()
		await kaito_event()
		return
	if await trainer_check():
		return
	var wild: String = region_info(player.y).wild
	if wild == "" or tile_at(player.x, player.y) != TID.tallgrass or player.walked < 12.0:
		return
	player.walked = 0.0   # zigzagging over an edge is not a new step
	if randf() < float(D.encounter_chance):
		player.moving = false
		await wild_battle(wild)


func interact(cell = null) -> void:
	var dv: Vector2i = DIRS[player.facing]
	var at: Vector2i = facing_cell() if cell == null else cell
	var fx := at.x
	var fy := at.y
	if _worth(at, dv) > 0.0:   # turn right to it
		var seen := at if npc_at(fx, fy) != null or npc_at(fx + dv.x, fy + dv.y) == null else at + dv
		player.look = (_mid(seen) - at_px(player)).normalized()
		player.look_for = player.facing
	if calm.on and await calm.use(at):
		return
	var key := "%d,%d" % [fx, fy]
	var n = npc_at(fx, fy)
	if n != null:
		await talk(n)
		return
	if await tracks.look(fx, fy):
		return
	var t := tile_at(fx, fy)
	var tname: String = D.tiles[t]
	if tname == "counter":
		var across = npc_at(fx + dv.x, fy + dv.y)
		if across != null:
			await talk(across)
			return
	if await masks.use(at, tname):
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
		await say("A paper lantern. A small flame flickers inside.")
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
	if n.get("asleep", false):
		await masks.wake(n)
	elif n.id == "rival" and not G.flags.kaito_beaten:
		await kaito_event()
	elif n.id == "tetsu":
		await blades.smith(n)
	elif n.id == "rematch":
		await blades.rematch(n)
	elif n.id == "lastlight":
		await blades.last_light(n)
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
				await settle()
				await wait(36)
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
	var res := await battle({"team": make_team(M.team), "kind": "duel", "name": n.name, "trainer": true, "song": "boss"})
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
	var list: Array = day.table(table)
	var total := 0.0
	for w in list:
		total += w.weight
	var roll := randf() * total
	var pick: Dictionary = list[0]
	for w in list:
		roll -= w.weight
		if roll < 0.0:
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
				"spirit": w.spirit, "lv": w.lv, "roam": true, "home": r.wild, "when": day.mark(), "blighted": not G.flags.story_done,
				"facing": "down", "text": [], "hidden": false, "ox": 0, "oy": 0, "bubble": false})
			k += 1


# When the hour changes, spirits who don't care for it slip away one by one and others come out elsewhere.
func roam_change() -> void:
	if world.is_empty() or world.indoor or frame % 24 != 0:
		return
	for n in world.npcs:
		if not n.get("roam", false) or n.has("mv") or n.get("when", -1) == day.mark():
			continue
		if not n.hidden and day.glad(n.spirit) >= 1.6:
			n.when = day.mark()
			continue
		n.when = day.mark()
		var cells := []
		for y in world.h:
			if region_info(y).wild != n.home:
				continue
			for x in world.w:
				if world.map[y][x] == TID.tallgrass and absi(x - player.x) + absi(y - player.y) > 3 and npc_at(x, y) == null:
					cells.append(Vector2i(x, y))
		if cells.is_empty():
			continue
		var c: Vector2i = cells.pick_random()
		var w := pick_wild(n.home)
		n.x = c.x
		n.y = c.y
		n.spirit = w.spirit
		n.name = SP(w.spirit).name
		n.lv = w.lv
		n.hidden = false
		n.came = frame
		n.erase("was")
		return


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
		var gap := (at_px(player) - _mid(Vector2i(tx, ty))).abs()
		if maxf(gap.x, gap.y) < 8.0 + BODY + RUN * 2.0:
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


# What is left when something is cleared away: the road, if a road runs through.
func _under(x: int, y: int) -> int:
	if world.map[y][x] == TID.deepwater:
		return TID.stones
	for d in [Vector2i(0, -1), Vector2i(0, 1)]:
		var c: Vector2i = Vector2i(x, y) + d
		while c.y >= 0 and c.y < world.h and world.map[c.y][c.x] in [TID.boulder, TID.bramble, TID.mist]:
			c += d
		if c.y >= 0 and c.y < world.h and world.map[c.y][c.x] == TID.path:
			return TID.path
	return TID.grass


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
		var more: Array = {"bramble": ["g_hinoko", "One waits in Ash Hollow, west of Route 1."], "boulder": ["g_tsuchimaru", "One waits in Mossy Quarry, east of the Bamboo Grove."],
			"deepwater": ["g_kappachi", "One waits in Kappa Pond, west of the Bamboo Grove."], "mist": ["g_takosuzume", "One waits on the road to Tsurugi Town."]}[tname]
		await say([f.hint, more[1]] if not G.flags.guardians.has(more[0]) else [f.hint])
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
	glow = {"cx": fx, "cy": fy, "start": frame, "col": RING_COLORS[ring]}
	sfx("heal")
	await wait(40)
	for c in cells:
		world.map[c.y][c.x] = _under(c.x, c.y)
		G.flags.cleared["%s:%d,%d" % [world.area, c.x, c.y]] = true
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
	glow = {"cx": x, "cy": y, "start": frame, "col": Color(1.0, 0.84, 0.42)}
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
	G.flags.seen[s.id] = true
	G.flags.friends[s.id] = true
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
	if not (foe in G.party):   # guardians open trails, so make it easy to keep this one beside you
		if await yes_no("Your team is full. Should " + name_of(foe) + " walk with you now?", "Yes, swap", "Not now"):
			var rows := []
			for s in G.party:
				rows.append(spirit_row(s))
			var c := await choose(rows, {"kind": "list", "title": "Who rests instead?", "rows": rows})
			card = null
			if c >= 0:
				G.storage.erase(foe)
				G.storage.append(G.party[c])
				await say(name_of(G.party[c]) + " went to rest at the spirit onsen.")
				G.party[c] = foe
				return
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
	await settle()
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
		var res := await battle({"team": make_team(D.kaito_final), "kind": "duel", "name": "KAITO", "trainer": true, "song": "boss"})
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
	bgm("ending")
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
func pause_menu() -> void:
	var cur := 0
	goal = []
	while true:
		var c := await choose(["TEAM", "MAP", "BAG", "BOOK", "GEAR", "LOOK", "PHOTO", "SAVE", "OPTIONS"], {"kind": "pause", "start": cur, "title": "Menu", "mon": true, "cols": 3 if ui.wide else 2, "rows": [
			{"t": "Team", "i": "team", "c": "red"}, {"t": "Map", "i": "map", "c": "wind"}, {"t": "Bag", "i": "bag", "c": "gold"}, {"t": "Spirit book", "i": "book", "c": "red"},
			{"t": "Gear", "i": "armor", "c": "blue"}, {"t": "Your look", "i": "star", "c": "gold"}, {"t": "Photo", "i": "cam", "c": "sky"}, {"t": "Save", "i": "check", "c": "wind"}, {"t": "Options", "i": "cog", "c": "earth"}]})
		var at_row := c
		if c >= 0:
			c = [0, 6, 1, 7, 2, 8, 5, 3, 4][c]
		if c < 0:
			break
		if c == 5:
			card = null
			await photo.open()
			return
		if c == 8:
			card = null
			await maker.open()
			return
		cur = at_row
		if c == 0:
			await team_view()
		elif c == 6:
			await map_view()
		elif c == 7:
			await book_view()
		elif c == 1:
			await bag_view(false)
		elif c == 2:
			await gear_view()
		elif c == 3:
			if save_game():
				await say("Your journey was recorded.")
				if not G.flags.has("told_backup"):
					G.flags.told_backup = true
					await say("Phones and browsers sometimes clear what a page has kept. For a spare, open Options and make a backup code.")
			else:
				await say("Saving is not available here.")
		elif c == 4:
			await options_menu()
		card = null
	card = null


# Lands you have set foot in show on the map.
func been(a: String) -> bool:
	return G.flags.lands.has(a) or a == G.area or a in G.flags.visited


# A menu the ui draws itself: arrows and taps move the choice, b closes it.
func browse(m: Dictionary) -> void:
	m.merge({"rows": [], "cols": 1, "cur": 0, "cancel": true, "mon": false, "note": "", "pick": -1, "scroll": 0.0, "born": frame, "look": -1})
	menus.append(m)
	sfx("select")
	while true:
		await tick
		if menus[-1] != m:
			continue
		var n: int = m.items.size()
		var was: int = m.cur
		if is_pressed("up") and m.cur - m.cols >= 0:
			m.cur -= m.cols
		if is_pressed("down") and m.cur + m.cols < n:
			m.cur += m.cols
		if is_pressed("left") and m.cur > 0:
			m.cur -= 1
		if is_pressed("right") and m.cur < n - 1:
			m.cur += 1
		if m.pick >= 0:
			m.cur = m.pick
			m.pick = -1
		if m.cur != was:
			sfx("blip")
		if any_pressed(["b", "a", "start", "map"]):
			sfx("blip")
			break
	menus.erase(m)


func map_view() -> void:
	var lands := []
	for a in guide.LANDS:
		lands.append(a)
		if a == D.start_area:
			lands.append_array(guide.HOLLOWS)
		if guide.PARENT.has(a) and been(guide.PARENT[a]): lands.append(guide.PARENT[a])
	var at: int = lands.find(str(world.area).split("_")[0]) if world.indoor else lands.find(world.area)
	await browse({"kind": "map", "title": "Map", "items": lands, "lands": lands, "cur": maxi(at, 0), "cols": 1 if ui.wide else 3})


func book_view() -> void:
	await browse({"kind": "book", "title": "Spirit book", "items": D.spirit_order, "cols": 4 if ui.wide else 5})


func team_view() -> void:
	var cur := 0
	while true:
		var rows := [you_row()]
		for s in G.party:
			rows.append(spirit_row(s))
		var c := await choose(rows, {"kind": "list", "title": "Your team", "rows": rows, "start": cur})
		if c < 0:
			return
		cur = c
		if c == 0:
			await say(["That's you. You fight beside your spirits.", "Your level matches your strongest spirit.",
				"You have " + str(G.flags.crests.size()) + " of 5 crests and " + str(shards_count()) + " of 5 ring shards."])
			continue
		summary = G.party[c - 1]
		card = null
		await wait_press(["a", "b", "start"])
		summary = null


func bag_items(in_battle: bool) -> Array:
	var list := []
	for k in D.items:
		if int(G.bag.get(k, 0)) > 0:
			if in_battle and D.items[k].get("offer", false):
				continue
			list.append({"kind": "item", "id": k, "row": item_row(k, "x" + str(G.bag[k]))})
	return list


func bag_view(in_battle: bool) -> String:
	var cur := 0
	while true:
		var list := bag_items(in_battle)
		if list.is_empty():
			await say("There's nothing in your bag you can use now." if in_battle else "Your bag is empty.")
			return ""
		var rows := []
		for l in list:
			rows.append(l.row)
		var c := await choose(rows, {"kind": "list", "title": "Bag", "rows": rows, "start": min(cur, list.size() - 1), "mon": not in_battle})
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
	var rows := []
	for s in G.party:
		var r := spirit_row(s)
		r.right = "Bond " + str(bond_level(s))
		rows.append(r)
	var c := await choose(rows, {"kind": "list", "title": "Share the " + it.name + " with", "rows": rows})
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
				labels.append(spirit_row(s))
		if targets.is_empty():
			await say("None of your spirits needs waking.")
			return false
	elif in_battle:
		targets = [B.party[B.me], "you"]
		labels = [spirit_row(B.party[B.me]), you_row()]
	else:
		for s in G.party:
			if s.hp > 0:
				targets.append(s)
				labels.append(spirit_row(s))
		targets.append("you")
		labels.append(you_row())
	var c := await choose(labels, {"kind": "list", "title": "Use the " + it.name + " on", "rows": labels})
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
			var r := {"t": slot.capitalize(), "sub": "Nothing on", "i": {"blade": "sword", "armor": "armor", "charm": "charm"}[slot], "c": {"blade": "red", "armor": "blue", "charm": "gold"}[slot]}
			if G.equip.has(slot):
				r = gear_row(G.equip[slot], slot.capitalize())
				r.erase("on")
			lines.append(r)
		if G.flags.get("smith_met", false):
			lines.append({"t": "Paired blades", "sub": "%d of %d forged. Seven are legends." % [blades.made().size(), blades.PAIRS.size() + blades.LEGENDS.size()], "i": "book", "c": "sky"})
		var c := await choose(lines, {"kind": "list", "title": "Gear", "rows": lines, "start": cur})
		if c < 0:
			return
		if c == D.slots.size():
			cur = c
			await blades.rack()
			continue
		cur = c
		var slot: String = D.slots[c]
		var ids := []
		var labels := []
		for g in G.gear:
			if GR(g).slot == slot and not (g in ids):
				ids.append(g)
				labels.append(gear_row(g))
		if ids.is_empty():
			await say("You have no " + slot.to_upper() + " gear yet. Town shops sell some.")
			continue
		if G.equip.has(slot):
			labels.append({"t": "Take it off", "i": "x", "c": "red"})
		var g := await choose(labels, {"kind": "list", "title": "Choose your " + slot, "rows": labels})
		if g < 0:
			continue
		if g == ids.size():
			G.equip.erase(slot)
			await say("You took off your " + slot.to_upper() + " gear.")
		else:
			G.equip[slot] = ids[g]
			await say(["You equipped the " + GR(ids[g]).name + ".", GR(ids[g]).about])


func options_menu() -> void:
	var m := {"kind": "options", "title": "Options", "items": [], "rows": [], "cols": 1, "cur": 0, "pick": -1, "step": 0, "set": -1,
		"cancel": true, "mon": false, "note": "", "scroll": 0.0, "born": frame, "look": -1}
	menus.append(m)
	var can_home := home_offered()
	while true:
		m.rows = [{"t": "Music", "i": "note", "c": "blue", "v": music_level}, {"t": "Sound", "i": "sound", "c": "gold", "v": sound_level},
			{"t": "Text speed", "i": "talk", "c": "red", "right": "Fast" if fast_text else "Normal"},
			{"t": "Picture", "i": "flame", "c": "wind", "right": ["Smooth", "Balanced", "Best"][ui.quality]},
			{"t": "Backup code", "i": "book", "c": "gold", "right": ">"}]
		if can_home: m.rows.append({"t": "Home screen", "i": "star", "c": "red", "right": ">"})
		if OS.has_feature("web") or OS.has_environment("KZ_WEB"): m.rows.append({"t": "Privacy", "i": "shield", "c": "sky", "right": ">"})
		m.rows.append({"t": "Done", "i": "check", "c": "sky"})
		var end: int = m.rows.size() - 1
		m.items = m.rows
		await tick
		var before: int = m.cur
		if is_pressed("up") and m.cur > 0:
			m.cur -= 1
		if is_pressed("down") and m.cur < end:
			m.cur += 1
		if m.cur != before:
			sfx("blip")
		var step := 0
		var tap := false
		if is_pressed("left"):
			step = -1
		elif is_pressed("right"):
			step = 1
		elif is_pressed("a") and m.cur < end:
			step = 1
			tap = true
		if m.pick >= 0:
			m.cur = m.pick
			m.pick = -1
			if m.set >= 0:
				if m.cur == 0: music_level = m.set
				else: sound_level = m.set
				m.set = -1
				snd.set_levels(music_level, sound_level)
				sfx("blip")
				_save_settings()
			elif m.cur == end:
				sfx("select")
				break
			else:
				step = 1
				tap = true
		if tap and m.cur >= 4:
			sfx("select")
			match m.rows[m.cur].t:
				"Backup code": await saves.menu()
				"Home screen": add_home()
				"Privacy": await privacy_menu()
			m.born = frame
			continue
		if step != 0 and m.cur < 4:
			if m.cur == 0:
				music_level = clampi(music_level + step, 0, 10) if not tap else (music_level + 1) % 11
			elif m.cur == 1:
				sound_level = clampi(sound_level + step, 0, 10) if not tap else (sound_level + 1) % 11
			elif m.cur == 2:
				fast_text = not fast_text
			elif m.cur == 3:
				ui.set_quality((ui.quality + step + 3) % 3)
			snd.set_levels(music_level, sound_level)
			sfx("blip")
			_save_settings()
		if is_pressed("b") or (is_pressed("a") and m.cur == end):
			sfx("select")
			break
	menus.erase(m)


# On a phone's browser the page can put the game on the home screen, or say how.
func home_offered() -> bool:
	if OS.has_environment("KZ_WEB"): return true      # for looking at it on a desk
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("typeof window.kzCanHome === 'function' && window.kzCanHome()", true))


func add_home() -> void:
	ui.main._page("kzHome")


# What the game sends, in plain words, and the switch for it.
func privacy_menu() -> void:
	var cur := 0
	while true:
		var on: bool = OS.has_feature("web") and bool(JavaScriptBridge.eval("typeof window.kzCounting === 'function' && window.kzCounting()", true))
		var c: int = await choose(["Count", "Note"], {"kind": "list", "title": "Privacy", "start": cur, "rows": [
			{"t": "Count my visits", "sub": "Adds one to a daily total. No name and no ID.", "i": "paw", "c": "red", "right": "On" if on else "Off"},
			{"t": "What the game sends", "sub": "And what stays on this device.", "i": "book", "c": "gold"}]})
		card = null
		if c < 0: return
		cur = c
		if c == 0: ui.main._page("kzCountSet", "false" if on else "true")
		else:
			await say(["Your journeys stay on this device. They are never sent anywhere.",
				"With counting on, the game adds one to a day's total when you first play, and again if you come back the next day or within a week.",
				"That tells Prisinisim how many new players return. It holds no name, no ID and nothing about you or your device.",
				"The totals are kept with a service called Supabase. Like any website, it sees the internet address you connect from.",
				"Switch counting off and nothing is sent at all."])


# ------------------------------------------------------------------ the spirit onsen
func onsen_menu(n: Dictionary) -> void:
	await say(n.name + ": Welcome to the SPIRIT ONSEN! Fallen spirits recover in our hot springs.")
	var cur := 0
	while true:
		set_text(["How can I help you?"])
		var c := await choose(["REST", "SPIRIT BOX", "TRAVEL", "LEAVE"], {"start": cur, "cols": 2, "rows": [{"t": "Rest", "i": "spring"}, {"t": "Spirit box", "i": "box"}, {"t": "Travel", "i": "map"}, {"t": "Leave", "i": "back"}]})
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
	var rows := []
	for s in list:
		rows.append(spirit_row(s))
	return await choose(rows, {"kind": "list", "title": title, "rows": rows})


func box_menu() -> void:
	while true:
		card = null
		set_text(["The spirit box: " + str(G.storage.size()) + " resting here."])
		var c := await choose(["Leave one here", "Take one along", "Done"])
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
	var rows := []
	for i in ids.size():
		rows.append({"t": nice(labels[i]), "i": "map", "c": ["red", "earth", "gold", "blue", "wind", "sky"][i % 6]})
	var c := await choose(labels, {"kind": "list", "title": "Where would you like to go?", "rows": rows})
	card = null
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
	return {"COMMON": 600, "RARE": 1600, "LEGEND": 4000}.get(GR(id).rarity, 600)


func shop_menu(n: Dictionary) -> void:
	show_mon = true
	await say(n.name + ": Welcome! Gear, medicine and offerings. I buy too.")
	var cur := 0
	while true:
		set_text(["What can I do for you?"])
		var c := await choose(["Buy", "Sell", "Leave"], {"start": cur, "cols": 3, "rows": [{"t": "Buy", "i": "bag"}, {"t": "Sell", "i": "coin"}, {"t": "Leave", "i": "back"}]})
		set_text(null)
		if c < 0 or c == 2:
			break
		cur = c
		if c == 0:
			await shop_buy(n.shop)
		else:
			await shop_sell()
		card = null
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
			var r: Dictionary = gear_row(id) if kind == "gear" else item_row(id)
			r.price = price_of(kind, id)
			r.dim = r.price > G.mon
			if kind == "gear" and id in G.gear:
				r.right = "Yours"
				r.erase("price")
			elif int(G.bag.get(id, 0)) > 0:
				r.have = int(G.bag[id])
			labels.append(r)
		var c := await choose(labels, {"kind": "list", "title": "Buy", "rows": labels, "start": cur, "mon": true})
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
				cl.append({"t": str(q), "price": q * price})
		if counts.is_empty():
			await say("You don't have enough MON.")
			continue
		set_text(["How many " + it.name + "?"])
		var q := await choose(cl, {"rows": cl, "cols": 3})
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
				var r := item_row(k)
				r.price = price_of("item", k) / 2
				r.have = int(G.bag[k])
				labels.append(r)
		for g in G.gear:
			if "+" in g:   # nobody could pay what a paired blade is worth
				continue
			list.append({"kind": "gear", "id": g})
			var gr := gear_row(g)
			gr.price = price_of("gear", g) / 2
			labels.append(gr)
		if list.is_empty():
			await say("You have nothing to sell.")
			return
		var c := await choose(labels, {"kind": "list", "title": "Sell", "rows": labels, "start": clampi(cur, 0, list.size() - 1), "mon": true})
		if c < 0:
			return
		cur = c
		var e: Dictionary = list[c]
		var value: int = price_of(e.kind, e.id) / 2
		if e.kind == "gear":
			var g := GR(e.id)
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
		m *= float(GR(G.equip[slot]).get(k, 1))
	return m


# ------------------------------------------------------------------ battle
func stage_mul(s: int) -> float:
	return (2.0 + s) / 2.0 if s >= 0 else 2.0 / (2.0 - s)


func base_damage(lv: int, atk: float, power: int, def: float) -> float:
	return float(floor(floor((floor(2 * lv / 5.0) + 2) * power * atk / def) / 50.0) + 2)


func battle_intro() -> void:
	sfx("encounter")
	bgm(B.song)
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
		"calm": false, "team": team, "foe_i": 0, "song": opts.get("song", "boss" if kind == "boss" else "battle"), "name": opts.get("name", ""), "trainer": opts.get("trainer", false),
		"foe_stage": {"atk": 0, "def": 0}, "me_stage": {"atk": 0, "def": 0},
		"foe_x": 170.0, "me_x": -50.0, "sam_x": -40.0, "show_foe": true, "show_me": false, "show_sam": false,
		"hud_foe": false, "hud_me": false, "foe_hp": float(opts.enemy.hp), "me_hp": float(G.party[first].hp),
		"sam_hp": float(G.sam.hp), "bond": 0, "bond_show": 0.0, "bond_told": false,
		"aim": "spirit", "show_aim": false, "turn": 0,
		"last_row": 1, "last_move": 0, "last_stance": 0, "fx": null, "me_act": "", "sam_act": "", "foe_act": "", "sam_guard": false, "area": "", "foe_blink": false, "me_blink": false, "sam_blink": false,
		"focus": 0.0, "glow": 0.0, "tale_col": null, "burst": false, "lure": false,
		"shake": 0, "foe_lunge": 0, "me_lunge": 0, "sam_lunge": 0, "foe_sink": 0, "me_sink": 0,
	}
	blades.ready_fight()
	for t in team:
		G.flags.seen[t.id] = true
	B.area = "shrine" if kind == "boss" else str(G.get("area", D.start_area))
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
	var sky: String = weather.kind(B.area)
	if sky != "clear" and kind != "intro" and not G.flags.get("told_" + sky, false):
		G.flags["told_" + sky] = true
		await say("It's raining! Water techniques hit harder, and fire is weaker." if sky == "rain" else "Mist hangs in the air. Water techniques hit a little harder.")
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
	if result == "win":
		await tales.after_battle()
	for i in 16:
		fade = (i + 1) / 16.0
		await tick
	B = null
	saves.due = true
	mode = "world" if prev_mode == "battle" else prev_mode
	if not world.is_empty() and kind != "intro":
		bgm(region_music())
	else:
		bgm("calm")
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
	if B.lure:   # a trickster has its eye
		B.aim = "you"
		B.lure = false


func aim_line() -> String:
	return "It's eyeing YOU!" if B.aim == "you" else "It's eyeing " + name_of(B.party[B.me]) + "!"


func add_bond(n: float) -> void:
	B.bond = min(100, B.bond + int(round(n * gear_mul("bond"))))
	while B.bond_show < B.bond:
		B.bond_show = minf(float(B.bond), B.bond_show + 2.0)
		await tick


# One screen for the whole turn: your own stance, your spirit's techniques, and the
# Kizuna Strike when the bond is full. Tapping a technique starts the turn.
func choose_action() -> Dictionary:
	var ST := ["strike", "guard", "counter"]
	while true:
		var me: Dictionary = B.party[B.me]
		B.show_aim = true
		var full: bool = B.bond >= 100
		var m := {"kind": "battle", "moves": me.moves, "stance": B.last_stance, "row": 1, "cur": min(B.last_move, me.moves.size() - 1), "tap": [],
			"full": full, "born": frame, "note": nice(aim_line()), "cancel": false, "title": "", "mon": false}
		if full:
			m.row = 2
			m.cur = 0
		menus.append(m)
		var go := []
		while go.is_empty():
			await tick
			if menus[-1] != m:
				continue
			var n: int = [3, me.moves.size(), 1 if full else 0, 3][m.row]
			var b0 := [m.row, m.cur, m.stance]
			var last: int = min(B.last_move, me.moves.size() - 1)
			match m.row:
				0, 1:   # the two columns: up and down inside one, left and right between them
					if is_pressed("up"):
						if m.cur > 0: m.cur -= 1
						else:
							m.row = 3
							m.cur = 0
					elif is_pressed("down"):
						if m.cur < n - 1: m.cur += 1
						elif full:
							m.row = 2
							m.cur = 0
					elif is_pressed("left") and m.row == 1:
						m.row = 0
						m.cur = m.stance
						b0[0] = 0
					elif is_pressed("right") and m.row == 0:
						m.row = 1
						m.cur = last
				2:
					if is_pressed("up") or is_pressed("right"):
						m.row = 1
						m.cur = me.moves.size() - 1
					elif is_pressed("left"):
						m.row = 0
						m.cur = m.stance
				3:
					if is_pressed("left") and m.cur > 0: m.cur -= 1
					elif is_pressed("right") and m.cur < 2: m.cur += 1
					elif is_pressed("down"):
						m.row = 1
						m.cur = 0
			if m.row == 0 and b0[0] == 0:
				m.stance = m.cur
			if is_pressed("select"):
				m.stance = (m.stance + 1) % 3
				if m.row == 0:
					m.cur = m.stance
			for i in me.moves.size():
				if is_pressed("k%d" % (i + 1)):
					go = ["move", i]
			if is_pressed("a"):
				match m.row:
					0:
						m.stance = m.cur
						m.row = 1
						m.cur = last
					1: go = ["move", m.cur]
					2: go = ["kizuna"]
					3: go = [["team"], ["bag"], ["run"]][m.cur]
			if not m.tap.is_empty():
				if m.tap[0] == "stance":
					m.stance = m.tap[1]
					if m.row == 0:
						m.cur = m.stance
				else:
					go = m.tap
				m.tap = []
			if b0 != [m.row, m.cur, m.stance]:
				sfx("blip")
			B.last_stance = m.stance
		sfx("select")
		menus.erase(m)
		match go[0]:
			"kizuna":
				return {"type": "move", "move": "kizuna", "stance": ""}
			"move":
				B.last_move = go[1]
				return {"type": "move", "move": me.moves[go[1]], "stance": ST[m.stance]}
			"team":
				var idx := await choose_team(false)
				card = null
				if idx >= 0:
					return {"type": "switch", "idx": idx}
			"bag":
				var item := await bag_view(true)
				if item != "":
					return {"type": "item", "item": item}
				card = null
			"run":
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
		for i in B.party.size():
			var r := spirit_row(B.party[i])
			if i == B.me and B.party[i].hp > 0:
				r.right = "Fighting"
			lines.append(r)
		var c := await choose(lines, {"kind": "list", "title": "Who fights next?", "rows": lines, "cancel": not forced, "start": start})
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
	B[side + "_act"] = "strike"
	await wait(5)
	for i in [2, 4, 6, 8, 8, 7, 5, 3, 1, 0]:
		B[key] = i * dirv
		await tick


# The attack crosses the field: ui and battle3d draw it from B.fx.
func cast(id: String, ring: String, from: String, to: String) -> void:
	B[from + "_act"] = "strike" if id == "kizuna" else "cast"
	await wait(14)
	B.fx = {"id": id, "ring": ring, "from": from, "to": to, "start": frame, "len": 26 if id != "kizuna" else 34}
	sfx("whoosh")
	await wait(B.fx.len)
	B.fx = null
	lands_as = "blade" if id == "kizuna" else ("ink" if id.begins_with("blight") else ring)


var lands_as := "hit"      # what the next blow sounds like: a blade, or the element of the technique

func blink(key: String, big: bool) -> void:
	B[key] = true
	B[key.trim_suffix("_blink") + "_act"] = "hurt"
	if big:
		B.shake = 20
	sfx(lands_as)
	lands_as = "hit"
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
	B[side + "_act"] = "cast"
	B.fx = {"id": "up" if delta > 0 else "down", "ring": mv.ring, "from": "me" if mine else "foe", "to": "me" if mine else "foe", "start": frame, "len": 40}
	sfx("select")
	await wait(40)
	B.fx = null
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
	if kizuna and blades.mate() != "":
		await blades.legend_strike()
		return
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
		B.sam_act = "strike"
		await cast("kizuna", mv.ring, "sam", "foe")
	elif move_id == "headbutt" or move_id == "moon_dash" or move_id == "blight_fang":
		await lunge("me")
	else:
		await cast(move_id, mv.ring, "me", "foe")
	# Sky techniques ignore the attacker's own stat drops.
	var atk_stage: int = max(0, B.me_stage.atk) if mv.ring == "sky" else B.me_stage.atk
	var dmg := base_damage(me.lv, stat_of(me, "atk") * stage_mul(atk_stage), int(mv.power), stat_of(B.enemy, "def") * stage_mul(B.foe_stage.def))
	if mv.ring == SP(me.id).ring:
		dmg *= 1.5
	var mult := float(D.chart.get(mv.ring, {}).get(SP(B.enemy.id).ring, 1))
	dmg *= mult * weather.force(mv.ring, B.area)
	if kizuna:
		dmg *= 1.3
	dmg *= 0.85 + randf() * 0.15
	await hit_foe(max(1, int(floor(dmg))), mult > 1 or kizuna)
	if mult > 1:
		await say("It's very strong!")
	elif mult < 1:
		await say("It's not very strong...")
	match mv.get("tale", ""):
		"tale_guardian":
			B.fx = {"id": "up", "ring": mv.ring, "from": "me", "to": "sam", "start": frame, "len": 30}
			sfx("heal")
			await wait(30)
			B.fx = null
			me.hp = mini(max_hp(me), int(me.hp) + max_hp(me) / 5)
			G.sam.hp = mini(sam_max(), int(G.sam.hp) + sam_max() / 5)
			await animate_hp("me")
			await animate_hp("sam")
			await say("Its warmth mends you both.")
		"tale_trickster":
			if B.enemy.hp > 0:
				B.lure = true
				await say(foe_label() + " is dizzy. It will come for YOU next!")
	if not kizuna:
		await add_bond(20)


func sam_strike() -> void:
	if B.enemy.hp <= 0:
		return
	await say("You slash with " + (blades.name_of(blades.worn()) if blades.worn() != "" else "your blade") + "!")
	await lunge("sam")
	lands_as = "blade"
	var cut: Dictionary = blades.cut()
	var dmg: float = strike_power() * (0.9 + randf() * 0.2) * cut.m
	await hit_foe(max(1, int(round(dmg))), cut.big)
	await blades.after_cut(dmg)
	await add_bond(blades.strike_bond(15))
	var me: Dictionary = B.party[B.me]
	if B.enemy.hp <= 0:
		tales.finished()
	elif tales.form(me) == "wildfire" and randf() < 0.35:
		await say(name_of(me) + " blazes in beside your blade!")
		await lunge("me")
		var again := base_damage(me.lv, stat_of(me, "atk"), 35, stat_of(B.enemy, "def") * stage_mul(B.foe_stage.def))
		await hit_foe(max(1, int(again)), true)
		if B.enemy.hp <= 0:
			tales.finished()


func enemy_move() -> String:
	var ms: Array = B.enemy.moves
	return ms[randi() % ms.size()]


func foe_attack(stance: String) -> void:
	var mid := enemy_move()
	var mv: Dictionary = D.moves[mid]
	var e: Dictionary = B.enemy
	var me: Dictionary = B.party[B.me]
	if await blades.foe_stopped():
		return
	await say(foe_label() + " used " + mv.name + "!")
	if randf() * 100.0 >= float(mv.acc):
		await say("The attack missed!")
		return
	if int(mv.power) == 0:
		await status_move(mv, "foe")
		return
	if await blades.foe_misses():
		return
	var lured := false
	if stance == "counter" and B.aim == "spirit" and tales.form(me) == "trickster" and randf() < 0.5:
		lured = true
		B.aim = "you"
		B.me_act = "cheer"
		await say(name_of(me) + " skips aside and lures the blow to your blade!")
	elif B.aim == "you" and not stance in ["guard", "counter"] and tales.form(me) == "guardian" and B.kind != "intro" and randf() < 0.35:
		B.aim = "spirit"
		stance = "leap"
		B.me_lunge = 5
		await say(name_of(me) + " leaps in front of you!")
	if mid in ["headbutt", "moon_dash", "blight_fang"]:
		await lunge("foe")
	else:
		await cast(mid, mv.ring, "foe", "sam" if B.aim == "you" else "me")
	var atk := stat_of(e, "atk") * stage_mul(B.foe_stage.atk)
	var rnd := 0.85 + randf() * 0.15
	if B.aim == "you":
		var dmg: float = base_damage(e.lv, atk, int(mv.power), sam_def()) * rnd / gear_mul("guard") * weather.force(mv.ring, B.area)
		if stance == "counter":
			await say("You read the attack and counter!")
			await lunge("sam")
			lands_as = "blade"
			await hit_foe(max(1, int(round(dmg * 0.6 + strike_power() * 1.5) * blades.counter_mul())), true)
			tales.countered(lured)
			await add_bond(25)
			return
		if stance == "guard":
			dmg *= blades.guard_mul()
		var dmg_i: int = max(1, int(floor(dmg)))
		var least := 1 if B.kind == "intro" or (dmg_i >= G.sam.hp and blades.hold_on()) else 0
		G.sam.hp = max(least, G.sam.hp - dmg_i)
		await blink("sam_blink", false)
		await animate_hp("sam")
		if stance == "guard":
			await blades.guarded()
			await say("Your guard softened the blow.")
			await add_bond(10)
		return
	var dd := stat_of(me, "def") * stage_mul(B.me_stage.def)
	var d2 := base_damage(e.lv, atk, int(mv.power), dd)
	if mv.ring == SP(e.id).ring:
		d2 *= 1.5
	var mult := float(D.chart.get(mv.ring, {}).get(SP(me.id).ring, 1))
	d2 *= mult * rnd * weather.force(mv.ring, B.area)
	if stance == "guard" or stance == "leap":
		d2 *= blades.guard_mul() if stance == "guard" else 0.5
	var di: int = max(1, int(floor(d2)))
	me.hp = max(1 if B.kind == "intro" else 0, me.hp - di)
	await blink("me_blink", mult > 1)
	B.me_lunge = 0
	await animate_hp("me")
	if mult > 1:
		await say("It's very strong!")
	elif mult < 1:
		await say("It's not very strong...")
	if stance == "guard":
		await blades.guarded()
		await say("You shielded " + name_of(me) + ".")
		tales.shielded()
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
	if me.hp <= 0 and await blades.rise():
		return ""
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
		card = null
		await send_out(idx, false)
		return "fainted"
	return ""


func next_foe() -> void:
	B.foe_i += 1
	B.enemy = B.team[B.foe_i]
	B.foe_stage = {"atk": 0, "def": 0}
	blades.new_foe()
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
			"It's eyeing YOU. Choose COUNTER, then pick a technique to hit back."])
	elif B.turn == 2:
		await say(["Now it's eyeing KOHAKU.", "Choose STRIKE, and your blade attacks after KOHAKU."])


func battle_turns() -> String:
	while true:
		B.turn += 1
		pick_aim()
		B.show_aim = true
		await intro_hint()
		if B.bond >= 100 and not B.bond_told:
			B.bond_told = true
			await say(["Your BOND is full!", blades.strike_name().to_upper() + " is ready!"])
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
			var used := await use_item(act.item, true)
			card = null
			if not used:
				B.turn -= 1
				continue
			await foe_attack("")
			r = await after_hit()
		else:
			B.show_aim = false
			tales.chose(act.stance)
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
		await blades.turn_end()
		r = await after_hit()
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
		labels.append(item_row(k, "x" + str(G.bag[k])))
	labels.append({"t": "Leave it be", "i": "back", "c": "earth"})
	var c := await choose(labels, {"kind": "list", "title": "Offer it something?", "rows": labels})
	card = null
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


func move_row(id: String) -> Dictionary:
	var mv: Dictionary = D.moves[id]
	return {"t": nice(mv.name), "ring": mv.ring, "i": move_icon(id), "c": mv.ring, "right": "Power " + str(mv.power) if int(mv.power) > 0 else "Skill"}


# How a technique's ring does against a spirit: 1 strong, -1 weak, 0 neither.
func versus(ring: String, foe: String) -> int:
	var k := float(D.chart.get(ring, {}).get(SP(foe).ring, 1))
	return 1 if k > 1.0 else (-1 if k < 1.0 else 0)


func move_icon(id: String) -> String:
	return {"headbutt": "head", "foxfire": "flame", "glare": "focus", "focus": "focus", "harden": "shield", "starfall": "star", "moss_slam": "head", "blight_fang": "star", "kite_dive": "wind"}.get(id, "shield" if id.begins_with("guardian_") else ("focus" if id.begins_with("trickster_") else ring_icon(D.moves[id].ring)))


static func ring_icon(r: String) -> String:
	return {"fire": "flame", "water": "drop", "wind": "wind", "earth": "rock", "sky": "moon"}.get(r, "star")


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
			names.append(move_row(m))
		var c := await choose(names, {"kind": "list", "title": "Forget which technique?", "rows": names})
		card = null
		if c >= 0:
			var old: String = D.moves[s.moves[c]].name
			s.moves[c] = mid
			await say(name_of(s) + " forgot " + old + " and learned " + mv.name + "!")
			return
	await say(name_of(s) + " did not learn " + mv.name + ".")


# ------------------------------------------------------------------ title and intro
func title_screen() -> String:
	bgm("title")
	mode = "title"
	for i in 20:
		fade = 1.0 - (i + 1) / 20.0
		await tick
	fade = 0.0
	TITLE.items = []
	await wait_press(["a", "b", "start"])
	sfx("select")
	while true:
		var rows := [{"t": "New game", "i": "star", "c": "gold"}, {"t": "Options", "i": "cog", "c": "blue"}]
		if has_save():
			rows.push_front({"t": "Continue", "i": "paw", "c": "red"})
		TITLE.items = rows
		TITLE.home = home_offered()
		var c := await choose(rows, {"kind": "title", "rows": rows, "cancel": false})
		var pick: String = rows[c].t
		if pick == "Options":
			await options_menu()
			continue
		if pick == "Continue":
			var on: int = await saves.pick("Which journey?")
			if on < 0: continue
			saves.slot = on
		if pick == "New game" and has_save():
			var room: int = await saves.room()
			if room < 0: continue
			await say("Start with the calm day before, or with the night itself?", true)
			var from: int = await choose(["The day before", "The night itself"], {"rows": [{"t": "The day before", "i": "sun"}, {"t": "The night itself", "i": "moon"}], "cols": 2})
			tb = null
			if from < 0: continue
			skip_calm = from == 1
			saves.slot = room
		elif pick == "New game": saves.slot = 0
		for i in 16:
			fade = (i + 1) / 16.0
			await tick
		TITLE.items = []
		return "CONTINUE" if pick == "Continue" else "NEW GAME"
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
	add_spirit(make_spirit(D.partner, int(D.partner_level)))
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
		"HANA: Share them with KOHAKU when you rest. Open your BAG and pick one.", "HANA: Nothing makes friends faster than eating together."])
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


# A save can stand where a new road sign is now: step to the nearest open square.
func _find_feet() -> void:
	if walkable(player.x, player.y):
		return
	for r in range(1, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) == r and walkable(player.x + dx, player.y + dy):
					player.x += dx
					player.y += dy
					return


func main_loop() -> void:
	await wait(10)
	fade = 1.0
	if has_save(): _wear(peek_look())
	while true:
		var choice := await title_screen()
		if not (choice == "CONTINUE" and load_game()):
			if not has_save(): ui.main._page("kzBegan")
			new_game()
			_wear(Hero.first())
			await maker.open(true)
			if not skip_calm:
				await calm.play()
				new_game()
			skip_calm = false
			await later.wait()
			G.flags.cord = true
			G.flags.told_look = true
			setup_world()
			await intro()
			save_game()
		else:
			await later.wait()
			_wear(G.look)
			await ui.main.mirror.take()
			setup_world()
			_find_feet()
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
		if not G.flags.has("told_look"):   # a journey begun before you could choose
			G.flags.told_look = true
			await say(["New: you can now choose how you look, from your hair to your sash.", "Open the menu and pick Your look, whenever you like."])
		await world_loop()
