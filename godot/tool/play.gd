# plays the real game by script: godot res://tool/play.tscn -- steps.json
extends Node
var m
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var S: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	get_window().size = Vector2i(S.w, S.h)
	await get_tree().process_frame
	m = load("res://main.tscn").instantiate()
	add_child(m)
	m.game.picture = S.get("q", 2)
	m.ui.quality = m.game.picture
	m.apply_quality()
	if S.get("touch", false): m.ui.touch = true
	seed(S.get("seed", 5))
	m.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var n := 0
	for s in S.steps:
		match s[0]:
			"wait": for i in int(s[1]): await get_tree().process_frame
			"key":
				m.game.set_held(s[1], true)
				await get_tree().process_frame
				await get_tree().process_frame
				m.game.set_held(s[1], false)
				for i in int(s[2] if s.size() > 2 else 6): await get_tree().process_frame
			"hold":
				m.game.set_held(s[1], true)
				for i in int(s[2]): await get_tree().process_frame
				m.game.set_held(s[1], false)
			"until":   # press a until something is so
				for i in 4000:
					if ex(s[1]): break
					if i % 6 == 0 and (s[2] if s.size() > 2 else true): m.game.queued["a"] = true
					await get_tree().process_frame
				if not ex(s[1]): print("print NEVER ", s[1])
			"kd", "ku":   # a real key goes down or up
				var e := InputEventKey.new()
				e.physical_keycode = OS.find_keycode_from_string(s[1])
				e.keycode = e.physical_keycode
				e.pressed = s[0] == "kd"
				Input.parse_input_event(e)
			"trace":
				var o := []
				for i in int(s[1]):
					await get_tree().process_frame
					var p: Vector3 = m.w3d.me.position
					o.append("%.2f,%.2f" % [p.x, p.z] + (";%.2f,%.2f" % [m.w3d.pal.position.x, m.w3d.pal.position.z] if m.w3d.pal else ""))
				print("print trace ", s[2] if s.size() > 2 else "", " ", " ".join(o))
			"tap":
				m.ui.point_down(0, Vector2(s[1], s[2]))
				for i in 3: await get_tree().process_frame
				m.ui.point_up(0, Vector2(s[1], s[2]))
				for i in 4: await get_tree().process_frame
			"do": ex(s[1])
			"print": print("print ", s[1], " = ", ex(s[1]))
			"shot":
				m.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				await get_tree().process_frame
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var r = m.stage.get_viewport_rid()
				print("print ", s[1], " tris ", RenderingServer.viewport_get_render_info(r, 0, 1), " calls ", RenderingServer.viewport_get_render_info(r, 0, 2), " size ", m.stage.size)
				get_viewport().get_texture().get_image().save_png(s[1])
				m.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_tree().quit()
func ex(t: String):
	var e := Expression.new()
	if e.parse(t, ["g", "ui", "m"]) != OK:
		print("print BAD ", t, e.get_error_text())
		return null
	return e.execute([m.game, m.ui, m], self)
func give(id: String, lv: int) -> void:
	m.game.G.party.append(m.game.make_spirit(id, lv))
func go(area: String, x: int, y: int, f := "down") -> void:
	m.game.G.area = area
	m.game.G.player = {"x": x, "y": y, "facing": f}
	m.game.setup_world()
func started() -> void:
	m.game.G.flags.intro_done = true
	m.game.G.flags.told_look = true
func begin(area: String, x: int, y: int, f := "down") -> void:   # a save past the first night, then Continue
	m.game.new_game()
	started()
	give(m.game.D.partner, int(m.game.D.partner_level))
	go(area, x, y, f)
	m.game.save_game()
func area(a: String) -> void:
	m.game.G.area = a
func fight(ar: String, pal: String, foe: String, kind := "wild", lv := 14) -> void:
	m.game.busy = true
	area(ar)
	m.game.G.party.insert(0, m.game.make_spirit(pal, lv))
	m.game.G.sam.hp = m.game.sam_max()
	m.game.battle({"enemy": m.game.make_spirit(foe, lv), "kind": kind, "name": foe.to_upper()})
func who(a: String, key: String) -> Dictionary:
	for n in m.game.world.npcs:
		if n.has(key) or key in str(n.get("kind", "")) or key in str(n.id): return n
	return {"name": "KEEPER", "shop": m.game.D.items.keys().slice(0, 5)}
func talk(kind: String) -> void:
	var g = m.game
	g.busy = true
	match kind:
		"onsen": await g.onsen_menu(who("", "onsen"))
		"shop": await g.shop_menu(who("", "shop"))
		"options": await g.options_menu()
		"learn": await g.learn_move(g.G.party[0], "tidal_slash" if g.D.moves.has("tidal_slash") else g.D.moves.keys()[-2])
	g.busy = false
func rich() -> void:
	var g = m.game
	g.G.mon = 5200
	for a in g.D.areas:
		if g.D.areas[a].has("travel") and not (a in g.G.flags.visited): g.G.flags.visited.append(a)
	for s in g.G.party:
		var i := 0
		while s.moves.size() < 4:
			var k: String = g.D.moves.keys()[i]
			if not (k in s.moves): s.moves.append(k)
			i += 3
	for k in g.D.items: g.G.bag[k] = 3
