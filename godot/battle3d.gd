# Kizuna - Spirit Samurai. (c) 2026 Prisinisim. All rights reserved.
# The fights and the title picture: a little stage for each place, seen from behind
# your shoulder. game.gd runs the fight; this node only acts it out.
extends Node3D

const ME := {"tall": [Vector3(-0.92, 0, 1.25), Vector3(0.86, 0, 1.35), Vector3(0.10, 0, -2.0)],
	"wide": [Vector3(-1.75, 0, 0.45), Vector3(-0.42, 0, 1.05), Vector3(1.40, 0, -1.55)]}
const C := {"fire": Color(1.0, 0.56, 0.16), "water": Color(0.36, 0.72, 1.0), "wind": Color(0.55, 0.95, 0.72), "earth": Color(0.80, 0.60, 0.38), "sky": Color(0.75, 0.62, 1.0)}
# mood, sky colours, how high the hills stand, ground picture, grass colour
const SETS := {
	"komori": {"mood": "day", "up": Color("#a9d3c4"), "low": Color("#dfeccb"), "ha": Color("#b9d7b0"), "hb": Color("#93c283"), "hills": 0.5, "clouds": 0.1, "wood": Color("#7fb068"), "far": Color("#8fb873"), "map": "arena", "grass": Color(1, 1, 1)},
	"tsurugi": {"mood": "day", "up": Color("#6fb0dc"), "low": Color("#f3e6d2"), "ha": Color("#b9a9b4"), "hb": Color("#b98a68"), "hills": 1.25, "clouds": 0.6, "wood": Color("#b9774a"), "far": Color("#c4a06c"), "map": "arena_open", "grass": Color(1.06, 0.98, 0.86)},
	"hotaru": {"mood": "golden", "up": Color("#7f9fd2"), "low": Color("#ffdca6"), "ha": Color("#d6a894"), "hb": Color("#b98e56"), "hills": 0.8, "clouds": 0.8, "wood": Color("#b79a4c"), "far": Color("#cbae68"), "map": "arena_open", "grass": Color(1.10, 0.98, 0.80)},
	"kawase": {"mood": "day", "up": Color("#58a9e2"), "low": Color("#dcf3f6"), "ha": Color("#a5cade"), "hb": Color("#7fb7b4"), "hills": 0.7, "clouds": 0.8, "wood": Color("#7fae98"), "far": Color("#7fc4cf"), "map": "arena_shore", "grass": Color(0.94, 1.02, 1.0)},
	"fuuga": {"mood": "day", "up": Color("#5fa2de"), "low": Color("#e2eff6"), "ha": Color("#a9bfdb"), "hb": Color("#7fa58e"), "hills": 1.6, "clouds": 0.9, "wood": Color("#86ad72"), "far": Color("#9cc07c"), "map": "arena_open", "grass": Color(0.98, 1.04, 0.90)},
	"tenku": {"mood": "dusk", "up": Color("#5a57a8"), "low": Color("#f4c3c9"), "ha": Color("#a58fc6"), "hb": Color("#75689f"), "hills": 1.3, "clouds": 0.9, "wood": Color("#7a6fae"), "far": Color("#8b86b8"), "map": "arena", "grass": Color(0.86, 0.96, 1.06)},
	"shrine": {"mood": "dusk", "up": Color("#3f2f73"), "low": Color("#c99ad8"), "ha": Color("#7d63ab"), "hb": Color("#54427f"), "hills": 1.0, "clouds": 1.0, "wood": Color("#54427f"), "far": Color("#5d4b88"), "map": "arena", "grass": Color(0.80, 0.86, 1.02)},
	"night": {"mood": "night", "up": Color("#141d46"), "low": Color("#4b4a86"), "ha": Color("#2f3a6b"), "hb": Color("#1f2b4c"), "hills": 0.7, "clouds": 0.5, "wood": Color("#1c2947"), "far": Color("#22304f"), "map": "arena", "grass": Color(0.9, 1.0, 1.0)},
	"title": {"mood": "day", "up": Color("#5aa6de"), "low": Color("#e7f1f5"), "ha": Color("#b4c8de"), "hb": Color("#8fb6cc"), "hills": 1.35, "clouds": 0.8, "wood": Color("#8dba86"), "far": Color("#a4c78e"), "map": "arena_open", "grass": Color(1, 1, 1)},
}

