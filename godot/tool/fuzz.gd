# Checks the walking rules far faster than real time: godot --headless res://tool/fuzz.tscn -- ticks
extends Node
var g
var rng := RandomNumberGenerator.new()
func _ready() -> void:
	g = load("res://game.gd").new()
	add_child(g)
	g.set_physics_process(false)
	g.D = g.D.duplicate(true)
	var ticks := int(OS.get_cmdline_user_args()[0])
	rng.seed = 11
	for i in 40: step()
	g.new_game()
	g.G.flags.intro_done = true
	g.G.party.append(g.make_spirit(g.D.partner, 5))
	g.D.encounter_chance = 0.0
	for a in g.D.areas:
		for n in g.D.areas[a].npcs:
			if n.has("trainer"): g.G.flags.beaten[n.id] = true
	g.G.flags.kaito_beaten = true
	for k in g.D.areas: area(k, ticks)
	print("print fuzz done")
	get_tree().quit()
func step() -> void: g._physics_process(1.0 / 60.0)
func off() -> void:
	for d in ["up", "down", "left", "right"]: g.set_held(d, false)
	g.queued = {}; g.steer = Vector2.ZERO; g.running = false; g.goal = []; g.goal_act = ""; g.goal_push = ""
func put(c: Vector2i) -> void:
	off()
	g.player.x = c.x; g.player.y = c.y; g.player.ox = 0; g.player.oy = 0; g.player.vel = Vector2.ZERO
func at() -> Vector2i: return Vector2i(g.player.x, g.player.y)
func area(a: String, ticks: int) -> void:
	var A: Dictionary = g.D.areas[a]
	var warps: Dictionary = A.get("warps", {}); A.warps = {}
	var doors: Dictionary = A.get("doors", {}); A.doors = {}
	var roam = A.get("roam", []); A.roam = []
	var start := Vector2i(-1, -1)
	# somewhere you can really arrive
	for b in g.D.areas:
		if b in ["kawase_isle", "fuuga_shelf", "hotaru_glade"]: continue
		for set_ in [(warps if b == a else g.D.areas[b].get("warps", {})), (doors if b == a else g.D.areas[b].get("doors", {}))]:
			for k in set_:
				if set_[k] is Dictionary and set_[k].to == a: start = Vector2i(int(set_[k].x), int(set_[k].y))
	if a == g.D.start_area and start.x < 0: start = Vector2i(int(g.D.start.x), int(g.D.start.y))
	if start.x < 0:
		print("print ", a, " no way in"); return
	g.G.area = a
	g.G.player = {"x": start.x, "y": start.y, "facing": "down"}
	g.setup_world()
	g.mode = "world"
	if a == g.D.areas.keys()[0]: g.world_loop()
	step()
	var reach := {start: true}
	var q := [start]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in g.DIRS.values():
			if not reach.has(c + d) and g.walkable(c.x + d.x, c.y + d.y):
				reach[c + d] = true; q.append(c + d)
	var bad := 0
	# every square can be entered from each neighbour, straight and with a crooked start
	var worst := 0
	for c in reach:
		for dn in g.DIRS:
			var to: Vector2i = c + g.DIRS[dn]
			if not reach.has(to): continue
			put(c)
			if g.DIRS[dn].x == 0: g.player.ox = rng.randf_range(-7.9, 7.9)
			else: g.player.oy = rng.randf_range(-7.9, 7.9)
			var clip := false
			for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var e: Vector2 = (g.at_px(g.player) + k * 5.4) / 16.0
				if not g.walkable(int(floor(e.x)), int(floor(e.y))): clip = true
			if clip: g.player.ox = 0; g.player.oy = 0
			g.set_held(dn, true)
			var n := 0
			while at() == c and n < 60: step(); n += 1
			worst = maxi(worst, n)
			if n >= 60:
				bad += 1
				if bad < 4: print("print STUCK ", a, " ", c, " ", dn, " ox ", g.player.ox, " oy ", g.player.oy)
	# mash the keys and the stick
	put(start)
	var seen := {}
	var esc := 0
	var still := 0
	for i in ticks:
		if rng.randf() < 0.06:
			off()
			var r := rng.randf()
			if r < 0.55:
				var ks: Array = ["up", "down", "left", "right"]
				for z in rng.randi_range(1, 3): g.set_held(ks[rng.randi() % 4], true)
			elif r < 0.9: g.steer = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.2, 1.0)
			g.running = rng.randf() < 0.5
		if i % 4000 == 0: put(reach.keys()[rng.randi() % reach.size()])
		var was := at()
		step()
		var d := at() - was
		if absi(d.x) + absi(d.y) > 1 and i % 4000 != 0 and not (g.walkable(was.x + d.x, was.y) or g.walkable(was.x, was.y + d.y)): esc += 1
		if not reach.has(at()):
			if esc < 3: print("print ESCAPED ", a, " ", was, " ", at())
			esc += 1
			put(start)
		seen[at()] = true
	# clicks
	var miss := 0
	var tries := 60
	for i in tries:
		var ks: Array = reach.keys()
		put(ks[rng.randi() % ks.size()])
		g.player.ox = rng.randf_range(-2, 2); g.player.oy = rng.randf_range(-2, 2)
		var to: Vector2i = ks[rng.randi() % ks.size()]
		var from := at()
		if absi(to.x - from.x) > 12 or absi(to.y - from.y) > 12: continue
		var t0 := Time.get_ticks_usec()
		if not g.walk_to(to.x, to.y): continue
		slow = maxi(slow, Time.get_ticks_usec() - t0)
		var n := 0
		while not g.goal.is_empty() and n < 3000: step(); n += 1
		if at() != to:
			miss += 1
			if miss < 3: print("print MISSED ", a, " ", from, " to ", to, " at ", at(), " ", g.player.ox, " ", g.player.oy)
	print("print %s squares %d stuck %d worst %d ticks, escaped %d, seen %d, clicks missed %d, slowest way %d us" % [a, reach.size(), bad, worst, esc, seen.size(), miss, slow])
	A.warps = warps; A.doors = doors; A.roam = roam
var slow := 0
