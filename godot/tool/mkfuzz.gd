# opens Your look again and again and presses keys and buttons at random; it must always close, and keep or undo
extends Node
var m
var g
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[0]) if a.size() else 1)
	await get_tree().process_frame
	m = load("res://main.tscn").instantiate()
	add_child(m)
	g = m.game
	for i in 60: await get_tree().process_frame
	g.new_game()
	g.G.flags.intro_done = true
	g.G.party.append(g.make_spirit("kohaku", 5))
	g.setup_world()
	var kept := 0
	var undone := 0
	var seen := {}
	for r in int(a[1]) if a.size() > 1 else 30:
		g.fade = 0.0
		var before: Dictionary = g.G.look.duplicate()
		var held: bool = g.busy
		var done := [false]
		_go(done)
		for i in 5: await get_tree().process_frame
		var n := 0
		while not done[0] and n < 4000:
			n += 1
			if randf() < 0.35:
				var k: String = ["up", "down", "left", "right", "a", "select", "k1", "k2", "k3", "k4", "turnl", "turnr", "b", "surprise"][randi() % (12 if n < 200 else 14)]
				if k == "surprise": g.maker.surprise()
				else: g.queued[k] = true
			for row in Hero.ALL:
				if Hero.at(row, g.G.look.get(row, "?")) < 0: print("print BAD LOOK ", g.G.look)
				seen[row + g.G.look[row]] = true
			await get_tree().process_frame
		if n >= 4000: print("print STUCK ", r, " row ", g.maker.row, " tab ", g.maker.tab, " on ", g.maker.on, " mode ", g.mode, " frame ", g.frame, " still ", m.still, " mirror ", m.mirror.busy, " act ", g.menus, " held ", g.held, " fade ", g.fade)
		if g.G.look == before: undone += 1
		else: kept += 1
		if g.busy != held or g.maker.on or g.maker.cheer or not g.menus.is_empty() or g.mode != "world": print("print LEFT ", g.busy, g.maker.on, g.menus, g.mode)
		if Hero.look != g.G.look: print("print DIFFER")
	var all := 0
	for row in Hero.ALL: all += Hero.ALL[row].size()
	print("print done kept ", kept, " undone ", undone, " choices seen ", seen.size(), " of ", all)
	get_tree().quit()
func _go(done: Array) -> void:
	await g.maker.open(false)
	done[0] = true
