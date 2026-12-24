# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Photo mode: the world holds still, you and your spirits pose, and the camera is yours.
extends RefCounted

var g
var on := false
var yaw := 0.0            # where the camera stands round you, 0 = the usual side
var tilt := 50.0          # degrees down from level
var near := 1.0           # 1 = as far off as usual
var want := Vector3(0, 50, 1)   # yaw, tilt, near: what the camera glides to
var shift := Vector2.ZERO # the middle of the group, from where you stand
var spots := []           # where each spirit of the team stands
var quarter := 0          # which way "beside you" lies
var touched := false      # you chose how close to stand
var snap := false         # the picture is being taken: only its frame is drawn
var flash := 0.0
var leaving := false
var n_taken := 0
var set_ := {"you": 0, "pals": 0, "who": 0, "look": 0, "frame": 0, "film": 0}

const YOU := [["Stand", ""], ["Wave", "wave"], ["Cheer", "cheer"], ["Bow", "bow"], ["Sit", "sit"], ["Draw", "draw"]]
const PALS := [["Relax", ""], ["Hop", "hop"], ["Roar", "roar"], ["Nap", "nap"]]
const LOOK := ["At you", "Ahead", "Together"]
const FRAME := ["No frame", "Print", "Postcard"]
const FILM := ["Natural", "Dreamy", "Golden", "Ink"]


func rows() -> Array:
	return ["you", "pals", "who", "look", "frame", "film"]


func who_list() -> Array:
	var p: Array = g.G.get("party", [])
	if p.is_empty() or g.world.get("no_pal", false): return ["Just you", "No one"]
	var o := ["You two"]
	if p.size() > 1: o.append("All of you")
	return o + ["Just you", "No one"]


func you_list() -> Array:
	return YOU if g.blades.worn() != "" else YOU.slice(0, 5)


func count(k: String) -> int:
	match k:
		"you": return you_list().size()
		"pals": return PALS.size()
		"who": return who_list().size()
		"look": return LOOK.size()
		"frame": return FRAME.size()
	return FILM.size()


func word(k: String) -> String:
	var i: int = set_[k] % count(k)
	match k:
		"you": return you_list()[i][0]
		"pals": return PALS[i][0]
		"who": return who_list()[i]
		"look": return LOOK[i]
		"frame": return FRAME[i]
	return FILM[i]


func idx(k: String) -> int:
	return set_[k] % count(k)


# Which of the two rows of things can matter right now.
func usable(k: String) -> bool:
	var w := word("who")
	if k == "you": return w != "No one"
	if k == "pals": return w in ["You two", "All of you"]
	if k == "look": return w != "No one"
	return true


func next(k: String, d := 1) -> void:
	set_[k] = posmod(idx(k) + d, count(k))
	g.sfx("blip")


func you_pose() -> String:
	return you_list()[idx("you")][1]


func pal_pose() -> String:
	return PALS[idx("pals")][1]


# Everyone finds a place beside you as the camera sees it, on ground they can
# stand on, and out of the tall grass where there is a choice.
func _places() -> void:
	spots = []
	quarter = roundi(want.x / (PI / 2.0)) if not leaving else 0
	var p: Vector2 = g.at_px(g.player) / 16.0
	var n: int = g.G.get("party", []).size()
	var taken := [p]
	for i in n:
		var best = null
		for deep in [false, true]:
			if best != null: break
			for o in [Vector2(-0.92, 0.10), Vector2(0.92, 0.10), Vector2(-1.75, -0.10), Vector2(1.75, -0.10), Vector2(-0.47, 1.0), Vector2(0.47, 1.0), Vector2(-2.55, 0), Vector2(2.55, 0),
					Vector2(-0.62, -0.95), Vector2(0.62, -0.95), Vector2(-1.6, -1.1), Vector2(1.6, -1.1), Vector2(0, -1.3), Vector2(0, 1.3)]:
				var c: Vector2 = p + o.rotated(-quarter * PI / 2.0)
				var x := floori(c.x)
				var y := floori(c.y)
				if not g.walkable(x, y) or g.world.def.get("doors", {}).has("%d,%d" % [x, y]): continue
				if not deep and g.tile_at(x, y) == g.TID.tallgrass: continue
				var free := true
				for q in taken: if q.distance_to(c) < 0.80: free = false
				for a in g.world.npcs: if not a.hidden and (g.at_px(a) / 16.0).distance_to(c) < 1.15: free = false
				if free:
					best = c
					break
		spots.append(best)
		if best != null: taken.append(best)


