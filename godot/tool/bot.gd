# plays the whole story by itself with real key, mouse or touch events
# godot res://tool/bot.tscn -- style(keys|mouse|touch) w h outdir shots_every [maxframes] [cheat]
extends Node
const ROAD := ["tsurugi", "hotaru", "kawase", "fuuga", "tenku"]
const KEYS := {"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "a": KEY_Z, "b": KEY_X, "start": KEY_ESCAPE, "1": KEY_1, "2": KEY_2, "3": KEY_3, "4": KEY_4, "bag": KEY_B, "select": KEY_TAB}
var m
var g
var ui
var style := "touch"
var raw := -1987654321
var out := ""
var every := 0
var n := 0
var shots := 0
var fights := 0
var losses := 0
var stuck := 0
var last := ""
var last_n := 0
var seen := {}
var was_battle := false
var done := false
var cool := 0
var healed := {}
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	style = a[0]
	get_window().size = Vector2i(int(a[1]), int(a[2]))
	out = a[3]
	every = int(a[4])
	var most := int(a[5]) if a.size() > 5 else 200000
	await get_tree().process_frame
	m = load("res://main.tscn").instantiate()
	add_child(m)
	g = m.game
	ui = m.ui
	g.picture = 2
	ui.quality = 2
	m.apply_quality()
	seed(int(a[6]) if a.size() > 6 else 3)
	ui.touch = style == "touch"
	m.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	while n < most and not done:
		n += 1
		await step()
		if every > 0 and n % every == 0: await shot("t%05d" % n)
		watch()
	print("print END n ", n, " fights ", fights, " losses ", losses, " done ", done)
	get_tree().quit()
func fr(k := 1) -> void:
	for i in k: await get_tree().process_frame
func shot(name_: String) -> void:
	m.ease_off = 1.0
	m.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await fr(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + name_ + ".jpg", 0.85)
	m.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	shots += 1
func once(name_: String) -> void:
	if not seen.has(name_):
		seen[name_] = true
		await shot(name_)
func log_(t: String) -> void: print("print [", n, " f", g.frame, "] ", t)
# ------------------------------------------------ real events
func key(b: String, hold := 1) -> void:
	kd(b, true)
	await fr(hold)
	kd(b, false)
	await fr(1)
func kd(b: String, on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEYS[b]
	e.physical_keycode = KEYS[b]
	e.pressed = on
	Input.parse_input_event(e)
func press(p: Vector2) -> void:   # window dots
	if style == "touch":
		var e := InputEventScreenTouch.new()
		raw -= 7919   # as an iPhone numbers fingers
		e.index = raw
		e.position = p
		e.pressed = true
		Input.parse_input_event(e)
		await fr(2)
		e = InputEventScreenTouch.new()
		e.index = raw
		e.position = p
		e.pressed = false
		Input.parse_input_event(e)
	else:
		var mo := InputEventMouseMotion.new()
		mo.position = p
		mo.relative = Vector2(3, 3)
		Input.parse_input_event(mo)
		await fr(1)
		for on in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = p
			e.pressed = on
			Input.parse_input_event(e)
			await fr(1)
	await fr(1)
func drag(a: Vector2, b: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = a
	e.pressed = true
	Input.parse_input_event(e)
	await fr(1)
	for i in 5:
		var d := InputEventScreenDrag.new()
		d.position = a.lerp(b, (i + 1) / 5.0)
		Input.parse_input_event(d)
		await fr(1)
	e = InputEventScreenTouch.new()
	e.position = b
	e.pressed = false
	Input.parse_input_event(e)
	await fr(1)
func ready_() -> bool:
	return g.mode == "world" and not g.busy and g.fade <= 0.0 and g.tb == null and g.menus.is_empty() and g.ending == null and not g.player.moving
func hurt() -> bool:
	var a: float = float(g.G.sam.hp) / g.sam_max()
	for s in g.G.party: a = minf(a, float(s.hp) / g.max_hp(s))
	return a < 0.5
func shrine_here() -> Variant:
	for y in g.world.h:
		for x in g.world.w:
			if g.tile_at(x, y) == g.TID.shrine and not path(Vector2i(x, y), false).is_empty(): return Vector2i(x, y)
	return null
func hot(id: String) -> Rect2:
	for h in ui.hot:
		if h.id == id: return Rect2(h.r.position * ui.S, h.r.size * ui.S)
	return Rect2()
func press_hot(id: String) -> bool:
	var r := hot(id)
	if r.size.x <= 0: return false
	await press(r.get_center())
	return true
# ------------------------------------------------ one decision
func step() -> void:
	if g.ending != null:
		await once("ending_" + str(g.ending))
		await fr(20)
		if g.ending != null:
			if style == "keys": await key("a")
			else: await press(ui.get_viewport_rect().size * 0.5)
		if g.G.get("flags", {}).get("story_done", false) and g.ending == null: log_("credits closed")
		return
	if g.mode == "title" and g.menus.is_empty():
		await fr(12)
		if style == "keys": await key("start")
		else: await press(ui.get_viewport_rect().size * 0.5)
		return
	if g.calm.on and g.calm.spar != null:
		var sp = g.calm.spar
		await once("spar")
		if sp.get("open", false) and sp.t >= sp.long - 3 + sp.n * 2 - 4:
			if style == "keys": await key("a")
			else: await press(ui.get_viewport_rect().size * 0.5)
			log_("spar %d: %s" % [sp.n, sp.word])
			await fr(6)
		else: await fr(1)
		return
	if g.mode == "maker":
		await dress()
		return
	if not g.menus.is_empty():
		await menu(g.menus[-1])
		return
	if g.tale_card != null:
		if g.frame - g.tale_card.born < 40: await fr(4); return
		log_("TALE %s: %s, %s (Lv %d) %s" % [g.tale_card.s.id, g.tale_card.big, g.tale_card.verse, g.tale_card.s.lv, str(g.tale_card.s.tale.c)])
		await once("tale_%s_%d" % [g.tale_card.s.id, g.tale_card.s.tale.ch])
		if style == "keys": await key("a")
		else: await press(ui.get_viewport_rect().size * 0.5)
		return
	if g.masks.card != null:
		if g.frame - g.masks.card.born < 60: await fr(4); return
		log_("MASK " + g.masks.card.m)
		await once("mask_" + g.masks.card.m)
		if style == "keys": await key("a")
		else: await press(ui.get_viewport_rect().size * 0.5)
		return
	if g.tb != null:
		if "fight any more" in str(g.tb) and g.frame - cool > 900:
			cool = g.frame
			losses += 1
			for s in g.G.party:
				s.lv += 3
				s.exp = g.exp_for(s.lv)
			log_("LOST a fight; levels up by 3 to %d" % g.G.party[0].lv)
		if style == "keys": await key("a")
		elif not await press_hot("talk"): await press(ui.get_viewport_rect().size * Vector2(0.5, 0.88))
		return
	if g.mode == "battle":
		await fr(2)
		return
	if g.mode == "world" and not g.busy and g.fade <= 0.0 and not g.night and ready_():
		await wander()
		return
	await fr(2)
# In front of the mirror: try things on, look round, then go.
func dress() -> void:
	if g.fade > 0.05 or g.maker.cheer or not g.maker.on:
		await fr(3)
		return
	await once("mirror")
	if style == "keys":
		for k in ["right", "right", "down", "right", "down", "right", "2", "right", "right", "right", "down", "right", "3", "right", "down", "right", "right", "4", "right", "right"]: await key(k)
		await once("mirror2")
		for i in 8:
			if g.maker.cheer: break
			await key("a")
	else:
		for id in ["mk_skin4", "mk_face2", "mk_eyes5", "mkt1", "mk_hair6", "mk_tone8", "mkt2", "mk_outfit3", "mk_cloth9", "mkt3", "mk_wear2", "mk_mark1"]:
			if not await press_hot(id): log_("NO BUTTON " + id)
			await fr(2)
		if style == "touch": await drag(ui.get_viewport_rect().size * Vector2(0.4, 0.3), ui.get_viewport_rect().size * Vector2(0.6, 0.3))
		await fr(10)
		await once("mirror2")
		await press_hot("mkd")
	log_("look " + str(g.G.look.values()) + " turned %.2f" % g.maker.yaw)
	await fr(6)
func calm_goal() -> Dictionary:
	var c = g.calm
	var o := {"area": "komori", "x": 11, "y": 37, "on": true}
	await_part(c.part)
	match c.part:
		"share":
			for q in g.world.npcs:
				if q.get("snack", false) and not q.get("hidden", false): return {"area": "komori", "x": int(q.x), "y": int(q.y), "on": false}
		"ring": o.merge({"x": int(c.RING.x), "y": int(c.RING.y)}, true)
		"walk": o.merge({"x": 12, "y": 45}, true)
		"lanterns":
			for l in c.LANTERNS:
				if not c.lit.has(l): return {"area": "komori", "x": l.x, "y": l.y, "on": false}
		"elder":
			var e: Dictionary = g.npc("elder")
			return {"area": "komori", "x": int(e.x), "y": int(e.y), "on": false}
		"shore": o.merge({"x": int(c.SHORE.x) + 1, "y": int(c.SHORE.y)}, true)
		"home": o.merge({"x": int(c.HOME.x), "y": 48}, true)
	return o
func await_part(p: String) -> void:
	if seen.has("calm " + p): return
	seen["calm " + p] = true
	log_("CALM " + p)
func menu(mm: Dictionary) -> void:
	if mm.kind == "battle":
		await fr(3)
		if g.menus.is_empty() or g.menus[-1] != mm: return
		await once("fight_%s_%s" % [str(g.B.area), g.B.enemy.id])
		var best := 0
		var bv := -1.0
		var me: Dictionary = g.B.party[g.B.me]
		for i in mm.moves.size():
			var mv: Dictionary = g.D.moves[mm.moves[i]]
			var v := float(mv.power) * float(mv.acc) / 100.0 * (1.5 if mv.ring == g.SP(me.id).ring else 1.0) * float(g.D.chart.get(mv.ring, {}).get(g.SP(g.B.enemy.id).ring, 1))
			if v > bv: bv = v; best = i
		var st := 2 if g.B.aim == "you" else 0
		if style != "touch" and style != "mouse":
			if mm.full:
				await key("a")
				return
			var k := 0
			while mm.stance != st and k < 4:
				await key("select")
				k += 1
			await key(str(best + 1))
			return
		if mm.full:
			await press_hot("kz")
			return
		if mm.stance != st: await press_hot("st%d" % st)
		if not await press_hot("mv%d" % best): log_("no move button")
		return
	await fr(4)
	if g.menus.is_empty() or g.menus[-1] != mm: return
	var want := 0
	if mm.kind in ["map", "book"]:   # looked at, then closed
		await once("menu_" + mm.kind)
		if style == "keys" or not await press_hot("close"): await key("b")
		return
	if mm.title.begins_with("Who fights"):
		want = -1
		for i in g.B.party.size():
			if g.B.party[i].hp > 0: want = i; break
	elif not seen.has("menu_" + mm.title + mm.kind) and mm.kind != "title":
		await once("menu_" + mm.title + mm.kind)
		log_("menu %s %s %s" % [mm.kind, mm.title, str(mm.items).left(160)])
	if mm.kind == "title":
		await once("title_menu")
		want = 0
	if style == "keys":
		var k := 0
		while mm.cur != want and k < 30:
			await key("down" if mm.cur < want else "up")
			k += 1
		await key("a")
		return
	for id in ["mb%d" % want, "row%d" % want, "it%d" % want, "tm%d" % want, "p%d" % want]:
		if await press_hot(id): return
	log_("no button for " + mm.kind + " have " + str(ui.hot.map(func(h): return h.id)))
	await key("a")
# ------------------------------------------------ where to go
const HELP := {"fire": ["komori_ash", 3, 3, "hinoko"], "earth": ["komori_quarry", 16, 12, "tsuchimaru"], "water": ["komori_pond", 4, 9, "kappachi"], "wind": ["tsurugi", 15, 24, "takosuzume"]}
var fetch := ""
func has_ring(r: String) -> bool:
	for s in g.G.party:
		if g.SP(s.id).ring == r and s.hp > 0: return true
	return false
func goal() -> Dictionary:
	if g.calm.on: return calm_goal()
	var f: Dictionary = g.G.flags
	if fetch != "":
		if has_ring(fetch): fetch = ""
		else: return {"area": HELP[fetch][0], "x": HELP[fetch][1], "y": HELP[fetch][2], "on": false}
	if not f.kaito_beaten: return {"area": "komori", "x": 11, "y": 5, "on": true}
	if g.shards_count() < 5 or not f.crests.has("tenku"):
		for t in ROAD:
			if not f.crests.has(t): return {"area": t + "_dojo", "x": 5, "y": 2, "on": false}
	if not f.story_done:
		return find_shrine()
	return {}
func find_shrine() -> Dictionary:
	for y in 5:
		for x in g.D.areas.komori.map[y].size() if g.D.areas.komori.map[y] is Array else 24:
			if g.world.area == "komori" and g.tile_at(x, y) == g.TID.shrine: return {"area": "komori", "x": x, "y": y, "on": false}
	return {"area": "komori", "x": 11, "y": 3, "on": false}
func edges(a: String) -> Array:
	var o := []
	var d: Dictionary = g.D.areas[a]
	for k in d.get("warps", {}):
		var w: Dictionary = d.warps[k]
		if not w.has("need") or g.flag_on(w.need): o.append([k, w.to, false])
	for k in d.get("doors", {}):
		if d.doors[k] is Dictionary: o.append([k, d.doors[k].to, true])
	return o
func next_edge(a: String, b: String) -> Variant:
	var q := [[a, null]]
	var got := {a: true}
	while not q.is_empty():
		var c = q.pop_front()
		if c[0] == b: return c[1]
		for e in edges(c[0]):
			if not got.has(e[1]):
				got[e[1]] = true
				q.append([e[1], c[1] if c[1] != null else e])
	return null
func path(to: Vector2i, on: bool, through := false) -> Array:
	var here := Vector2i(g.player.x, g.player.y)
	var from := {here: here}
	var q := [here]
	var warps: Dictionary = g.world.def.get("warps", {})
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var e: Vector2i = c + d
			if from.has(e): continue
			var hit: bool = e == to
			if not hit and (not (g.walkable(e.x, e.y) or (through and g.npc_at(e.x, e.y) != null) or (through and g.D.tiles[g.tile_at(e.x, e.y)] in ["bramble", "boulder", "mist", "deepwater"])) or warps.has("%d,%d" % [e.x, e.y])): continue
			if hit and on and not g.walkable(e.x, e.y): continue
			from[e] = c
			if hit:
				var p := [e]
				while c != here:
					p.push_front(c)
					c = from[c]
				return p
			q.append(e)
	return []
func wander() -> void:
	var gl := goal()
	if gl.is_empty():
		log_("STORY DONE")
		await fr(30)
		await shot("after")
		done = true
		return
	var a: String = g.world.area
	if hurt() and not g.world.indoor and not g.calm.on:
		var sh: Variant = shrine_here()
		if sh != null: gl = {"area": a, "x": sh.x, "y": sh.y, "on": false}
	await once("area_" + a)
	var to := Vector2i(gl.x, gl.y)
	var on: bool = gl.on
	if a != gl.area:
		var e: Variant = next_edge(a, gl.area)
		if e == null:
			log_("NO ROUTE %s to %s" % [a, gl.area])
			await fr(60)
			return
		var s: PackedStringArray = e[0].split(",")
		to = Vector2i(int(s[0]), int(s[1]))
		on = not e[2]
	var p := path(to, on)
	if p.is_empty():   # someone or something is in the way: go up to it and deal with it
		var q := path(to, on, true)
		for i in q.size():
			if not g.walkable(q[i].x, q[i].y):
				p = q.slice(0, i + 1)
				on = false
				var who = g.npc_at(q[i].x, q[i].y)
				if who == null:
					var r: String = g.field_ring(g.D.tiles[g.tile_at(q[i].x, q[i].y)])
					if not has_ring(r) and r != fetch:
						fetch = r
						log_("needs a %s spirit first" % r)
						return
				var w: String = "in the way: " + (str(who.id) if who != null else g.D.tiles[g.tile_at(q[i].x, q[i].y)]) + " " + a
				if not seen.has(w): log_(w)
				seen[w] = true
				break
	if p.is_empty():
		log_("NO PATH in %s to %s from %d,%d" % [a, to, g.player.x, g.player.y])
		await fr(30)
		return
	var here := Vector2i(g.player.x, g.player.y)
	if style == "keys":
		var d: Vector2i = p[0] - here
		var nm: String = {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}[d]
		if p.size() == 1 and not on:
			if g.player.facing != nm: await key(nm, 1)
			await fr(2)
			if ready_() and g.player.facing == nm: await key("a")
			return
		kd(nm, true)
		for i in 60:
			await fr(1)
			if Vector2i(g.player.x, g.player.y) != here or g.busy or g.tb != null or g.mode != "world": break
		kd(nm, false)
		for i in 20:
			if not g.player.moving: break
			await fr(1)
		return
	# click or tap the farthest bit of the way that can be seen
	var win: Vector2 = ui.get_viewport_rect().size
	var hit_ := false
	for i in range(p.size() - 1, -1, -1):
		var px: Vector2 = m.from_stage(m.w3d.ground_screen(p[i]))
		if px.x < 30 or px.y < 120.0 * ui.S or px.x > win.x - 30 or px.y > win.y - 60: continue
		if not ui.hot_at(px / ui.S).is_empty(): continue
		if style == "touch" and px.y > win.y * 0.45 and px.x < win.x * 0.5 and i > 0: continue   # the stick lives there
		if m.w3d.screen_cell(m.to_stage(px)) != p[i]: continue
		await press(px)
		hit_ = true
		if g.goal.is_empty() and not g.busy and g.tb == null and not g.player.moving: log_("click did nothing at %s way %s from %s" % [px, p[i], here])
		break
	if not hit_:
		log_("nothing to click: way %s from %s: hot %s cell %s" % [p[0], here, ui.hot_at(m.from_stage(m.w3d.ground_screen(p[0])) / ui.S).get("id", "-"), m.w3d.screen_cell(m.to_stage(m.from_stage(m.w3d.ground_screen(p[0]))))])
		await key({Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}[p[0] - here], 3)
	for i in 400:
		await fr(1)
		if g.goal.is_empty() and not g.player.moving: break
		if g.tb != null or g.busy or g.mode != "world" or not g.menus.is_empty(): break
	await fr(2)
# ------------------------------------------------ keep count
func watch() -> void:
	var b: bool = g.mode == "battle"
	if b and not was_battle:
		fights += 1
	if was_battle and not b:
		pass
	was_battle = b
	if g.world.is_empty(): return
	var key_ := "%s %s %s" % [g.world.area, str(g.G.flags.crests.keys()), str(g.G.flags.shards.keys())]
	if not seen.has("k" + key_):
		seen["k" + key_] = true
		log_("%s | party %s | mon %s | fights %d" % [key_, str(g.G.party.map(func(s): return "%s%d" % [s.id, s.lv])), str(g.G.mon), fights])
	var now := "%s %d %d %s %s %d %d" % [g.world.area, g.player.x, g.player.y, g.mode, str(g.tb == null), g.menus.size(), fights]
	if b and g.B != null: now += str(g.B.enemy.hp) + str(g.B.turn if g.B != null else 0)
	if now != last:
		last = now
		last_n = g.frame
	elif g.frame - last_n > 3600:
		log_("STUCK " + now)
		last_n = g.frame
		stuck += 1
		await shot("stuck%d" % stuck)
		if stuck > 6: done = true