var game = null
var ui = null
var cam: Camera3D
var set_name_ := ""
var holder: Node3D
var fx: Fx
var sky: MeshInstance3D
var sky_mat: ShaderMaterial
var sam: Actor
var pal: Actor
var foe: Actor
var foe_id := ""
var foe_calm := false
var pal_id := ""
var sit: Actor
var quality := 2
var crop := 1.0         # how much of the height is drawn, from the top
var clock := 0.0
var next_petal := 0.0
var seen_fx = null
var shake := 0.0
var flashes := {}
var wf := Vector3.FORWARD


func _ready() -> void:
	cam = Camera3D.new()
	add_child(cam)


# ------------------------------------------------------------------ building a stage
func build(n: String) -> void:
	set_name_ = n
	if holder: holder.queue_free()
	holder = Node3D.new()
	add_child(holder)
	sam = null; pal = null; foe = null; sit = null
	foe_id = ""; pal_id = ""
	var s: Dictionary = SETS[n]
	Look.mood(s.mood)
	sky = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	sky.mesh = qm
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("nz", load("res://art/gnoise.png"))
	for k in [["up", s.up], ["lowc", s.low], ["hill_a", s.ha], ["hill_b", s.hb], ["wood", s.wood], ["farc", s.far]]:
		sky_mat.set_shader_parameter(k[0], Vector3(k[1].r, k[1].g, k[1].b))
	sky_mat.set_shader_parameter("hills", s.hills)
	sky_mat.set_shader_parameter("clouds", s.clouds)
	sky_mat.set_shader_parameter("trees", 0.0 if n == "kawase" else 1.0)
	sky.material_override = sky_mat
	sky.extra_cull_margin = 100.0
	holder.add_child(sky)
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 40)
	var gr := MeshInstance3D.new()
	gr.mesh = pm
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/ground.gdshader")
	gm.set_shader_parameter("nz", load("res://art/gnoise.png"))
	var gt: Color = s.grass
	for k in [["grass_a", Color(0.26, 0.47, 0.15)], ["grass_b", Color(0.43, 0.64, 0.24)]]:
		gm.set_shader_parameter(k[0], Color(k[1].r * gt.r, k[1].g * gt.g, k[1].b * gt.b))
	gm.set_shader_parameter("farc", Vector4(s.far.r, s.far.g, s.far.b, 1.0))
	gr.material_override = gm
	gr.position = Vector3(0, 0, -7)
	holder.add_child(gr)
	Look.ground_map(load("res://art/%s.png" % s.map), Rect2(-20, -20, 40, 40))
	dress(n, gt)
	fx = Fx.new().setup(200)
	holder.add_child(fx)
	seen_fx = null


# Coming back to a stage that is still standing.
func relight() -> void:
	if set_name_ == "": return
	var s: Dictionary = SETS[set_name_]
	Look.mood(s.mood)
	Look.ground_map(load("res://art/%s.png" % s.map), Rect2(-20, -20, 40, 40))


# leaf colours: one for everywhere, some places have their own
const LEAF := {"tree": Color(0.33, 0.60, 0.16), "pine": Color(0.20, 0.47, 0.18), "bamboo": Color(0.42, 0.68, 0.19), "bush": Color(0.31, 0.60, 0.16), "maple": Color(1.02, 0.36, 0.08), "cherry": Color(1.08, 0.80, 0.91)}
const LEAF_AT := {"tsurugi": {"tree": Color(0.62, 0.58, 0.15)}, "hotaru": {"tree": Color(0.72, 0.56, 0.16)}, "tenku": {"pine": Color(0.17, 0.39, 0.25), "cherry": Color(1.08, 0.98, 1.05)}, "shrine": {"bamboo": Color(0.34, 0.52, 0.30), "pine": Color(0.17, 0.36, 0.26)}, "night": {"tree": Color(0.30, 0.56, 0.24)}, "fuuga": {"tree": Color(0.46, 0.72, 0.20)}}