func open() -> void:
	if on or g.world.is_empty(): return
	on = true
	leaving = false
	yaw = 0.0
	tilt = 50.0
	near = 1.0
	want = Vector3(0.0, 21.0 if not g.world.indoor else 32.0, 0.62)
	g.popup = null
	touched = false
	_places()
	var m := {"kind": "photo", "title": "Photo", "rows": [], "items": [], "cols": 1, "cur": 0, "cancel": false, "mon": false, "note": "", "pick": -1, "scroll": 0.0, "born": g.frame, "look": -1}
	g.menus.append(m)
	g.sfx("select")
	while true:
		await g.tick
		if snap: continue
		var d := Vector2(float(g.held.get("right", false)) - float(g.held.get("left", false)), float(g.held.get("down", false)) - float(g.held.get("up", false)))
		if d != Vector2.ZERO: turn(d * Vector2(0.030, -0.55))
		for i in 6: if g.is_pressed("k%d" % (i + 1)) and usable(rows()[i]): next(rows()[i])
		if g.is_pressed("a"): await take()
		if leaving or g.any_pressed(["b", "start", "photo"]): break
	leaving = true
	g.sfx("blip")
	want = Vector3(0.0, 50.0, 1.0)
	yaw = wrapf(yaw, -PI, PI)
	for i in 16: await g.tick
	g.menus.erase(m)
	on = false
	leaving = false


func turn(d: Vector2) -> void:
	want.x += d.x
	if g.world.indoor: want.x = clampf(want.x, -0.75, 0.75)
	want.y = clampf(want.y + d.y, 24.0 if g.world.indoor else 5.0, 58.0)


func pull(k: float) -> void:
	touched = true
	want.z = clampf(want.z * k, 0.34, 1.35)


func step(dt: float) -> void:
	var e := 1.0 - exp(-dt * (9.0 if not leaving else 12.0))
	yaw = lerpf(yaw, want.x, e)
	tilt = lerpf(tilt, want.y, e)
	near = lerpf(near, want.z, e)
	if not leaving and absf(want.x / (PI / 2.0) - quarter) > 0.62: _places()
	flash = maxf(0.0, flash - dt * 2.6)


func place() -> String:
	var w: String = g.nice(g.region)
	if g.world.indoor:
		var t: String = g.world.area.split("_")[0].capitalize()
		return w if w.contains(t) else "%s, %s" % [w, t]
	return "%s, %s" % [w, ["morning", "midday", "evening", "lantern night"][g.day.phase()]]


# Wait for a clean picture, then hand it over.
func take() -> void:
	if snap: return
	snap = true
	var main = g.ui.main
	main.sharp = true
	for i in 4: await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im: Image = g.get_viewport().get_texture().get_image()
	snap = false
	main.sharp = false
	main.settle = 40
	flash = 1.0
	n_taken += 1
	g.sfx("shutter")
	if im == null or im.is_empty():
		_say("That one didn't come out. Try again.")
		return
	if im.get_format() != Image.FORMAT_RGB8: im.convert(Image.FORMAT_RGB8)
	var t := Time.get_datetime_dict_from_system()
	var name_ := "kizuna-%04d%02d%02d-%02d%02d%02d.jpg" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	if OS.has_feature("web"):
		var jpg := im.save_jpg_to_buffer(0.92)
		if JavaScriptBridge.eval("typeof window.kzPhoto === 'function'", true):
			g.ui.let_go()
			JavaScriptBridge.eval("window.kzPhoto('%s','%s')" % [Marshalls.raw_to_base64(jpg), name_], true)
		else:
			JavaScriptBridge.download_buffer(jpg, name_, "image/jpeg")
		return
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir == "" or not DirAccess.dir_exists_absolute(dir): dir = OS.get_user_data_dir()
	dir = dir.path_join("Kizuna")
	DirAccess.make_dir_recursive_absolute(dir)
	_say("Saved to your pictures." if im.save_jpg(dir.path_join(name_), 0.92) == OK else "It couldn't be saved here.")


func _say(t: String) -> void:
	g.popup = {"text": t, "start": g.frame, "until": g.frame + 110, "plain": true}
