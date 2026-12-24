# checks the journeys: three places, spares, codes there and back, and codes that are broken on purpose
extends Node
var bad := 0
func ok(what: String, v: bool) -> void:
	if not v: bad += 1
	print("print ", "ok   " if v else "FAIL ", what)
func _ready() -> void:
	await get_tree().process_frame
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 6: await get_tree().process_frame
	var g = m.game
	var S = g.saves
	for p in S.FILES:
		for e in ["", ".old", ".new"]: DirAccess.remove_absolute(p + e)
	S.seen = {}
	ok("nothing at first", not g.has_save() and S.latest() == -1)
	for i in 3:
		g.new_game()
		g.G.flags.intro_done = true
		g.G.party = [g.make_spirit(["kohaku", "hinoko", "kappachi"][i], 5 + i * 9)]
		g.tales.of(g.G.party[0])
		if i == 1:
			for sp in g.blades.ORDER: g.G.storage.append(g.make_spirit(sp, 30))
			g.G.flags.shards = {"fire": true, "water": true}
			g.G.area = "tsurugi_shop"
			g.G.player = {"x": 5, "y": 6, "facing": "down"}
			for k in 200: g.G.flags.chests["komori:%d,%d" % [k, k]] = true
		g.setup_world()
		g.G.played = 5000.0 * i
		S.slot = i
		ok("save %d" % i, g.save_game())
		await get_tree().create_timer(0.05).timeout
	for i in 3: ok("a true save passes the strict look too %d" % i, S.whole(S.read(i)))
	ok("the last one is the latest", S.latest() == 2)
	for i in 3: print("print row ", S.row(i))
	for i in 3:
		ok("load %d" % i, g.load_game(i) and g.G.party[0].id == ["kohaku", "hinoko", "kappachi"][i] and S.slot == i)
	# the old game's own save is read as it was
	var one: Dictionary = S.read(0)
	for k in ["saved", "played", "hour", "masks", "mask", "look"]: one.erase(k)
	var f := FileAccess.open(S.FILES[0], FileAccess.WRITE); f.store_string(JSON.stringify(one)); f.close(); S.seen = {}
	ok("a save from before", g.load_game(0) and g.G.played == 0.0)
	# a file cut short: the spare takes over
	g.load_game(1); g.G.mon = 777; g.save_game(); g.G.mon = 888; g.save_game()
	var t := FileAccess.get_file_as_string(S.FILES[1])
	f = FileAccess.open(S.FILES[1], FileAccess.WRITE); f.store_string(t.left(t.length() / 2)); f.close(); S.seen = {}
	ok("a save cut short falls back on the spare", g.load_game(1) and g.G.mon == 777)
	# codes
	var d: Dictionary = S.read(1)
	var code: String = S.pack(d)
	print("print code letters ", code.length(), " from ", JSON.stringify(d).length(), "  ", code.left(40))
	print("print FULL ", code)
	ok("there and back", S.unpack(code).hash() == JSON.parse_string(JSON.stringify(d)).hash())
	var wrapped := "my save:\n"
	for i in range(0, code.length(), 60): wrapped += "  " + code.substr(i, 60) + "\r\n"
	ok("with line breaks and words before it", not S.unpack(wrapped).is_empty())
	ok("cut short", S.unpack(code.left(-20)).is_empty() and S.unpack(code.left(200)).is_empty())
	ok("no code", S.unpack("").is_empty() and S.unpack("hello").is_empty() and S.unpack("KIZUNA1-").is_empty() and S.unpack("KIZUNA1-9.9.9").is_empty())
	var fell := 0
	for i in 300:
		var c := code
		var at := randi() % code.length()
		c[at] = "AbZ09_-."[randi() % 8]
		if c != code and S.unpack(c).is_empty(): fell += 1
		elif c == code: fell += 1
	ok("300 codes with one wrong letter", fell == 300)
	# whole, but wrong inside: must be turned down or be playable
	var took := 0
	for i in 400:
		var w: Dictionary = JSON.parse_string(JSON.stringify(d))
		_spoil(w, 0)
		var back: Dictionary = S.unpack(S.pack(w))
		if back.is_empty(): continue
		took += 1
		S.write(2, back)
		if g.load_game(2):
			g.setup_world()
			S.row(2)
			g.max_hp(g.G.party[0])
	print("print spoiled and still taken ", took, " of 400")
	print("print BAD ", bad)
	get_tree().quit()
const JUNK := [null, "x", -5, 1e30, [], {}, true, "../../etc"]
func _spoil(v, deep: int) -> void:
	var keys = v.keys() if v is Dictionary else range(v.size())
	if keys.is_empty(): return
	var k = keys[randi() % keys.size()]
	if (v[k] is Dictionary or v[k] is Array) and not v[k].is_empty() and randf() < 0.8: _spoil(v[k], deep + 1)
	elif v is Dictionary and randf() < 0.2: v.erase(k)
	else: v[k] = JUNK[randi() % JUNK.size()]