func put(at: Dictionary, n: String, x: float, z: float, yaw := 0.0, sc := 1.0, tint := Color.WHITE) -> void:
	for k in LEAF:
		if n.begins_with(k):
			var c: Color = LEAF_AT.get(set_name_, {}).get(k, LEAF[k])
			var v := 0.94 + 0.12 * fposmod(x * 7.3 + z * 3.1, 1.0)
			tint = Color(c.r * v, c.g * v, c.b * v)
	if not at.has(n): at[n] = [[], []]
	at[n][0].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), Vector3(x, 0, z)))
	at[n][1].append(tint)


func dress(n: String, gt: Color) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(n)
	var at := {}
	var W3 := preload("res://world3d.gd")
	var trees: Array = {"komori": ["bamboo1", "bamboo2"], "tsurugi": ["maple1", "maple2", "tree1"], "hotaru": ["tree1", "cherry1"], "kawase": ["pine1", "pine2"], "fuuga": ["pine1", "pine2"], "tenku": ["pine2", "cherry2", "maple1"], "shrine": ["bamboo1", "pine2", "bamboo2"], "night": ["cherry1", "tree1", "tree2"], "title": ["cherry1", "pine1"]}[n]
	var tint := {"cherry1": Color(1, 1, 1), "maple1": Color(1, 1, 1)}
	if n == "title":
		put(at, "torii", 0, -1.9, 0, 1.10)
		put(at, "cherry1", -2.75, -2.5, 0.5, 1.75)
		put(at, "cherry2", -4.6, -4.8, 1.5, 1.7)
		put(at, "pine1", 2.95, -3.1, 0.4, 1.75)
		put(at, "pine2", 5.0, -5.6, 2.0, 1.7)
		for q in [[-6.2, -2.0], [7.0, -2.8], [-8.0, -5.0], [9.0, -6.0]]: put(at, "tree1", q[0], q[1], r.randf() * 6.0, 1.3)
		put(at, "toro", -2.0, -0.7, 0, 0.9)
		put(at, "toro", 2.05, -0.7, 0, 0.9)
		for i in 7: put(at, ["step", "slab"][0], 0.28 * sin(i * 1.4), 1.5 - i * 1.25, i * 1.3, 1.0)
		put(at, "boulder", -1.95, 1.0, 0.4, 0.6)
		put(at, "rock1", 1.95, 0.9, 1.4, 1.1)
		put(at, "petals1", -1.4, 1.2, 0.3)
		put(at, "petals2", 1.5, -0.4, 1.1)
		grass_ring(at, r, gt, func(x, z): return absf(x) > 1.35 + 0.25 * sin(z * 2.0), 1.0)
	else:
		# a ring of trees that thickens toward the back
		var cnt := 46 if n in ["komori", "shrine"] else 17
		for i in cnt:
			var a := r.randf_range(-1.75, 1.75)
			var d := r.randf_range(5.2, 9.5) if n in ["komori", "shrine"] else r.randf_range(6.2, 11.0)
			var x := sin(a) * d * 1.05
			var z := -cos(a) * d * 0.92 + 0.4
			if n == "kawase" and absf(a) < 0.95: continue
			if n in ["hotaru", "fuuga"] and absf(a) < 0.55 and d < 9.0: continue
			if n == "shrine" and absf(x) < 2.6: continue
			if n in ["tsurugi", "night", "tenku"] and absf(x) < 1.0: continue
			put(at, trees[i % trees.size()], x, z, r.randf() * TAU, r.randf_range(1.05, 1.5) if not n in ["komori", "shrine"] else r.randf_range(1.0, 1.35))
		if n in ["komori", "tenku", "shrine", "night", "hotaru"]:
			put(at, "toro", -2.75, -2.1, 0.2, 1.05)
			put(at, "toro", 3.05, -2.3, -0.2, 1.05)
		if n == "shrine":
			put(at, "shrine", 0, -6.4, 0, 2.0)
			put(at, "torii", 0, -4.3, 0, 1.1)
		if n == "night": 
			for i in 7: put(at, "fence", (i - 3) * 1.0 if absi(i - 3) > 0 else 99.0, -4.7 - 0.12 * absi(i - 3), 0, 1.0)
		if n == "fuuga":
			for q in [[-3.0, -2.6], [3.2, -3.0]]: put(at, "flag", q[0], q[1], 0, 1.5)
		if n == "tsurugi":
			put(at, "boulder", -3.0, -2.4, 0.2, 1.5)
			put(at, "boulder", 3.2, -3.0, 2.0, 1.8)
			put(at, "rock2", 2.5, -1.2, 1.0, 1.2)
		if n == "hotaru":
			for i in 26:
				var x := r.randf_range(-9, 9)
				put(at, "reed", x, r.randf_range(-8.5, -4.6), r.randf() * TAU, r.randf_range(0.9, 1.3), Color(1.25, 1.02, 0.55))
		if n == "kawase":
			for i in 12: put(at, "reed", r.randf_range(-7, 7), r.randf_range(-4.8, -4.0), r.randf() * TAU, r.randf_range(0.8, 1.1))
			put(at, "bridge", 4.6, -6.0, 0.0, 1.0)
		put(at, "boulder", -3.3, -0.1, 0.4, 1.05)
		put(at, "boulder", 3.5, 0.0, 1.9, 1.25)
		put(at, "rock1", -2.3, -3.2, 0.9, 1.2)
		put(at, "bush1", 3.9, -3.6, 0.9, 1.1)
		put(at, "bush2", -4.0, -3.4, 0.9, 1.1)
		if n == "tsurugi" or n == "tenku": put(at, "petals2", 1.2, -0.4, 0.8)
		if n == "night": put(at, "petals1", -1.2, -0.8, 0.8)
		grass_ring(at, r, gt, func(x, z): return Vector2(x / 1.12, z).length() > 3.7, 0.72 if n != "kawase" else 0.5)
	for k in at:
		var node = W3.batch_mesh(holder, k, at[k][0], at[k][1])
		if node: node.custom_aabb = AABB(Vector3(-30, -1, -30), Vector3(60, 12, 60))


