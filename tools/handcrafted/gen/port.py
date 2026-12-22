"""Turns the original game.gd into the new one: same rules and story, new menus, no pixel drawing."""
import re,os
R=os.path.expanduser('~/w/k2/'); s=open(R+'old/game.gd').read()
def cut(a,b,new=''):
    global s
    i=s.index(a); j=s.index(b,i+1); s=s[:i]+new+s[j:]
def sub(a,b,n=1):
    global s
    assert s.count(a)>=1,a; 
    if n==1: assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
def func(name,new):
    """swap one whole function"""
    global s
    m=re.search(r'^(static )?func '+re.escape(name)+r'\(.*?(?=^(?:static )?func |^# ---|^const |^var |\Z|^# [A-Z])',s,re.S|re.M); assert m,name
    s=s[:m.start()]+new.strip('\n')+'\n\n\n'+s[m.end():]
sub('# The game itself, drawn on a 160x144 screen. Logic runs as coroutines\n# that wait on the 60 per second "tick" signal.\nextends Node2D','# The rules and the story. Everything runs as coroutines that wait on the\n# 60 per second "tick" signal; world3d.gd, battle3d.gd and ui.gd show it.\nextends Node')
cut('const TEX_TILES','const SAVE_PATH')
cut('const INK','const RING_COLORS'); 
s=re.sub(r'const RING_COLORS := \{.*?\n\}\n',"const RING_COLORS := {\n\t\"fire\": Color8(238, 92, 56), \"water\": Color8(72, 146, 232), \"wind\": Color8(64, 190, 156),\n\t\"earth\": Color8(196, 140, 84), \"sky\": Color8(160, 120, 232),\n}\n",s,flags=re.S)
sub('var GFX := {}          # tile gfx name -> sheet index\nvar cell_gfx := []     # precomputed sheet index for every map cell (-1 = dynamic)\n','')
sub('var tb = null          # text box {lines, chars, arrow}','var tb = null          # text box {name, text, chars, arrow, ask}\nvar card = null        # the last full menu card, kept on screen while you read a message about it')
sub('var w3d = null\nvar w3d_scale := 2.0\n','var w3d = null\nvar ui = null\nvar goal := []         # where a click or tap told you to walk: directions still to take\nvar goal_act := ""     # the way to face when you get there, to talk or look\nvar running := false\nvar pal_happy := -999  # when you last called your spirit\nvar party_wave := 0\n')
sub('var glow = null','var glow = null        # a burst of light over a cell {cx, cy, start, col}')
sub('\tfor i in D.tile_gfx.size():\n\t\tGFX[D.tile_gfx[i]] = i\n','')
sub('''	if pressed.has("select") and (mode == "world" or mode == "title"):
		fast_text = not fast_text
		toast = {"text": "TEXT FAST" if fast_text else "TEXT NORMAL", "until": frame + 90}
		_save_settings()
	tick.emit()
	queue_redraw()
''','	tick.emit()\n')
cut('# ------------------------------------------------------------------ text helpers','# ------------------------------------------------------------------ spirits',r'''# ------------------------------------------------------------------ text helpers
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
		"ring": SP(sp.id).ring, "dim": sp.hp <= 0}


func you_row() -> Dictionary:
	return {"who": "player", "t": "You", "lv": sam_lv(), "hp": int(G.sam.hp), "max": sam_max()}


func item_row(id: String, right := "") -> Dictionary:
	return {"item": id, "t": nice(D.items[id].name), "sub": nice(D.items[id].about), "right": right}


func gear_row(id: String, right := "") -> Dictionary:
	var gr: Dictionary = D.gear[id]
	return {"item": id, "t": nice(gr.name), "sub": nice(gr.about), "right": right, "rare": gr.rarity,
		"on": G.equip.get(gr.slot, "") == id}


''')
sub('\t_build_cell_gfx()\n','',2)
cut('func _build_cell_gfx','func npc(id')
cut('# ------------------------------------------------------------------ drawing helpers','# ------------------------------------------------------------------ world logic')
# ---- walking: the stick, the keys, or a click on the ground
sub('''		if is_pressed("a"):
			await interact()
			continue
		var dir := ""
		for d in ["up", "down", "left", "right"]:
			if held.get(d, false):
				dir = d
				break
		if dir == "":
''','''		if is_pressed("a"):
			goal = []
			await interact()
			continue
		var dir := ""
		for d in ["up", "down", "left", "right"]:
			if held.get(d, false):
				dir = d
				break
		var led := false
		if dir != "":
			goal = []
			goal_act = ""
		elif not goal.is_empty():
			dir = goal[0]
			led = true
			player.turn_wait = 0
		elif goal_act != "":
			player.facing = goal_act
			goal_act = ""
			await wait(4)
			await interact()
			continue
		if dir == "":
''')
sub('''			player.turn_wait = 0 if frame - player.last_move <= 2 else 6''','''			player.turn_wait = 0 if frame - player.last_move <= 2 or led else 6''')
sub('''		if not walkable(tx, ty):
			var door''','''		if led:
			goal.pop_front()
		if not walkable(tx, ty):
			goal = []
			var door''')
