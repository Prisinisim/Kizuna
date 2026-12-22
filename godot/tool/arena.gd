# Fights with every paired blade, far faster than real time: godot --headless res://tool/arena.tscn -- fights part parts
extends Node
var g
class Screen:
	var wide := true
	var quality := 2
	func pages(t: String, _w: String) -> Array: return [t]
	func set_quality(_q) -> void: pass
var rng := RandomNumberGenerator.new()
var over := ""
var a4 := ""
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var sc := GDScript.new()
	sc.source_code = "extends \"res://game.gd\"\nfunc main_loop() -> void: pass\n"
	sc.reload()
	g = sc.new()
	g.ui = Screen.new()
	add_child(g)
	g.set_physics_process(false)
	if a.size() > 3: a4 = a[3]
	rng.seed = 5 + int(a[1]); seed(5 + int(a[1]))
	for i in 40: step()
	g.new_game()
	g.G.flags.intro_done = true; g.G.flags.story_done = true; g.G.flags.smith_met = true
	g.G.flags.shards = g.D.rings.duplicate()
	g.G.area = g.D.areas.keys()[0]
	g.setup_world(); g.mode = "world"
	step()
	if a4 == "story":
		await story()
		get_tree().quit(); return
	var ids: Array = g.blades.LEGENDS.keys() + g.blades.PAIRS.keys()
	for n in ids.size():
		if n % int(a[2]) == int(a[1]): run(ids[n], int(a[0]))
	print("print arena done")
	get_tree().quit()
func step() -> void: g._physics_process(1.0 / 60.0)
func go(o: Dictionary) -> void:
	g.busy = true
	over = ""
	over = await g.battle(o)
	g.busy = false
func run(id: String, fights: int) -> void:
	var r := {}
	var pops := {}
	var legends := 0
	var turns := 0
	var solo := 0
	for f in fights:
		g.G.party = []; g.G.storage = []
		for sp in g.blades.ORDER:
			var s: Dictionary = g.make_spirit(sp, 32)
			s.bp = 9999
			g.tales.of(s).ch = 2
			g.G.storage.append(s)
		for sp in g.blades.two(id):
			var s = g.blades.best(sp)
			g.G.storage.erase(s); g.G.party.append(s)
		if f % 2 == 1: g.G.party.reverse()
		if f % 3 == 2: g.G.party = [g.G.storage.pop_front()]
		g.blades.keep(id, 2); g.G.equip.blade = id if a4 == "" else a4
		g.G.sam.hp = g.sam_max()
		var foe: String = g.blades.ORDER[rng.randi() % 13]
		var lv := 30 + rng.randi() % 8
		var o := {"enemy": g.make_spirit(foe, lv), "kind": "wild", "name": foe.to_upper()}
		if f % 4 == 3: o = {"team": g.make_team([[foe, lv], ["toribi", lv]]), "kind": "duel", "name": "KAITO", "trainer": true}
		go(o)
		var i := 0
		var last := 0
		var was = null
		var boost := rng.randi() % 60
		while over == "" and i < 60000:
			if g.B != null and g.B.get("legend") != null and was == null: legends += 1
			was = g.B.get("legend") if g.B != null else null
			if g.B != null:
				if a4 == "" and g.blades.legend(id) and i > 200 and i % 900 == 0: g.B.bond = 100
				for p in g.B.get("pops", []): pops[p.t] = 1
			if i % 5 == 0:
				var k: String = ["a", "a", "a", "a", "a", "up", "down", "left", "right", "b"][rng.randi() % 10]
				g.set_held(k, true)
			elif i % 5 == 2:
				for k in ["a", "b", "up", "down", "left", "right"]: g.set_held(k, false)
			step()
			if g.B != null: last = g.B.turn
			i += 1
		if over == "":
			print("print STUCK turn ", g.B.turn, " foehp ", g.B.enemy.hp, " sam ", g.G.sam.hp, " team ", g.G.party.map(func(q): return "%s %d" % [q.id, q.hp]), " me ", g.B.me, " held ", g.held, " ", id, " foe ", foe, " tb ", g.tb, " menus ", g.menus.map(func(m): return str(m.kind) + str(m.get("title", ""))))
			OS.kill(OS.get_process_id())
		for n in 400:
			if n % 6 == 0: g.queued["a"] = true
			step()
		r[over] = r.get(over, 0) + 1
		if o.has("enemy"): turns += last; solo += 1
	print("print %s %s turns %.2f legends %d pops %s" % [id, r, turns / float(maxi(1, solo)), legends, ",".join(pops.keys())])

var ended := false
func act(f: Callable) -> void:
	ended = false
	g.busy = true
	await f.call()
	g.busy = false
	ended = true
func mash(f: Callable, t: String, only := false) -> void:
	act(f)
	var i := 0
	while not ended and i < 60000:
		if i % 5 == 0: g.set_held("a" if only else ["a", "a", "a", "a", "a", "up", "down", "left", "right", "b"][rng.randi() % 10], true)
		elif i % 5 == 2:
			for k in ["a", "b", "up", "down", "left", "right"]: g.set_held(k, false)
		step(); i += 1
	if not ended: print("print STUCK ", t, " ", g.tb, g.menus.size())
func story() -> void:
	var b = g.blades
	g.G.mon = 90000
	for sp in b.ORDER.slice(0, 12):
		if sp == "kurohebi": continue
		var s: Dictionary = g.make_spirit(sp, 34); s.bp = 9999; g.tales.of(s).ch = 2
		(g.G.party if g.G.party.size() < 3 else g.G.storage).append(s)
	g.G.sam.hp = g.sam_max()
	for t in 12:
		g.G.sam.hp = g.sam_max()
		for s in g.G.party: s.hp = g.max_hp(s)
		if g.G.flags.get("kaito_free", false): break
		mash(func(): await b.rematch({"id": "rematch", "x": 16, "y": 13, "facing": "down", "ox": 0, "oy": 0, "moving": false}), "rematch")
	print("print kaito ", g.G.flags.get("kaito_free", false), " kurohebi ", b.best("kurohebi") != null)
	for t in 30:
		if g.G.flags.get("naobi_free", false): break
		g.G.sam.hp = g.sam_max()
		for s in g.G.party: s.hp = g.max_hp(s)
		mash(func(): await b.last_light({"id": "lastlight", "x": 1, "y": 1}), "last")
	print("print naobi ", b.best("naobi") != null)
	for sp in ["kurohebi", "naobi"]: b.best(sp).bp = 9999; g.tales.of(b.best(sp)).ch = 2
	for id in b.LEGENDS.keys() + b.PAIRS.keys():
		if not b.missing(id).is_empty(): print("print MISSING ", id, b.missing(id))
		mash(func(): await b.scene(id), "scene " + id, true)
	for i in 8: mash(func(): await b.smith({"id": "tetsu"}), "smith")
	print("print made ", b.made().size(), " wears ", b.worn(), " mon ", g.G.mon, " stars ", g.G.temper.values().count(3))
	var was: String = JSON.stringify(g.G)
	g.save_game(); g.load_game()
	print("print saved the same ", g.blades.made().size(), " ", g.blades.worn(), " len ", was.length(), " ", JSON.stringify(g.G).length())
