# opens photo mode all over the lands with random settings, and checks everything goes back as it was
extends Node
var m
var g
func _ready() -> void:
	await get_tree().process_frame
	m = load("res://main.tscn").instantiate()
	add_child(m)
	g = m.game
	var a := OS.get_cmdline_user_args()
	seed(int(a[0]) if a.size() else 1)
	var pl = load("res://tool/play.gd").new()
	pl.m = m
	pl.begin("komori", 11, 40)
	for i in 30: await get_tree().process_frame
	for i in 600:
		if g.mode == "world": break
		g.queued["a"] = true
		for k in 6: await get_tree().process_frame
	var n := 0
	var bad := 0
	var lost := 0
	var ids: Array = g.D.spirits.keys()
	for r in int(a[1]) if a.size() > 1 else 2:
		for area in g.D.areas:
			g.G.party.clear()
			for k in randi() % 5: g.G.party.append(g.make_spirit(ids[randi() % ids.size()], 12))
			if g.G.party.is_empty(): g.G.party.append(g.make_spirit("kohaku", 12))
			if randf() < 0.5: g.G.equip.blade = g.blades.LEGENDS.keys()[0]
			else: g.G.equip.erase("blade")
			var spot := Vector2i(-1, -1)
			var def: Dictionary = g.D.areas[area]
			g.G.area = area
			g.G.player = {"x": 1, "y": 1, "facing": "down"}
			g.setup_world()
			for k in 400:
				var p := Vector2i(randi() % int(g.world.w), randi() % int(g.world.h))
				if g.walkable(p.x, p.y) and not g.world.def.get("doors", {}).has("%d,%d" % [p.x, p.y]):
					spot = p
					break
			if spot.x < 0: continue
			g.G.player = {"x": spot.x, "y": spot.y, "facing": ["up", "down", "left", "right"][randi() % 4]}
			g.setup_world()
			g.day.set_hour(randf() * 24.0)
			g.weather.turn(["clear", "rain", "mist"][randi() % 3])
			g.mode = "world"
			for i in 6: await get_tree().process_frame
			g.queued["photo"] = true
			for i in 12: await get_tree().process_frame
			if not g.photo.on:
				lost += 1
				print("print NOT OPEN ", area, " ", spot, " busy ", g.busy, " menus ", g.menus.size(), " mode ", g.mode)
				for i in 200:
					g.queued["b"] = true
					await get_tree().process_frame
				continue
			for i in 6:
				var k: String = g.photo.rows()[randi() % 6]
				if g.photo.usable(k): g.photo.next(k)
				g.photo.turn(Vector2(randf_range(-2, 2), randf_range(-40, 40)))
				g.photo.pull(randf_range(0.6, 1.6))
				for j in 5: await get_tree().process_frame
				var c: Vector3 = m.w3d.cam.position
				if not c.is_finite() or c.y < 0.2:
					bad += 1
					print("print CAMERA ", area, c)
			for q in g.photo.spots:
				if q != null and not g.walkable(floori(q.x), floori(q.y)): bad += 1; print("print SPOT ", area, " ", q)
			g.queued["b"] = true
			for i in 40: await get_tree().process_frame
			n += 1
			var w = m.w3d
			if g.photo.on or not g.menus.is_empty() or g.busy or w.posing or not w.mates.is_empty() or not w.me.visible or w.me.pose != "" or (w.pal and not w.pal.visible) or absf(w.cam.rotation_degrees.x + w.PITCH) > 0.1 or absf(w.cam.rotation.y) > 0.001:
				bad += 1
				print("print LEFT ", area, " ", [g.photo.on, g.menus.size(), g.busy, w.posing, w.mates.size(), w.me.visible, w.me.pose, w.cam.rotation_degrees])
	print("print photos ", n, " bad ", bad, " not opened ", lost)
	get_tree().quit()
