# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# The mirror: choose how you look, before a new journey or any time from the menu.
# Every choice shows on you at once; fingers, mouse and keys all reach everything.
extends RefCounted

const TABS := [["Face", "head", ["skin", "face", "eyes"]], ["Hair", "wind", ["hair", "tone"]], ["Clothes", "armor", ["outfit", "cloth", "sash"]], ["Extras", "star", ["wear", "mark"]]]
# what the camera looks at for each: how high, and how much above and below
const VIEW := [Vector2(1.10, 0.52), Vector2(1.08, 0.70), Vector2(0.80, 0.98), Vector2(1.08, 0.58)]

var g
var on := false
var first := false          # before a new journey, not from the menu
var tab := 0
var row := 0                # -1 the tabs, then the rows of this tab, then the buttons at the foot
var btn := 1                # which of those buttons: 0 surprise, 1 done
var yaw := 0.22
var spin := 0.0
var eye := Vector2(0.80, 0.98)
var free := Rect2(0, 0, 1, 1)   # the part of the window the card leaves for you to stand in
var per := {}               # how many choices stand side by side in each row, told by the ui
var cheer := false
var keyed := false          # the keys were used last, so show where they are
var hop := 0.0              # a little bounce when something changes
var was := {}


func rows() -> Array:
	return TABS[tab][2]


func open(new_one := false) -> void:
	first = new_one
	on = true
	was = g.G.look.duplicate()
	tab = 0
	row = 0
	btn = 1
	yaw = 0.22
	cheer = false
	keyed = false
	eye = Vector2(0.80, 0.98)
	var held_up: bool = g.busy
	g.busy = true
	g.mode = "maker"
	var m := {"kind": "maker", "title": "Your look", "rows": [], "items": [], "cols": 1, "cur": 0, "cancel": false, "mon": false, "note": "", "pick": -1, "scroll": 0.0, "born": g.frame, "look": -1, "act": ""}
	g.menus.append(m)
	for i in 14:
		g.fade = 1.0 - (i + 1) / 14.0
		await g.tick
	var keep := true
	while true:
		await g.tick
		spin = lerpf(spin, float(g.held.get("turnr", false)) - float(g.held.get("turnl", false)), 0.3)
		yaw += spin * 0.07
		if m.act != "":
			var a: String = m.act
			m.act = ""
			if a == "done": break
			if a == "back":
				keep = false
				break
			if a == "surprise": surprise()
		for i in 4: if g.is_pressed("k%d" % (i + 1)): go_tab(i)
		if g.any_pressed(["up", "down", "left", "right", "a"]): keyed = true
		if g.is_pressed("up"): _up()
		elif g.is_pressed("down"): _down()
		elif g.is_pressed("left"): _side(-1)
		elif g.is_pressed("right"): _side(1)
		elif g.is_pressed("select"): go_tab((tab + 1) % 4)
		elif g.is_pressed("a"):
			if row < rows().size(): _down()
			elif btn == 0: surprise()
			else: break
		elif g.is_pressed("b"):
			if not first:
				keep = false
				break
			row = rows().size()
			btn = 1
	if keep:
		g.sfx("levelup")
		cheer = true
		for i in 34: await g.tick
	else:
		g.sfx("blip")
		g.G.look = was
		show_()
	for i in 12:
		g.fade = (i + 1) / 12.0
		await g.tick
	g.menus.erase(m)
	on = false
	if keep and g.G.look != was or first: await g.ui.main.mirror.take(true)
	g.mode = "world"
	g.busy = held_up
	if not first:
		for i in 3: await g.tick
		for i in 12:
			g.fade = 1.0 - (i + 1) / 12.0
			await g.tick


func go_tab(i: int) -> void:
	if i == tab: return
	tab = i
	row = clampi(row, -1, rows().size())
	if row >= 0 and row < 9: row = 0
	g.sfx("blip")


func turn(by: float) -> void:
	yaw += by


func pick(k: String, i: int) -> void:
	var all: Array = Hero.ALL[k]
	i = clampi(i, 0, all.size() - 1)
	if g.G.look[k] == all[i][0]: return
	g.G.look[k] = all[i][0]
	hop = 1.0
	g.sfx("blip")
	show_()


func surprise() -> void:
	var o := Hero.surprise()
	while o == g.G.look: o = Hero.surprise()
	g.G.look = o
	hop = 1.0
	g.sfx("select")
	show_()


# Put it on wherever you are being drawn.
func show_() -> void:
	Hero.look = g.G.look
	var main = g.ui.main
	for a in [main.w3d.me, main.arena.sam]:
		if is_instance_valid(a): a.restyle()


func _at(k: String) -> int:
	return maxi(Hero.at(k, g.G.look[k]), 0)


func _up() -> void:
	var n: int = rows().size()
	if row >= 0 and row < n:
		var k: String = rows()[row]
		if _at(k) >= per.get(k, 6):
			pick(k, _at(k) - per[k])
			return
	if row > -1:
		row -= 1
		g.sfx("blip")


func _down() -> void:
	var n: int = rows().size()
	if g.is_pressed("down") and row >= 0 and row < n:
		var k: String = rows()[row]
		var p: int = per.get(k, 6)
		var last: int = Hero.ALL[k].size() - 1
		if _at(k) / p < last / p:
			pick(k, mini(_at(k) + p, last))
			return
	if row < n:
		row += 1
		if row == n: btn = 1
		g.sfx("blip")


func _side(d: int) -> void:
	var n: int = rows().size()
	if row == -1: go_tab(posmod(tab + d, 4))
	elif row == n:
		btn = clampi(btn + d, 0, 1)
		g.sfx("blip")
	else:
		var k: String = rows()[row]
		pick(k, posmod(_at(k) + d, Hero.ALL[k].size()))


# ------------------------------------------------------------------ you, in front of the camera
func pose(a: Actor, dt: float) -> void:
	hop = maxf(0.0, hop - dt * 3.2)
	a.want_yaw = yaw
	a.turn = 14.0
	a.lift = 0.055 * sin(hop * PI) if hop < 1.0 else 0.0
	a.pose = "cheer" if cheer else ""


func frame(cam: Camera3D, at: Vector3, vp: Vector2, dt: float) -> void:
	var v: Vector2 = VIEW[tab] if not cheer else Vector2(0.86, 1.05)
	eye = eye.lerp(v, 1.0 - exp(-dt * 7.0))
	var fov := 26.0
	var asp := vp.x / vp.y
	var room := free
	if cheer:   # the card is gone: all of you, in the middle
		room = Rect2(0, 0, 1, 1)
		eye = v
	var tall := maxf(2.0 * eye.y / room.size.y, 1.30 * minf(1.0, eye.y / 0.6) / (room.size.x * asp))
	var c := room.get_center()
	var d := tall / 2.0 / tan(deg_to_rad(fov / 2.0))
	var b := Basis(Vector3.RIGHT, -0.10)
	cam.set_perspective(fov, 0.4, 60.0)
	cam.transform = Transform3D(b, at + Vector3(0, eye.x, 0) + b * Vector3((0.5 - c.x) * tall * asp, (c.y - 0.5) * tall, d))