func grass_ring(at: Dictionary, r: RandomNumberGenerator, gt: Color, ok: Callable, much: float) -> void:
	for zi in range(-9, 4):
		for xi in range(-10, 11):
			var x := xi + r.randf_range(-0.35, 0.35)
			var z := zi + r.randf_range(-0.35, 0.35)
			if not ok.call(x, z) or r.randf() > much or (set_name_ == "kawase" and z < -4.4): continue
			var v := r.randf_range(0.88, 1.1)
			put(at, ["grass1", "grass2", "grass3", "tall1"][r.randi() % (4 if z < -2.0 else 3)], x, z, r.randf() * TAU, 1.0, Color(gt.r * v, gt.g * v, gt.b * v))
			if r.randf() < 0.16: put(at, ["fl_white", "fl_pink", "fl_blue"][r.randi() % 3], x + 0.3, z, r.randf() * TAU)


# ------------------------------------------------------------------ every frame
func wanted() -> String:
	var B = game.B
	return "title" if B == null else ("night" if B.kind == "intro" else str(B.area).split("_")[0])


func update_view(dt: float) -> void:
	clock += dt
	var B = game.B
	var title: bool = B == null
	var want := wanted()
	if want != set_name_: build(want)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var wide: bool = vp.x > vp.y / crop * 1.05
	if title: act_title(dt, wide)
	else: act_fight(B, dt, wide)
	frame_cam(title, wide, vp, dt)
	ambient(dt)
	fx.animate(dt)


func shells() -> int:
	return [8, 12, 18][quality]


func act_title(dt: float, wide: bool) -> void:
	if sam == null:
		sam = Actor.new().setup("player", 1.0)
		holder.add_child(sam)
		sam.position = Vector3(-0.60, 0, 1.55)
		sam.want_yaw = 0.10
		sam.snap()
		sit = Actor.new().setup("kohaku_sit", 0.95, shells())
		holder.add_child(sit)
		sit.position = Vector3(0.78, 0, 1.75)
		sit.want_yaw = -0.16
		sit.snap()
		sam.position.y = 0.0
	sam.animate(dt)
	sit.animate(dt)


# Which way the attack goes, and the three places on the field.
func spots(wide: bool) -> Array:
	return ME["wide" if wide else "tall"]