sub('await walk(dv.x, dv.y, 2 if held.get("b", false) else 1)\n\t\tawait after_step()','await walk(dv.x, dv.y, 2 if held.get("b", false) or running else 1)\n\t\tawait after_step()')
sub('# ------------------------------------------------------------------ places and flags','''# A click or tap on the ground: find the way there, around whatever is in between.
# If something you can talk to or look at is there, stop next to it and do that.
func walk_to(cx: int, cy: int) -> bool:
	if mode != "world" or busy or tb != null or not menus.is_empty():
		return false
	var here := Vector2i(player.x + signi(player.ox), player.y + signi(player.oy))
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
	if not found:
		if near > 3.0:
			return false
		end = best
		act = false
	var steps := []
	var c := end
	while c != here:
		var p: Vector2i = from[c]
		steps.push_front(DIRS.find_key(c - p))
		c = p
	goal = steps
	goal_act = ""
	if act:
		var last: String = DIRS.find_key(to - end)
		if door_at(cx, cy) != null or (n != null and n.get("roam", false)):
			goal.append(last)
		elif n != null or interesting(cx, cy):
			goal_act = last
	return not goal.is_empty() or goal_act != ""


func interesting(x: int, y: int) -> bool:
	var key := "%d,%d" % [x, y]
	if npc_at(x, y) != null or world.def.get("signs", {}).has(key) or world.def.get("doors", {}).has(key):
		return true
	return D.tiles[tile_at(x, y)] in ["shrine", "chest", "bramble", "boulder", "mist", "deepwater", "lantern", "pool", "shelf", "scroll", "counter"]


# What pressing the action button would do right now, for the button and the hint over it.
func action_name() -> String:
	if world.is_empty() or player.is_empty():
		return ""
	var dv: Vector2i = DIRS[player.facing]
	var fx: int = player.x + dv.x
	var fy: int = player.y + dv.y
	var n = npc_at(fx, fy)
	var t: String = D.tiles[tile_at(fx, fy)]
	if n == null and t == "counter":
		n = npc_at(fx + dv.x, fy + dv.y)
	if n != null:
		return "Battle" if n.get("roam", false) or n.id.begins_with("g_") else "Talk"
	var key := "%d,%d" % [fx, fy]
	if world.def.get("signs", {}).has(key):
		return "Read"
	if world.def.get("doors", {}).has(key):
		return "Enter" if world.def.doors[key] is Dictionary else "Knock"
	return {"shrine": "Pray", "chest": "Open", "bramble": "Look", "boulder": "Look", "mist": "Look", "deepwater": "Look",
		"lantern": "Look", "scroll": "Read", "shelf": "Look", "pool": "Look"}.get(t, "")


# The line under the place's name: what the story asks of you next.
func objective() -> String:
	var f: Dictionary = G.flags
	if not f.intro_done:
		return "The shrine is on fire!"
	if f.story_done:
		return "Befriend the calmed spirits"
	if not f.kaito_beaten:
		return "Follow Kaito north to the isle"
	if shards_count() >= 5:
		return "Take the shards to the Shrine Isle"
	var road := ["tsurugi", "hotaru", "kawase", "fuuga", "tenku"]
	for t in road:
		if not f.crests.has(t):
			return "Win the crest of " + t.capitalize()
	return "Find the five ring shards"


# ------------------------------------------------------------------ places and flags''')
sub('\tvar gp := cell_pos(fx, fy)\n\tglow = {"x": gp.x, "y": gp.y, "start": frame, "col": RING_COLORS[ring]}','\tglow = {"cx": fx, "cy": fy, "start": frame, "col": RING_COLORS[ring]}')
sub('\tvar gp := cell_pos(x, y)\n\tglow = {"x": gp.x, "y": gp.y, "start": frame}','\tglow = {"cx": x, "cy": y, "start": frame, "col": Color(1.0, 0.84, 0.42)}')
# ---- menus
cut('func team_line','func bag_items',r'''func pause_menu() -> void:
	var cur := 0
	goal = []
	while true:
		var c := await choose(["TEAM", "BAG", "GEAR", "SAVE", "OPTIONS", "EXIT"], {"kind": "pause", "start": cur, "title": "Menu", "mon": true, "rows": [
			{"t": "Team", "i": "team", "c": "red"}, {"t": "Bag", "i": "bag", "c": "gold"}, {"t": "Gear", "i": "armor", "c": "blue"},
			{"t": "Save", "i": "book", "c": "wind"}, {"t": "Options", "i": "cog", "c": "sky"}, {"t": "Back to the road", "i": "back", "c": "earth"}]})
		if c < 0 or c == 5:
			break
		cur = c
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
		card = null
	card = null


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


''')
sub('"label": pad(D.items[k].name, 11) + " x" + str(G.bag[k])','"row": item_row(k, "x" + str(G.bag[k]))')
sub('''		var labels := []
		for l in list:
			labels.append(l.label)
		var c := await choose(labels, {"x": 34, "y": 0, "w": 126, "start": min(cur, list.size() - 1)})''','''		var rows := []
		for l in list:
			rows.append(l.row)
		var c := await choose(rows, {"kind": "list", "title": "Bag", "rows": rows, "start": min(cur, list.size() - 1), "mon": not in_battle})''')
