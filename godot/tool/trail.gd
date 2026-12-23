# walks every hidden spirit's trail with the thumb stick and meets whoever lives at the end
extends Node
var m
var g
func _ready() -> void:
	await get_tree().process_frame
	m = load("res://main.tscn").instantiate()
	add_child(m)
	g = m.game
	seed(3)
	var pl = load("res://tool/play.gd").new()
	pl.m = m
	pl.begin("komori", 11, 40)
	for i in 30: await get_tree().process_frame
	for i in 600:
		if g.mode == "world": break
		g.queued["a"] = true
		for k in 6: await get_tree().process_frame
	for id in g.tracks.ORDER: await run(pl, id)
	print("print bag ", g.G.mon, " party ", g.G.party.map(func(s): return g.name_of(s) + str(int(s.lv)) + g.tales.form(s)), " box ", g.G.storage.map(func(s): return g.name_of(s) + str(int(s.lv)) + g.tales.form(s)))
	g.save_game()
	var j = JSON.parse_string(JSON.stringify(g.G))
	g.G = j
	g.setup_world()
	print("print after load: found ", g.tracks.count(), " ", g.G.storage.map(func(s): return g.name_of(s) + str(g.stat_of(s, "atk")) + g.tales.title(s)))
	get_tree().quit()

func run(pl, id: String) -> void:
	var T: Dictionary = g.tracks.ALL[id]
	var w: Array = T.way[0]
	pl.go(T.area, w[0], w[1])
	for n in g.world.npcs: if n.has("spirit") or n.get("kind", "") == "roam": n.hidden = true
	var t: Dictionary
	for q in g.tracks.here: if q.id == id: t = q
	var bad := []
	for q in t.prints:
		if not g.walkable(floori(q.p.x), floori(q.p.y)): bad.append(q.p)
	var aim := 0
	var stuck := 0
	var ticks := 0
	var gaps := 0
	while ticks < 9000 and (t.shown < t.prints.size() or aim < t.prints.size()):
		var me: Vector2 = g.at_px(g.player) / 16.0
		var to: Vector2 = t.prints[mini(aim, t.prints.size() - 1)].p
		if aim == t.shown: gaps += 1
		if me.distance_to(to) < (0.45 if aim < t.prints.size() - 2 else 1.1): aim += 1
		g.steer = (to - me).normalized()
		var was: Vector2 = g.at_px(g.player)
		await get_tree().process_frame
		ticks += 1
		if g.at_px(g.player).distance_to(was) < 0.05: stuck += 1
		if g.mode != "world" or g.tb != null: g.queued["a"] = true
	g.steer = Vector2.ZERO
	await get_tree().process_frame
	var out := "%s: %d prints, bad %s, walked %d ticks, stood still %d, blind %d" % [id, t.prints.size(), bad, ticks, stuck, gaps]
	# stand by the den and look, first when nobody is in
	await g.settle()
	var d := Vector2i(g.player.x, g.player.y)
	out += ", ends at %s den %s" % [d, t.den]
	var s := Vector2i(t.den.x, t.den.y + 1)
	if d != s: await g.settle(s.x, s.y)
	g.player.facing = "up"
	out += ", button " + str(g.action_name())
	g.weather.turn("clear", true)
	for h in [6.5, 12.0, 18.5, 22.5]:
		g.day.set_hour(h)
		out += " " + ("in" if g.tracks.home(id) else "out")
	var hrs := [6.5, 12.0, 18.5, 22.5]
	var n0: int = g.tracks.count()
	for h in hrs:
		g.day.set_hour(h)
		if g.tracks.home(id): continue
		g.queued["a"] = true
		await busy(400, false)
		if g.tracks.count() != n0: out += " FOUND WHILE OUT"
		break
	for h in hrs:
		g.day.set_hour(h)
		if not g.tracks.home(id): continue
		g.player.x = s.x; g.player.y = s.y; g.player.ox = 0.0; g.player.oy = 0.0; g.player.facing = "up"
		g.queued["a"] = true
		await busy(3000, true)
		break
	print("print ", out, " | found ", g.tracks.count(), " at ", g.player.x, ",", g.player.y, " cam ", g.tracks.close, " busy ", g.busy)

func busy(n: int, wriggle: bool) -> void:
	for i in 12: await get_tree().process_frame
	var did := false
	for i in n:
		if not g.busy: return
		if g.tracks.guest != null and wriggle and not did and g.tracks.guest.u > 0.3:   # fidget once: it must duck back in
			did = true
			g.steer = Vector2(1, 0)
			for k in 20: await get_tree().process_frame
			g.steer = Vector2.ZERO
			if g.tracks.guest.u > 0.3: print("print NOT DUCKED ", g.tracks.guest.u)
		if i % 9 == 0 and (g.tracks.guest == null or g.tracks.guest.glad): g.queued["a"] = true
		await get_tree().process_frame
	print("print STILL BUSY")