func act_fight(B, dt: float, wide: bool) -> void:
	var sp := spots(wide)
	var right: Vector3 = (sp[2] - (sp[0] + sp[1]) * 0.5).cross(Vector3.UP).normalized()
	if sam == null:
		sam = Actor.new().setup("player", 1.0)
		holder.add_child(sam)
	if B.enemy.id != foe_id or foe_calm != B.calm:
		if foe: foe.queue_free()
		foe_id = B.enemy.id
		foe_calm = B.calm
		foe = Actor.new().setup(foe_id, foe_size(foe_id), shells())
		if B.blighted and not B.calm and not foe_id in ["kurohebi", "magatsu"]: foe.set_tint(Color(0.80, 0.62, 0.98))
		holder.add_child(foe)
		foe.position = sp[2]
	var pid: String = B.party[B.me].id
	var form: String = game.tales.form(B.party[B.me])
	if pid + form != pal_id:
		if pal: pal.queue_free()
		pal_id = pid + form
		pal = Actor.new().setup(pid, 0.95, shells()).dress(form)
		holder.add_child(pal)
	# where everyone stands: the numbers in B come from the grid the rules use
	var fwd: Vector3 = (sp[2] - sp[0])
	fwd.y = 0
	fwd = fwd.normalized()
	wf = fwd
	place(sam, sp[0] + Vector3(-1, 0, 0.25) * (4.0 - B.sam_x) / 44.0 * 3.0 + fwd * B.sam_lunge * 0.16, sp[2], B.sam_act if B.has("sam_act") else "", dt)
	if B.has("sam_act") and B.sam_act != "": B.sam_act = ""
	var go: Vector3 = Vector3(-1, 0, 0.5) if wide else Vector3(1, 0, 0.35)
	place(pal, sp[1] + go * (40.0 - B.me_x) / 90.0 * 3.6 + (sp[2] - sp[1]).normalized() * B.me_lunge * 0.17, sp[2] if B.focus < 0.3 else cam.position, B.me_act, dt)
	B.me_act = ""
	var tgt: Vector3 = (sp[0] + sp[1]) * 0.5
	if B.fx != null and B.fx.from == "foe": tgt = sp[0] if B.fx.to == "sam" else sp[1]
	place(foe, sp[2] + right * (B.foe_x - 98.0) / 72.0 * 4.2 + (tgt - sp[2]).normalized() * -B.foe_lunge * 0.17, tgt, B.foe_act if B.has("foe_act") else "", dt)
	if B.has("foe_act"): B.foe_act = ""
	pal.visible = B.show_me
	sam.visible = B.show_sam
	foe.visible = B.show_foe
	sinking(foe, B.foe_sink, foe_size(foe_id), "foe")
	sinking(pal, B.me_sink, 0.95, "me")
	for k in [["foe", foe], ["me", pal], ["sam", sam]]:
		var on: bool = B.get(k[0] + "_blink", false)
		if on and not flashes.get(k[0], false): struck(k[1])
		flashes[k[0]] = on
		var c := Color(1, 1, 1, 0)
		if on and int(game.frame / 4) % 2 == 0: c = Color(1.0, 0.86, 0.80, 0.62)
		if k[0] == "me" and B.glow > 0.0: c = Color(1.0, 0.98, 0.90, B.glow)
		k[1].set_flash(c)
	fx.tale(pal, 2.0)
	if B.tale_col != null: growing(B)
	shake = lerpf(shake, 1.0 if B.shake > 0 else 0.0, 1.0 - exp(-dt * 16.0))
	if B.fx != null: fly(B, dt)
	else: seen_fx = null