sub('''	var labels := []
	for s in G.party:
		labels.append(pad(name_of(s), 10) + " BOND " + str(bond_level(s)))
	set_text(["Share the " + it.name + " with?"])
	var c := await choose(labels, {"x": 34, "y": 0, "w": 126})
	set_text(null)''','''	var rows := []
	for s in G.party:
		var r := spirit_row(s)
		r.right = "Bond " + str(bond_level(s))
		rows.append(r)
	var c := await choose(rows, {"kind": "list", "title": "Share the " + it.name + " with", "rows": rows})''')
sub('''				labels.append(team_line(s))
		if targets''','''				labels.append(spirit_row(s))
		if targets''')
sub('labels = [name_of(B.party[B.me]), "YOU"]','labels = [spirit_row(B.party[B.me]), you_row()]')
sub('''				labels.append(team_line(s))
		targets.append("you")
		labels.append(pad("YOU", 10) + "   " + pad_l(G.sam.hp, 3) + "/" + pad_l(sam_max(), 3))
	var c := await choose(labels, {"x": 0 if not in_battle else 70, "y": 0 if not in_battle else 50, "w": W if not in_battle else 90})''','''				labels.append(spirit_row(s))
		targets.append("you")
		labels.append(you_row())
	var c := await choose(labels, {"kind": "list", "title": "Use the " + it.name + " on", "rows": labels})''')
