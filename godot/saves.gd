# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Three journeys side by side, saved so that a bad moment can't spoil them,
# and a code to carry a journey to another device or bring it back.
extends RefCounted

const FILES := ["user://kizuna_save2.json", "user://kizuna_save2_b.json", "user://kizuna_save2_c.json"]   # the first is where the one save used to live
const WORDS := ["First journey", "Second journey", "Third journey"]
const MARK := "KIZUNA1-"
const MOST := 400000        # no journey comes near this many letters
const GAP := 240            # frames between two quiet saves

var g
var slot := 0
var due := false            # something worth keeping happened
var last := -9999
var seen := {}              # slot -> what is in it, read once


func _init(game) -> void: g = game


# ------------------------------------------------------------------ files
# Written beside the old one first, read back, and only then put in its place. The one before stays as a spare.
func write(i: int, data: Dictionary) -> bool:
	var text := JSON.stringify(data)
	var p: String = FILES[i]
	var f := FileAccess.open(p + ".new", FileAccess.WRITE)
	if f == null: return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(p + ".new") != text: return false
	if FileAccess.file_exists(p) and not _read(p).is_empty():
		DirAccess.copy_absolute(p, p + ".old")
	if DirAccess.rename_absolute(p + ".new", p) != OK: return false
	seen.erase(i)
	return true


func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(p)) != OK: return {}
	return j.data if sound(j.data) else {}


func read(i: int) -> Dictionary:
	var d := _read(FILES[i])
	return d if not d.is_empty() else _read(FILES[i] + ".old")


func peek(i: int) -> Dictionary:
	if not seen.has(i): seen[i] = read(i)
	return seen[i]


func has(i: int) -> bool: return not peek(i).is_empty()


func used() -> Array:
	return [0, 1, 2].filter(has)


# The one you played last.
func latest() -> int:
	var best := -1
	for i in used():
		if best < 0 or float(peek(i).get("saved", 0)) > float(peek(best).get("saved", 0)): best = i
	return best


# What this device kept: only that it is all there. It was the game that wrote it.
func sound(d) -> bool:
	return d is Dictionary and d.get("party") is Array and not d.party.is_empty() and d.get("storage") is Array and d.get("flags") is Dictionary and d.get("player") is Dictionary and d.get("bag") is Dictionary


# Is this a journey the game can walk on with? A code comes from outside, so nothing in it is taken on trust.
func whole(d) -> bool:
	if not d is Dictionary: return false
	if not (d.get("party") is Array and d.get("storage") is Array and d.get("bag") is Dictionary and d.get("flags") is Dictionary and d.get("player") is Dictionary): return false
	if d.party.is_empty() or d.party.size() > 6 or d.storage.size() > 500: return false
	for s in d.party + d.storage:
		if not (s is Dictionary and s.get("id") is String and g.D.spirits.has(s.id) and s.get("moves") is Array): return false
		for k in ["lv", "exp", "hp"]:
			if not _num(s.get(k)): return false
		if int(s.lv) < 1 or int(s.lv) > 100 or s.moves.is_empty() or s.moves.size() > 4: return false
		for m in s.moves: if not (m is String and g.D.moves.has(m)): return false
		if s.has("tale") and not (s.tale is Dictionary and s.tale.get("c") is Dictionary and s.tale.get("form", "") in ["", "guardian", "wildfire", "trickster"]): return false
		if s.has("bp") and not _num(s.bp): return false
		if s.has("tale"):
			for k in s.tale.c: if not _num(s.tale.c[k]): return false
			for k in ["ch", "asked", "sig"]: if not _num(s.tale.get(k, 0)): return false
			if not (s.tale.get("verses", []) is Array and s.tale.get("mem", {}) is Dictionary): return false
		if s.has("nick") and not s.nick is String: return false
	for k in ["x", "y"]: if not _num(d.player.get(k)): return false
	if not d.player.get("facing") in ["up", "down", "left", "right"]: return false
	for k in d.bag: if not (g.D.items.has(k) and _num(d.bag[k])): return false
	if d.has("area") and not (d.area is String): return false
	if d.has("sam") and not (d.sam is Dictionary and _num(d.sam.get("hp"))): return false
	if d.has("gear") and not d.gear is Array: return false
	if d.has("equip"):
		if not d.equip is Dictionary: return false
		for k in d.equip: if not (d.equip[k] is String and (d.equip[k] == "" or g.D.gear.has(d.equip[k]) or g.blades.real(d.equip[k]))): return false
	for k in ["mon", "hour", "played", "saved"]: if d.has(k) and not _num(d[k]): return false
	if d.has("temper"):
		if not d.temper is Dictionary: return false
		for k in d.temper: if not _num(d.temper[k]): return false
	if d.has("masks") and not d.masks is Array: return false
	var fl: Dictionary = d.flags
	for k in ["chests", "cleared", "guardians", "beaten", "crests", "shards", "seen", "friends", "lands", "woken", "hidden", "trails"]:
		if fl.has(k) and not fl[k] is Dictionary: return false
	if fl.has("visited") and not fl.visited is Array: return false
	for k in ["story_done", "kaito_beaten", "shard", "intro_done"]: if fl.has(k) and not fl[k] is bool: return false
	var r = fl.get("respawn")
	return r is Array and (r.size() == 2 or (r.size() == 3 and r[0] is String and g.D.areas.has(r[0]))) and _num(r[-1]) and _num(r[-2])