# Light gathers around a spirit as its tale takes shape, then bursts.
func growing(B) -> void:
	var at := pal.position + Vector3(0, pal.tall * 0.5, 0)
	var c: Color = B.tale_col.lerp(Color(1, 0.9, 0.6), 0.35)
	if B.burst:
		B.burst = false
		fx.burst(at + (cam.position - at).normalized() * 0.4, c, 26, 3.6)
		for i in 3: fx.add({"p": at, "wait": i * 0.12, "life": 0.7, "s": 0.6, "s1": 3.4 + i, "c": c, "k": Fx.HALO, "a": 0.7})
		for i in 14:
			var a := i / 14.0 * TAU
			fx.add({"p": at + Vector3(cos(a), 0, sin(a)) * 0.4, "v": Vector3(cos(a) * 1.3, randf_range(1.2, 2.4), sin(a) * 1.3), "g": 2.0, "life": 1.2, "s": 0.26, "s1": 0.05, "c": c, "k": Fx.STAR, "a": 0.8, "spin": 3.0})
	elif B.glow > 0.02 and game.tale_card == null:
		for i in 2:
			var a := clock * 7.0 + i * PI + randf() * 0.4
			var r: float = 1.1 - 0.7 * B.glow
			fx.add({"p": pal.position + Vector3(cos(a) * r, randf_range(0.0, pal.tall + 0.2), sin(a) * r), "v": Vector3(-sin(a), 0.5, cos(a)) * 0.9, "life": 0.55, "s": 0.26, "s1": 0.05, "c": c, "k": Fx.STAR if randf() < 0.5 else Fx.GLOW, "a": 0.8})


func foe_size(id: String) -> float:
	return {"kurohebi": 1.45, "magatsu": 1.6}.get(id, 1.12)


func place(a: Actor, at: Vector3, look: Vector3, act: String, dt: float) -> void:
	a.position = at
	var d := look - at
	a.want_yaw = atan2(d.x, d.z)
	if a.last == Vector3.INF: a.snap()
	if act != "": a.play(act)
	a.animate(dt)


func sinking(a: Actor, n: float, size: float, side: String) -> void:
	var u := clampf(n / 40.0, 0.0, 1.0)
	a.scale = Vector3(1.0 + 0.15 * sin(u * PI), 1.0 - u, 1.0 + 0.15 * sin(u * PI)) if u < 1.0 else Vector3.ONE * 0.001
	if u > 0.0 and u < 1.0 and randf() < 0.6:
		fx.add({"p": a.position + Vector3(randf_range(-0.5, 0.5), randf_range(0.0, a.tall * (1.0 - u) + 0.2), randf_range(-0.2, 0.4)), "v": Vector3(0, 1.0, 0), "life": 0.8, "s": 0.35, "s1": 0.05, "c": Color(0.72, 0.5, 1.0, 0.85) if side == "foe" else Color(1, 0.9, 0.75, 0.85), "k": Fx.PUFF if randf() < 0.5 else Fx.STAR, "a": 0.5})


func mid(a: Actor) -> Vector3:
	return a.position + Vector3(0, a.tall * 0.55, 0)


func struck(a: Actor) -> void:
	var at := mid(a) + (cam.position - mid(a)).normalized() * 0.5
	fx.burst(at, Color(1.0, 0.86, 0.45), 12, 3.0)
	fx.dust(a.position, 6)