sub('''		var lines := []
		for slot in D.slots:
			lines.append(pad(slot.to_upper(), 6) + " " + (D.gear[G.equip[slot]].name if G.equip.has(slot) else "-"))
		var c := await choose(lines, {"x": 0, "y": 0, "w": W, "start": cur})''','''		var lines := []
		for slot in D.slots:
			var r := {"t": slot.capitalize(), "sub": "Nothing on", "i": {"blade": "sword", "armor": "armor", "charm": "charm"}[slot], "c": {"blade": "red", "armor": "blue", "charm": "gold"}[slot]}
			if G.equip.has(slot):
				r = gear_row(G.equip[slot], slot.capitalize())
				r.erase("on")
			lines.append(r)
		var c := await choose(lines, {"kind": "list", "title": "Gear", "rows": lines, "start": cur})''')
sub('labels.append(D.gear[g].name + (" (ON)" if G.equip.get(slot, "") == g else ""))','labels.append(gear_row(g))')
sub('''		labels.append("TAKE OFF")
		var g := await choose(labels, {"x": 10, "y": 20, "w": 150})''','''		if G.equip.has(slot):
			labels.append({"t": "Take it off", "i": "x", "c": "red"})
		var g := await choose(labels, {"kind": "list", "title": "Choose your " + slot, "rows": labels})''')
func('options_menu','''
func options_menu() -> void:
	var m := {"kind": "options", "title": "Options", "items": [], "rows": [], "cols": 1, "cur": 0, "pick": -1, "step": 0, "set": -1,
		"cancel": true, "mon": false, "note": "", "scroll": 0.0, "born": frame, "look": -1}
	menus.append(m)
	while true:
		m.rows = [{"t": "Music", "i": "note", "c": "blue", "v": music_level}, {"t": "Sound", "i": "sound", "c": "gold", "v": sound_level},
			{"t": "Text speed", "i": "talk", "c": "red", "right": "Fast" if fast_text else "Normal"},
			{"t": "Picture", "i": "flame", "c": "wind", "right": ["Smooth", "Balanced", "Best"][ui.quality]}, {"t": "Done", "i": "check", "c": "sky"}]
		m.items = m.rows
		await tick
		var before: int = m.cur
		if is_pressed("up") and m.cur > 0:
			m.cur -= 1
		if is_pressed("down") and m.cur < 4:
			m.cur += 1
		if m.cur != before:
			sfx("blip")
		var step := 0
		var tap := false
		if is_pressed("left"):
			step = -1
		elif is_pressed("right"):
			step = 1
		elif is_pressed("a") and m.cur < 4:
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
			elif m.cur == 4:
				sfx("select")
				break
			else:
				step = 1
				tap = true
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
		if is_pressed("b") or (is_pressed("a") and m.cur == 4):
			sfx("select")
			break
	menus.erase(m)
''')
sub('JSON.stringify({"fast_text": fast_text, "music": music_level, "sound": sound_level})','JSON.stringify({"fast_text": fast_text, "music": music_level, "sound": sound_level, "picture": picture})')
sub('			sound_level = int(p.get("sound", 7))\n','			sound_level = int(p.get("sound", 7))\n			picture = int(p.get("picture", -1))\n')
sub('var sound_level := 7\n','var sound_level := 7\nvar picture := -1      # picture quality you picked, or -1 to let the game choose\n')
sub('var show_mon := false  # the MON box in the corner, in menus and shops\n','var show_mon := false  # your money in the corner, in shops\n')
sub('choose(["REST", "SPIRIT BOX", "TRAVEL", "LEAVE"], {"x": 76, "y": 30, "w": 84, "start": cur})','choose(["REST", "SPIRIT BOX", "TRAVEL", "LEAVE"], {"start": cur, "cols": 2, "rows": [{"t": "Rest", "i": "spring"}, {"t": "Spirit box", "i": "box"}, {"t": "Travel", "i": "map"}, {"t": "Leave", "i": "back"}]})')
func('pick_spirit','''
func pick_spirit(list: Array, title: String) -> int:
	var rows := []
	for s in list:
		rows.append(spirit_row(s))
	return await choose(rows, {"kind": "list", "title": title, "rows": rows})
''')
sub('set_text(["SPIRIT BOX: " + str(G.storage.size()) + " resting here."])','card = null\n\t\tset_text(["The spirit box: " + str(G.storage.size()) + " resting here."])')
sub('choose(["LEAVE ONE", "TAKE ONE", "DONE"], {"x": 70, "y": 30, "w": 90})','choose(["Leave one here", "Take one along", "Done"])')
sub('''	set_text(["Where would you like to go?"])
	var c := await choose(labels, {"x": 40, "y": 0, "w": 120})
	set_text(null)''','''	var rows := []
	for i in ids.size():
		rows.append({"t": nice(labels[i]), "i": "map", "c": ["red", "earth", "gold", "blue", "wind", "sky"][i % 6]})
	var c := await choose(labels, {"kind": "list", "title": "Where would you like to go?", "rows": rows})
	card = null''')