func lineup(names: String, yaw: float) -> void:
	var w = m.w3d
	var i := 0
	for n in names.split(","):
		var a := Actor.new()
		a.setup(n, 0.86)
		a.gaze = 0.42
		w.holder.add_child(a)
		a.position = Vector3(m.game.G.player.x + 0.5 + (i % 5 - 2) * 1.5, 0, m.game.G.player.y - 1.6 + (i / 5) * 1.9)
		a.yaw = yaw; a.want_yaw = yaw
		a.animate(0.01); a.animate(0.01)
		i += 1
func where() -> String:
	var g = m.game
	return "%s %d,%d off %.1f,%.1f %s [%s] %s" % [g.world.area, g.player.x, g.player.y, g.player.ox, g.player.oy, g.player.facing, g.action_name(), str(g.tb.text).left(40) if g.tb != null else ""]
func trust(lv := 30) -> void:    # every spirit, close to you, tales begun, all shards
	var g = m.game
	g.G.party = [] 
	g.G.storage = []
	for sp in g.blades.ORDER:
		var s: Dictionary = g.make_spirit(sp, lv)
		s.bp = 9999
		g.tales.of(s).ch = 2
		(g.G.party if g.G.party.size() < 3 else g.G.storage).append(s)
	g.G.flags.shards = g.D.rings.duplicate()
	g.G.flags.smith_met = true
	g.G.flags.story_done = true
	g.G.mon = 50000
func forge(id: String) -> void:
	m.game.busy = true
	await m.game.blades.scene(id)
	m.game.busy = false
func menu(k: String) -> void:
	m.game.busy = true
	if k == "pair": await m.game.blades.pairing()
	else: await m.game.blades.rack()
	m.game.busy = false

func leg(ar: String, id: String, foe: String) -> void:   # a fight with a legend in hand and the bond full
	var g = m.game
	trust(36)
	g.blades.keep(id, 2)
	g.G.equip.blade = id
	var t: PackedStringArray = id.split("+")
	for sp in [t[1], t[0]]:
		var s = g.blades.best(sp)
		g.G.party.erase(s); g.G.storage.erase(s)
		g.G.party.insert(0, s)
	while g.G.party.size() > 3: g.G.storage.append(g.G.party.pop_back())
	var one: String = g.G.party[0].id
	var s0 = g.G.party.pop_front()
	fight(ar, one, foe, "wild", 36)
	g.G.party[0] = s0
	g.sam_hp_full() if g.has_method("sam_hp_full") else null
func strike() -> void:
	m.game.B.bond = 100
func masks(m := "") -> void:
	m_all()
	m_set(m)
func m_all() -> void: m.game.G.masks = ["kite", "kappa", "rabbit"]
func m_set(k: String) -> void: m.game.G.mask = k
func gift(id: String) -> void:       # a spirit whose bond is deep enough
	var s: Dictionary = m.game.make_spirit(id, 14)
	s.bp = 999
	m.game.G.party.push_front(s)
func visit(a: Array) -> void:
	for k in a: m.game.G.flags.lands[k] = true
func swapface(_id: String) -> void: m.game.G.masks = ["kappa"]
func sum() -> void: m.game.summary = m.game.G.party[0]
func lead(id: String, form := "") -> void:   # this spirit walks with you
	var s: Dictionary = m.game.make_spirit(id, 14)
	m.game.G.party = [s]
	if form != "": m.game.tales.of(s).ch = 2; m.game.tales.of(s).form = form
func timeit(n: int, tag := "") -> void:   # average time of a frame, with the camera moving about as in play
	var rid: RID = m.stage.get_viewport_rid()
	m.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in n:
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image()
	print("print TIME %s %.1f ms a frame" % [tag, (Time.get_ticks_usec() - t0) / 1000.0 / n])


func rl() -> void:
	var o := []
	for n in m.game.world.npcs: if n.get("roam", false): o.append("%s%s" % [n.spirit, "-" if n.hidden else ""])
	print("print ", m.game.day.NAMES[m.game.day.phase()], " ", o)


func calm(i: int, px: float, py: float, hour := 16.0) -> void:   # the calm day from a later part, standing here
	var g = m.game
	g.calm.first = i
	g.skip_calm = false
	while not g.calm.on: await get_tree().process_frame
	g.player.x = int(px)
	g.player.y = int(py)
	g.calm.put(g.calm.kaito, Vector2(px - 0.9, py + 0.9))
	g.calm.hour_to = hour
	g.G.hour = hour
	if i > 3:
		g.calm.put(g.calm.lamp, Vector2(px + 1.6, py + 1.2))
		g.calm.lamp.hidden = false
	if i > 0: g.fade = 0.0
func near(x: float, y: float) -> void:   # stand there
	m.game.player.x = int(x)
	m.game.player.y = int(y)
	m.game.player.ox = 0
	m.game.player.oy = 0
func face(d: String) -> void: m.game.player.facing = d