# The attack crossing the field.
func fly(B, dt: float) -> void:
	var f: Dictionary = B.fx
	var who := {"sam": sam, "me": pal, "foe": foe}
	var a := mid(who[f.from])
	var b := mid(who[f.to])
	var u := clampf((game.frame - f.start) / float(f.len), 0.0, 1.0)
	var first: bool = not is_same(seen_fx, f)
	seen_fx = f
	var toward := (b - a).normalized()
	if f.id in ["up", "down"]:
		var s := 1.0 if f.id == "up" else -1.0
		var c := Color(1.0, 0.74, 0.30) if s > 0 else Color(0.45, 0.60, 1.0)
		for i in 2:
			var an := randf() * TAU
			fx.add({"p": who[f.to].position + Vector3(cos(an) * 0.6, 0.15 if s > 0 else 1.3, sin(an) * 0.6), "v": Vector3(0, s * 1.8, 0), "life": 0.6, "s": 0.2, "s1": 0.06, "c": c, "k": Fx.STAR, "a": 0.7})
		if first: fx.add({"p": who[f.to].position + Vector3(0, 0.6, 0), "life": 0.6, "s": 0.5, "s1": 2.6, "c": c, "k": Fx.HALO, "a": 0.7})
		return
	if f.id == "kizuna":
		if first:
			for i in 16:
				var an := i / 16.0 * TAU
				fx.add({"p": a + Vector3(cos(an), sin(an), 0) * 1.4, "v": -Vector3(cos(an), sin(an), 0) * 3.4, "life": 0.4, "s": 0.4, "s1": 0.1, "c": C[f.ring], "k": Fx.STAR, "a": 0.8})
			for i in 3:
				fx.add({"p": b + (cam.position - b).normalized() * 0.8, "wait": 0.26 + i * 0.09, "life": 0.30, "s": 2.4, "s1": 3.6, "c": Color(1.0, 0.95, 0.75) if i % 2 == 0 else C[f.ring], "k": Fx.SLASH, "a": 0.7, "rot": [0.7, -0.9, 2.4][i]})
		for i in 3:
			var p := a.lerp(b, minf(u * 1.5, 1.0)) + Fx.rv(0.2)
			fx.add({"p": p, "v": Fx.rv(0.8), "life": 0.5, "s": 0.4, "s1": 0.08, "c": C[f.ring].lerp(Color(1, 0.8, 0.4), randf()), "k": Fx.FLAME if f.ring == "fire" else Fx.STAR, "a": 0.7})
		return
	var kind: int = {"fire": Fx.FLAME, "water": Fx.DROP, "wind": Fx.SWIRL, "earth": Fx.STONE, "sky": Fx.STAR}[f.ring]
	# four sparks travel in a loose bunch, each with a tail
	for i in 5:
		var w := clampf(u * 1.35 - i * 0.07, 0.0, 1.0)
		if w <= 0.0 or w >= 1.0: continue
		var side := toward.cross(Vector3.UP).normalized()
		var arc := sin(w * PI)
		var p := a.lerp(b, w) + side * sin(i * 2.4) * 0.65 * arc + Vector3.UP * (0.35 + 0.35 * cos(i * 1.7)) * arc
		if f.ring == "earth": p.y += 0.8 * arc
		var sz: float = {"fire": 0.46, "water": 0.30, "wind": 0.62, "earth": 0.36, "sky": 0.46}[f.ring]
		fx.add({"p": p, "v": Vector3(0, 0.25, 0), "life": 0.10 if randf() < 0.55 else 0.42, "s": sz, "s1": sz * 0.3, "c": C[f.ring], "k": kind, "a": 0.25 if f.ring in ["fire", "sky"] else 0.0, "rot": 0.0 if f.ring in ["fire"] else randf() * TAU, "spin": 6.0 if f.ring == "wind" else 0.0, "out": 0.5})
		if randf() < 0.4:
			fx.add({"p": p, "v": Fx.rv(0.4), "life": 0.5, "s": 0.14, "s1": 0.03, "c": C[f.ring].lerp(Color.WHITE, 0.3), "k": Fx.GLOW, "a": 0.8})


# Things in the air that belong to the place.
func ambient(dt: float) -> void:
	next_petal -= dt
	if next_petal > 0.0: return
	next_petal = 0.22
	var c := Vector3(0, 0, -1)
	match set_name_:
		"title": fx.petals(Vector3(-0.8, 1.6, 0.4), Vector3(2.6, 2.6, 1.6))
		"night":
			fx.petals(Vector3(0, 1.6, -1.0), Vector3(3, 2, 2), Color(0.95, 0.72, 0.9))
			fx.add({"p": Vector3(randf_range(-4, 4), 0.3, randf_range(-5, -3)), "v": Vector3(0.1, 0.9, 0), "life": 2.4, "s": 0.13, "s1": 0.03, "c": Color(0.80, 0.42, 1.0), "k": Fx.GLOW, "a": 0.9, "sway": 0.5})
		"tsurugi", "tenku": fx.petals(Vector3(0, 1.8, -1.0), Vector3(3, 2, 2.5), Color(0.95, 0.42, 0.22) if set_name_ == "tsurugi" else Color(0.86, 0.70, 1.0))
		"komori": fx.petals(Vector3(0, 1.8, -1.5), Vector3(3, 2, 2.5), Color(0.62, 0.80, 0.30))
		"fuuga": fx.add({"p": Vector3(-4, randf_range(0.4, 3), randf_range(-4, 1)), "v": Vector3(3.0, 0.1, 0), "life": 2.4, "s": 0.09, "c": Color(0.75, 0.9, 0.5), "k": Fx.PETAL, "spin": 4.0, "sway": 0.6})
		"hotaru": fx.add({"p": Vector3(randf_range(-4, 4), randf_range(0.2, 1.8), randf_range(-5, 1)), "v": Vector3(0.1, 0.1, 0), "life": 3.0, "s": 0.16, "c": Color(1.0, 0.92, 0.45), "k": Fx.GLOW, "a": 0.8, "sway": 0.5})
		"shrine": fx.add({"p": Vector3(randf_range(-4, 4), 0.1, randf_range(-5, 1)), "v": Vector3(0, 0.7, 0), "life": 2.6, "s": 0.2, "s1": 0.04, "c": Color(0.72, 0.42, 1.0), "k": Fx.GLOW, "a": 0.8, "sway": 0.4})
	if foe and foe.visible and game.B != null and game.B.blighted and not game.B.calm:
		for i in 2: fx.add({"p": foe.position + Vector3(randf_range(-0.7, 0.7), randf_range(0.1, foe.tall), randf_range(-0.3, 0.5)), "v": Vector3(0, 0.5, 0), "life": 1.3, "s": 0.16, "s1": 0.03, "c": Color(0.82, 0.55, 1.0), "k": Fx.GLOW, "a": 0.8, "sway": 0.5})