sub('choose(["BUY", "SELL", "LEAVE"], {"x": 96, "y": 30, "w": 64, "start": cur})','choose(["Buy", "Sell", "Leave"], {"start": cur, "cols": 3, "rows": [{"t": "Buy", "i": "bag"}, {"t": "Sell", "i": "coin"}, {"t": "Leave", "i": "back"}]})')
sub('			await shop_sell()\n	show_mon = false','			await shop_sell()\n		card = null\n	show_mon = false')
sub('''			var nm: String = D.gear[id].name if kind == "gear" else D.items[id].name
			labels.append(pad(nm, 13) + pad_l(price_of(kind, id), 5))
		var c := await choose(labels, {"x": 0, "y": 20, "w": W, "start": cur})''','''			var r: Dictionary = gear_row(id) if kind == "gear" else item_row(id)
			r.price = price_of(kind, id)
			r.dim = r.price > G.mon
			if kind == "gear" and id in G.gear:
				r.right = "Yours"
				r.erase("price")
			elif int(G.bag.get(id, 0)) > 0:
				r.have = int(G.bag[id])
			labels.append(r)
		var c := await choose(labels, {"kind": "list", "title": "Buy", "rows": labels, "start": cur, "mon": true})''')
sub('''				cl.append(pad(str(q), 3) + pad_l(q * price, 5) + " MON")''','''				cl.append({"t": str(q), "price": q * price})''')
sub('choose(cl, {"x": 60, "y": 30, "w": 100})','choose(cl, {"rows": cl, "cols": 3})')
sub('''				labels.append(pad(D.items[k].name + " x" + str(G.bag[k]), 15) + pad_l(price_of("item", k) / 2, 5))''','''				var r := item_row(k)
				r.price = price_of("item", k) / 2
				r.have = int(G.bag[k])
				labels.append(r)''')
sub('''			var on: bool = G.equip.get(D.gear[g].slot, "") == g
			labels.append(pad(D.gear[g].name + ("*" if on else ""), 15) + pad_l(price_of("gear", g) / 2, 5))''','''			var gr := gear_row(g)
			gr.price = price_of("gear", g) / 2
			labels.append(gr)''')
