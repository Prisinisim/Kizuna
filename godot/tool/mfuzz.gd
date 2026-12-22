# A wanderer with all three masks: swims, glides, sneaks and swaps at random. godot --headless res://tool/mfuzz.tscn -- ticks seed
extends Node
var g
var rng := RandomNumberGenerator.new()
class Screen:
	var wide := true
	var quality := 2
	func pages(t: String, _w: String) -> Array: return [t]
	func set_quality(_q) -> void: pass
func step() -> void: g._physics_process(1.0 / 60.0)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var sc := GDScript.new()
	sc.source_code = "extends \"res://game.gd\"\nfunc main_loop() -> void: pass\n"
	sc.reload()
	g = sc.new()
	add_child(g)
	g.set_physics_process(false)
	g.ui = Screen.new()
	g.D = g.D.duplicate(true)
	rng.seed = int(a[1])
	for i in 40: step()
	g.new_game()
	g.G.flags.intro_done = true
	g.G.party.append(g.make_spirit(g.D.partner, 60))
	g.D.encounter_chance = 0.0
	for k in g.D.areas:
		g.D.areas[k].roam = []
		for n in g.D.areas[k].npcs:
			if n.has("trainer"): g.G.flags.beaten[n.id] = true
	g.G.flags.kaito_beaten = true
	g.G.masks = ["kite", "kappa", "rabbit"]
	for f in g.D.items: g.G.bag[f] = 9
	var starts := [["kawase", 8, 23, "kappa"], ["fuuga", 3, 18, "kite"], ["hotaru", 3, 15, "rabbit"], ["tenku", 20, 24, "kite"], ["komori", 9, 22, "rabbit"], ["komori_quarry", 6, 3, "kite"], ["komori_pond", 10, 9, "kappa"]]
	var seen := {}; var wet := 0; var flew := 0; var bad := 0; var stuck := 0; var woke := 0; var last := 0; var swaps := 0; var was_fly := false
	var looped := false; var fights := 0
	var n := int(a[0])
	for i in n:
		if i % (n / 21) == 0 and not g.busy and g.masks.fly == null and g.menus.is_empty() and g.tb == null:
			var s: Array = starts[(i / (n / 21)) % starts.size()]
			g.G.area = s[0]; g.G.player = {"x": s[1], "y": s[2], "facing": "left"}; g.G.mask = s[3]
			g.setup_world(); g.mode = "world"
			if not looped: g.world_loop(); looped = true
		if i % 23 == 0:
			for d in ["up", "down", "left", "right"]: g.set_held(d, false)
			var c = ["up", "down", "left", "right"]
			for k in rng.randi_range(1, 2): g.set_held(c[rng.randi() % 4], true)
		if rng.randf() < 0.06: g.queued["a"] = true
		if rng.randf() < 0.025: g.queued["b"] = true
		if rng.randf() < 0.004: g.queued["mask"] = true; swaps += 1
		step()
		seen[g.world.area] = seen.get(g.world.area, 0) + 1
		if g.mode == "battle":
			fights += 1
			last = i
			if i % 5 == 0: g.queued["a"] = true
			continue
		if g.masks.swimming(): wet += 1
		var fl: bool = g.masks.fly != null
		if fl and not was_fly: flew += 1
		was_fly = fl
		if not g.busy and not fl:
			last = i
			var t: int = g.tile_at(g.player.x, g.player.y)
			if g.D.solid.has(t) and not g.masks.opens(t):
				bad += 1
				if bad < 6: print("print BAD ", g.world.area, " ", g.player.x, ",", g.player.y, " ", g.D.tiles[t], " mask ", g.G.mask)
		if i - last > 4000:
			stuck += 1; print("print STUCK ", g.world.area, " ", g.player.x, ",", g.player.y, " tb ", g.tb, " menus ", g.menus.size()); break
		if i % 5000 == 4999: # save and load in the middle of it all
			if not g.busy and not fl:
				var p := Vector2i(g.player.x, g.player.y); g.save_game(); g.load_game()
				if Vector2i(g.G.player.x, g.G.player.y) != p: print("print moved by loading ", g.G.area, p, g.G.player)
	print("print seen ", seen); print("print wet ", wet, " flights ", flew, " bad ", bad, " stuck ", stuck, " woken ", g.G.flags.woken.keys(), " party ", g.G.party.size(), "+", g.G.storage.size(), " swaps ", swaps, " fight ticks ", fights)
	get_tree().quit()