func frame_cam(title: bool, wide: bool, vp: Vector2, _dt: float) -> void:
	var full := Vector2(vp.x, vp.y / crop)
	var asp := full.x / full.y
	var pos: Vector3
	var to: Vector3
	var fov: float      # up and down, for the whole window
	if title:
		if wide:
			pos = Vector3(-0.95, 1.35, 6.7); to = Vector3(-1.02, 1.35, 0.0); fov = 34.0
		else:
			pos = Vector3(0.05, 1.20, 7.4); to = Vector3(0.05, 1.86, 0.0)
			fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(12.6)) / asp))
	elif wide:
		pos = Vector3(-0.8, 2.5, 7.4); to = Vector3(-0.08, 0.44, -0.6); fov = 36.0
	else:
		pos = Vector3(0.0, 2.55, 6.0); to = Vector3(0.0, 0.32 - (0.714 - crop) * 6.0, -0.4)
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(17.9)) / asp))
	if not title and game.B != null and game.B.focus > 0.0 and pal:   # close on your spirit
		var u: float = smoothstep(0.0, 1.0, game.B.focus)
		var p := pal.position
		var d := (pal.tall * 0.5 + 0.55) * (3.6 if wide else 4.4) * 34.0 / fov
		pos = pos.lerp(p + Vector3(-0.10 * d, 0.42 * d * 0.5, d), u)
		to = to.lerp(p + Vector3(0, pal.tall * 0.5 - d * tan(deg_to_rad(fov) / 2.0) * 0.36, 0), u)
	pos.x += sin(clock * 0.25) * 0.10
	pos.y += sin(clock * 0.21 + 1.0) * 0.05
	if shake > 0.02 and not title:
		pos += Vector3(sin(clock * 71.0), cos(clock * 83.0), 0) * 0.06 * shake
	cam.position = pos
	cam.look_at(to)
	var near := 0.6
	var hf := 2.0 * near * tan(deg_to_rad(fov) / 2.0)
	cam.set_frustum(hf * crop, Vector2(0, hf * (1.0 - crop) / 2.0), near, 60.0)
	Look.g("to_cam", cam.basis.z)
	Look.g("see", Vector4(0, 0, 0, 0))
	Look.g("feet", Vector4(0, 0, -99, 0))
	# the painted sky hangs at the far end and always fills the view
	var d := 52.0
	var h2 := 2.0 * d * tan(deg_to_rad(fov) / 2.0)
	sky.basis = cam.basis * Basis.from_scale(Vector3(maxf(h2 * asp, h2 * 1.2), h2, 1.0) * 1.12)
	sky.position = pos - cam.basis.z * d
	# where level ground would end, as a share of the picture
	var pitch := asin(clampf(-(-cam.basis.z).y, -1.0, 1.0))
	sky_mat.set_shader_parameter("horizon", 0.5 + tan(pitch) / (2.0 * tan(deg_to_rad(fov) / 2.0)) / 1.12)
	sky_mat.set_shader_parameter("asp", maxf(asp, 1.2))