cut('		var page: int = cur / 6\n','		var e: Dictionary = list[c]','''		var c := await choose(labels, {"kind": "list", "title": "Sell", "rows": labels, "start": clampi(cur, 0, list.size() - 1), "mon": true})
		if c < 0:
			return
		cur = c
''')
# ---- battle
sub('"last_action": 0, "last_move": 0, "last_stance": 0,','"last_row": 1, "last_move": 0, "last_stance": 0, "fx": null, "me_act": "", "sam_guard": false, "area": "",')
sub('	var bl0 := bond_level(G.party[first])\n','	B.area = "shrine" if kind == "boss" else str(G.get("area", D.start_area))\n	var bl0 := bond_level(G.party[first])\n')
func('choose_action','''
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
			if is_pressed("up") or is_pressed("down"):
				var step := -1 if is_pressed("up") else 1
				if m.row == 1 and me.moves.size() == 4 and ui.move_cols() == 2 and m.cur + step * 2 >= 0 and m.cur + step * 2 < 4:
					m.cur += step * 2
				else:
					var r: int = m.row + step
					if r == 2 and not full:
						r += step
					if r >= 0 and r <= 3:
						m.row = r
						m.cur = [m.stance, min(B.last_move, me.moves.size() - 1), 0, 0][r]
			elif is_pressed("left") and m.cur > 0:
				m.cur -= 1
			elif is_pressed("right") and m.cur < n - 1:
				m.cur += 1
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
						m.cur = min(B.last_move, me.moves.size() - 1)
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
''')
sub('''		var lines := []
		for s in B.party:
			lines.append(team_line(s))
		var c := await choose(lines, {"x": 0, "y": 0, "w": W, "cancel": not forced, "start": start})''','''		var lines := []
		for i in B.party.size():
			var r := spirit_row(B.party[i])
			if i == B.me and B.party[i].hp > 0:
				r.right = "Fighting"
			lines.append(r)
		var c := await choose(lines, {"kind": "list", "title": "Who fights next?", "rows": lines, "cancel": not forced, "start": start})''')
sub('		var idx := await choose_team(true)\n','		var idx := await choose_team(true)\n		card = null\n')
sub('''			if not await use_item(act.item, true):
				B.turn -= 1''','''			var used := await use_item(act.item, true)
			card = null
			if not used:
				B.turn -= 1''')
sub('"It\'s eyeing YOU. Pick a technique, then COUNTER to hit back."','"It\'s eyeing YOU. Choose COUNTER, then pick a technique to hit back."')
sub('"Pick STRIKE, and your blade attacks after KOHAKU."','"Choose STRIKE, and your blade attacks after KOHAKU."')
sub('"KIZUNA STRIKE is ready in your technique list."','"KIZUNA STRIKE is ready!"')
# a look for every technique: light, fire, water... flying from one side to the other
sub('''	if kizuna:
		await lunge("sam")
	else:
		await lunge("me")
''','''	if kizuna:
		B.sam_act = "strike"
		await cast("kizuna", mv.ring, "sam", "foe")
	elif move_id == "headbutt" or move_id == "moon_dash" or move_id == "blight_fang":
		await lunge("me")
	else:
		await cast(move_id, mv.ring, "me", "foe")
''')
sub('''	await lunge("foe")
	var atk := stat_of(e''','''	if mid in ["headbutt", "moon_dash", "blight_fang"]:
		await lunge("foe")
	else:
		await cast(mid, mv.ring, "foe", "sam" if B.aim == "you" else "me")
	var atk := stat_of(e''')