func _num(v) -> bool: return (v is float or v is int) and is_finite(v) and absf(v) < 1e11


# ------------------------------------------------------------------ keeping your place
# Asked for whenever you reach somewhere new or a fight is over; done the next time nothing is happening.
func quietly() -> void:
	due = true
	if g.frame - last < GAP or not g.G.flags.get("intro_done", false) or g.busy or g.masks.swimming(): return
	due = false
	last = g.frame
	if g.save_game() and g.popup == null: g.kept = g.frame


# ------------------------------------------------------------------ choosing one
func row(i: int) -> Dictionary:
	var d := peek(i)
	if d.is_empty(): return {"t": WORDS[i], "sub": "Nothing here yet", "i": "plus", "c": "earth", "dim": true}
	var lead: Dictionary = d.party[0]
	var n: int = (d.flags.shards as Dictionary).size() if d.flags.get("shards") is Dictionary else 0
	var where := "KOMORI VILLAGE"
	var A = g.D.areas.get(d.get("area", ""))
	if A != null: where = _place(A, int(d.player.y))
	var bits := [g.nice(where), "%d of 5 shards" % n if not d.flags.get("story_done", false) else "Story done"]
	if float(d.get("played", 0)) >= 60.0: bits.append(span(float(d.played)))
	return {"t": WORDS[i], "sub": ", ".join(bits), "face": lead.id, "form": g.tales.form(lead), "right": "Lv %d" % int(lead.lv)}


func _place(A: Dictionary, y: int) -> String:
	var best: String = A.regions[0].name
	for r in A.regions:
		if y >= int(r.from): best = r.name
	return best


func span(s: float) -> String:
	var m := int(s / 60.0)
	return "%d min" % m if m < 60 else "%d h %02d min" % [m / 60, m % 60]


# Which journey to go on with. -1 is "none, go back".
func pick(title: String, but := -1) -> int:
	var L: Array = used().filter(func(i): return i != but)
	if L.size() == 1 and but < 0: return L[0]
	var rows := []
	for i in L: rows.append(row(i))
	var c: int = await g.choose(rows, {"kind": "list", "title": title, "rows": rows, "start": maxi(0, L.find(latest()))})
	g.card = null
	return L[c] if c >= 0 else -1


# Where a new journey goes: an empty place if there is one, or the one you choose to give up.
func room() -> int:
	for i in 3: if not has(i): return i
	while true:
		await g.say("All three places are taken. A new journey needs one of them.")
		var i := await pick("Which one makes way?", slot if g.mode != "title" else -1)   # never the one you are in
		if i < 0: return -1
		if await g.yes_no("%s will be replaced once the new one is under way." % WORDS[i], "Replace it", "Go back"): return i
	return -1