sub('	var mv: Dictionary = D.moves[enemy_move()]\n','	var mid := enemy_move()\n	var mv: Dictionary = D.moves[mid]\n')
sub('func blink(key: String, big: bool) -> void:','''# The attack crosses the field: ui and battle3d draw it from B.fx.
func cast(id: String, ring: String, from: String, to: String) -> void:
	B[from + "_act"] = "strike" if id == "kizuna" else "cast"
	await wait(14)
	B.fx = {"id": id, "ring": ring, "from": from, "to": to, "start": frame, "len": 26 if id != "kizuna" else 34}
	sfx("select")
	await wait(B.fx.len)
	B.fx = null


func blink(key: String, big: bool) -> void:''')
sub('	for i in [3, 6, 8, 6, 3, 0]:\n		B[key] = i * dirv\n		await tick\n','	B[side + "_act"] = "strike"\n	await wait(5)\n	for i in [2, 4, 6, 8, 8, 7, 5, 3, 1, 0]:\n		B[key] = i * dirv\n		await tick\n')
sub('	B[key] = true\n	if big:','	B[key] = true\n	B[key.trim_suffix("_blink") + "_act"] = "hurt"\n	if big:')
sub('''	var delta := 1 if eff.ends_with("up") else -1
''','''	var delta := 1 if eff.ends_with("up") else -1
	B[side + "_act"] = "cast"
	B.fx = {"id": "up" if delta > 0 else "down", "ring": mv.ring, "from": "me" if mine else "foe", "to": "me" if mine else "foe", "start": frame, "len": 40}
	sfx("select")
	await wait(40)
	B.fx = null
''')
sub('labels.append(pad(D.items[k].name, 8) + " ~" + str(G.bag[k]))','labels.append(item_row(k, "x" + str(G.bag[k])))')
sub('''	labels.append("LEAVE")
	set_text(["Offer it something?"])
	var c := await choose(labels, {"x": 70, "y": 30, "w": 90})
	set_text(null)''','''	labels.append({"t": "Leave it be", "i": "back", "c": "earth"})
	var c := await choose(labels, {"kind": "list", "title": "Offer it something?", "rows": labels})
	card = null''')
sub('''		for m in s.moves:
			names.append(D.moves[m].name)
		var c := await choose(names, {"x": 30, "y": 8})''','''		for m in s.moves:
			names.append(move_row(m))
		var c := await choose(names, {"kind": "list", "title": "Forget which technique?", "rows": names})
		card = null''')
sub('func learn_move(','''func move_row(id: String) -> Dictionary:
	var mv: Dictionary = D.moves[id]
	return {"t": nice(mv.name), "ring": mv.ring, "i": ring_icon(mv.ring), "c": mv.ring, "right": "Power " + str(mv.power) if int(mv.power) > 0 else "Skill"}


static func ring_icon(r: String) -> String:
	return {"fire": "flame", "water": "drop", "wind": "wind", "earth": "rock", "sky": "moon"}.get(r, "star")


func learn_move(''')
# ---- title
cut('	TITLE.items = []\n	TITLE.cur = 0\n','# The night the Blight came','''	for i in 20:
		fade = 1.0 - (i + 1) / 20.0
		await tick
	fade = 0.0
	TITLE.items = []
	await wait_press(["a", "start"])
	sfx("select")
	while true:
		var rows := [{"t": "New game", "i": "star", "c": "gold"}, {"t": "Options", "i": "cog", "c": "blue"}]
		if has_save():
			rows.push_front({"t": "Continue", "i": "paw", "c": "red"})
		TITLE.items = rows
		var c := await choose(rows, {"kind": "title", "rows": rows, "cancel": false})
		var pick: String = rows[c].t
		if pick == "Options":
			await options_menu()
			continue
		if pick == "New game" and has_save():
			if not await yes_no("Start over? Your saved journey will be replaced once the first night is over.", "Start over", "Go back"):
				continue
		for i in 16:
			fade = (i + 1) / 16.0
			await tick
		TITLE.items = []
		return "CONTINUE" if pick == "Continue" else "NEW GAME"
	return ""


''')
sub('func pad(s, n: int)','func _pad(s, n: int)') if 'func pad(s, n: int)' in s else None
open(R+'proj/game.gd','w').write(s)
for w in ['pad(','pad_l(','team_line','cell_pos','TEX_','W,','"w": ','draw_','use_3d','set_text([aim','GFX','INK','GOLD','PAPER']: print(w,[l.strip()[:90] for l in s.split('\n') if w in l][:6])
print(len(s.split('\n')))