# ------------------------------------------------------------------ the backup code
func pack(d: Dictionary) -> String:
	var raw := JSON.stringify(d).to_utf8_buffer()
	var small := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var body := "%d.%s" % [raw.size(), Marshalls.raw_to_base64(small).replace("+", "-").replace("/", "_").replace("=", "")]
	return MARK + body + "." + body.sha256_text().left(8)


# Takes a code back, with whatever spaces and line breaks came along. {} if it isn't one, or a piece is missing.
func unpack(code: String) -> Dictionary:
	if code.length() > MOST: return {}
	var t := ""
	for c in code: if c > " " and c < "\u007f": t += c
	var at := t.find(MARK)
	if at < 0: return {}
	var b := t.substr(at + MARK.length()).split(".")
	if b.size() < 3 or not b[0].is_valid_int(): return {}
	var n := int(b[0])
	var body: String = b[0] + "." + b[1]
	if n < 2 or n > 2000000 or body.sha256_text().left(8) != b[2].left(8): return {}
	var s := b[1].replace("-", "+").replace("_", "/")
	while s.length() % 4 != 0: s += "="
	var raw := Marshalls.base64_to_raw(s).decompress(n, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != n: return {}
	var j := JSON.new()
	if j.parse(raw.get_string_from_utf8()) != OK or not whole(j.data): return {}
	return j.data


# The screen for it, from the options.
func menu() -> void:
	while true:
		var c: int = await g.choose(["Make", "Bring"], {"kind": "list", "title": "Backup code", "rows": [
			{"t": "Make a backup code", "sub": "Your journey as text. Keep it in your notes or send it to yourself.", "i": "book", "c": "gold"},
			{"t": "Bring a journey back", "sub": "Paste a code you kept, on this device or another one.", "i": "paw", "c": "red"}]})
		g.card = null
		if c < 0: return
		if c == 0: await make()
		else: await bring()


func make() -> void:
	var here: bool = g.mode != "title"
	var d := {}
	if here:
		if not g.G.flags.get("intro_done", false) or not g.save_game():
			await g.say("There is nothing to back up until the first night is over.")
			return
		d = peek(slot)
	else:
		if used().is_empty():
			await g.say("There is no journey to back up yet.")
			return
		var i := await pick("Back up which one?")
		if i < 0: return
		d = peek(i)
	var code := pack(d)
	if _boxed():
		await _box("out", code)
	else:
		DisplayServer.clipboard_set(code)
		await g.say("Your backup code was copied. Paste it somewhere safe.")


func bring() -> void:
	var code := ""
	if _boxed(): code = await _box("in", "")
	else:
		await g.say("Copy your backup code first, then go on.")
		code = DisplayServer.clipboard_get()
	if code == "": return
	var d := unpack(code)
	if d.is_empty():
		await g.say("That code doesn't look complete. Copy all of it, from KIZUNA1 to the very end, and try again.")
		return
	var L: Dictionary = d.party[0]
	if not await g.yes_no("This is a journey with %s, level %d. Bring it back?" % [g.nice(g.SP(L.id).name), int(L.lv)], "Bring it back", "Not now"): return
	var i := await room()
	if i < 0: return
	d.saved = Time.get_unix_time_from_system()
	if not write(i, d):
		await g.say("Saving is not available here.")
		return
	await g.say("It's back, as your %s. Choose Continue on the first screen to play it." % WORDS[i].to_lower())


func _boxed() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.eval("typeof window.kzCode === 'function'", true)


# The page shows the code in an ordinary text box, where copy and paste work as on any page.
func _box(way: String, code: String) -> String:
	JavaScriptBridge.eval("window.kzCode('%s','%s')" % [way, code], true)
	g.menus.append({"kind": "page", "cancel": false, "born": g.frame, "rows": [], "items": [], "cols": 1, "cur": 0, "pick": -1, "scroll": 0.0, "look": -1, "title": "", "note": "", "mon": false})
	var out := ""
	while true:
		await g.tick
		if g.frame % 5 != 0: continue
		var v = JavaScriptBridge.eval("window.kzCodeBack === undefined ? null : window.kzCodeBack", true)
		if v is String:
			out = v
			break
	g.menus.pop_back()
	g.queued.clear()
	return out
