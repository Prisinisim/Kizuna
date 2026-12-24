# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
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
	# where Tetsu sets up his anvil: the yard, and one place for each legend
	"f_forge": {"base": "tsurugi", "mood": "dusk", "up": Color("#3d3a78"), "low": Color("#f0a878"), "ha": Color("#8a6d96"), "hb": Color("#7a5260"), "hills": 1.25, "clouds": 0.6, "wood": Color("#6e4a50"), "far": Color("#8a6a60"), "map": "arena_open", "grass": Color(0.92, 0.86, 0.84)},
	"f_volcano": {"base": "hotaru", "mood": "golden", "up": Color("#5a3a5e"), "low": Color("#ff9a5a"), "ha": Color("#a5544a"), "hb": Color("#7a3a34"), "hills": 1.7, "clouds": 0.9, "wood": Color("#8a4a38"), "far": Color("#b5664a"), "map": "arena_open", "grass": Color(1.12, 0.86, 0.66)},
	"f_cliff": {"base": "fuuga", "mood": "day", "up": Color("#4f97dc"), "low": Color("#e6f2f8"), "ha": Color("#a9bfdb"), "hb": Color("#7fa58e"), "hills": 1.9, "clouds": 1.0, "wood": Color("#86ad72"), "far": Color("#9cc07c"), "map": "arena_open", "grass": Color(0.98, 1.04, 0.90)},
	"f_river": {"base": "kawase", "mood": "night", "up": Color("#101c4c"), "low": Color("#5a74b8"), "ha": Color("#34508a"), "hb": Color("#22386a"), "hills": 0.7, "clouds": 0.4, "wood": Color("#22386a"), "far": Color("#3a5c98"), "map": "arena_shore", "grass": Color(0.9, 1.0, 1.05)},
	"f_sky": {"base": "tenku", "mood": "night", "up": Color("#1a1a58"), "low": Color("#8a78c8"), "ha": Color("#544e94"), "hb": Color("#3a3670"), "hills": 0.9, "clouds": 1.0, "wood": Color("#34306a"), "far": Color("#4a4684"), "map": "arena", "grass": Color(0.86, 0.96, 1.08)},
	"f_cave": {"base": "komori", "mood": "night", "up": Color("#0c0a20"), "low": Color("#2c1f4c"), "ha": Color("#1a1432"), "hb": Color("#120e26"), "hills": 1.5, "clouds": 0.1, "wood": Color("#120e26"), "far": Color("#1a1634"), "map": "arena", "grass": Color(0.62, 0.70, 0.92)},
	"f_shrine": {"base": "shrine", "mood": "golden", "up": Color("#6f8fd0"), "low": Color("#ffe2ac"), "ha": Color("#d8b0a0"), "hb": Color("#b0906a"), "hills": 1.0, "clouds": 0.9, "wood": Color("#8fa060"), "far": Color("#b0a868"), "map": "arena", "grass": Color(1.05, 1.0, 0.84)},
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
var base := ""          # which place's trees and props this stage uses
var fg := {}            # Tetsu's forge: who and what stands in it
var gmat: ShaderMaterial
var lg := {}            # a legend's own strike: the second spirit, and whatever falls, rises or dives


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
	fg = {}
	lg = {}
	var s: Dictionary = SETS[n]
	base = s.get("base", n)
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
	sky_mat.set_shader_parameter("trees", 0.0 if base == "kawase" else 1.0)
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
	gm.set_shader_parameter("pools", load("res://art/pools.png"))
	var gt: Color = s.grass
	for k in [["grass_a", Color(0.26, 0.47, 0.15)], ["grass_b", Color(0.43, 0.64, 0.24)]]:
		gm.set_shader_parameter(k[0], Color(k[1].r * gt.r, k[1].g * gt.g, k[1].b * gt.b))
	gm.set_shader_parameter("farc", Vector4(s.far.r, s.far.g, s.far.b, 1.0))
	gr.material_override = gm
	gmat = gm
	tide()
	gr.position = Vector3(0, 0, -7)
	holder.add_child(gr)
	Look.ground_map(load("res://art/%s.png" % s.map), Rect2(-20, -20, 40, 40))
	dress(base, gt)
	fx = Fx.new().setup(260)
	holder.add_child(fx)
	seen_fx = null


# Coming back to a stage that is still standing.
func relight() -> void:
	if air3d: air3d.was = Vector4(-1, 0, 0, 0)
	if set_name_ == "": return
	var s: Dictionary = SETS[set_name_]
	Look.mood(s.mood)
	Look.ground_map(load("res://art/%s.png" % s.map), Rect2(-20, -20, 40, 40))
	tide()


# Places out of doors have the light of the hour, and a sky to go with it.
const BY_HOUR := ["komori", "tsurugi", "hotaru", "kawase", "fuuga", "tenku"]
const W3D := preload("res://world3d.gd")
var lit := {}           # the light this stage stands in
var far_now := Color.WHITE
var air3d: Sky3D        # rain and mist
var air_now := Vector4.ZERO
var air_q := -1
var dark := 0.0
func tide() -> void:
	var s: Dictionary = SETS[set_name_]
	lit = Look.MOODS[s.mood]
	far_now = s.far
	dark = 0.0
	for n in W3D.mats: if n in ["model", "house"]: W3D.mats[n].set_shader_parameter("glowk", 1.0)
	sky_mat.set_shader_parameter("cover", 0.0)
	sky_mat.set_shader_parameter("bow", 0.0)
	if not set_name_ in BY_HOUR or game.B == null:
		air_now = Vector4.ZERO
		return
	var area := str(game.B.area)
	air_now = game.weather.look(area)
	lit = game.day.light(s.mood, area)
	dark = lit.k
	Look.light(lit)
	var k: Dictionary = game.day.skies(s, area)
	for n in [["up", k.up], ["lowc", k.low], ["hill_a", k.ha], ["hill_b", k.hb], ["wood", k.wood], ["farc", k.far]]:
		sky_mat.set_shader_parameter(n[0], Vector3(n[1].r, n[1].g, n[1].b))
	far_now = k.far
	gmat.set_shader_parameter("farc", Vector4(k.far.r, k.far.g, k.far.b, 1.0))
	sky_mat.set_shader_parameter("cover", k.cover)
	sky_mat.set_shader_parameter("bow", game.weather.bow if k.phase != 3 else 0.0)
	sky_mat.set_shader_parameter("orb", Vector4(1, 1, 1, clampf(1.0 - k.cover * 1.3, 0.0, 1.0)) * [Vector4(0.42, 0.13, 0.036, 0.8), Vector4.ZERO, Vector4(-0.40, 0.10, 0.050, 1.0), Vector4(0.30, 0.40, 0.045, 1.0)][k.phase])
	sky_mat.set_shader_parameter("orbc", [Vector3(1.0, 0.95, 0.80), Vector3.ONE, Vector3(1.0, 0.80, 0.48), Vector3(0.98, 0.97, 0.86)][k.phase])
	sky_mat.set_shader_parameter("stars", 1.0 if k.phase == 3 and k.cover < 0.3 else 0.0)
	for n in W3D.mats: if n in ["model", "house"]: W3D.mats[n].set_shader_parameter("glowk", 1.0 + dark)


# leaf colours: one for everywhere, some places have their own
const LEAF := {"tree": Color(0.33, 0.60, 0.16), "pine": Color(0.20, 0.47, 0.18), "bamboo": Color(0.42, 0.68, 0.19), "bush": Color(0.31, 0.60, 0.16), "maple": Color(1.02, 0.36, 0.08), "cherry": Color(1.08, 0.80, 0.91)}
const LEAF_AT := {"tsurugi": {"tree": Color(0.62, 0.58, 0.15)}, "hotaru": {"tree": Color(0.72, 0.56, 0.16)}, "tenku": {"pine": Color(0.17, 0.39, 0.25), "cherry": Color(1.08, 0.98, 1.05)}, "shrine": {"bamboo": Color(0.34, 0.52, 0.30), "pine": Color(0.17, 0.36, 0.26)}, "night": {"tree": Color(0.30, 0.56, 0.24)}, "fuuga": {"tree": Color(0.46, 0.72, 0.20)}}


func put(at: Dictionary, n: String, x: float, z: float, yaw := 0.0, sc := 1.0, tint := Color.WHITE) -> void:
	for k in LEAF:
		if n.begins_with(k):
			var c: Color = LEAF_AT.get(base, {}).get(k, LEAF[k])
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
			if not ok.call(x, z) or r.randf() > much or (base == "kawase" and z < -4.4): continue
			var v := r.randf_range(0.88, 1.1)
			put(at, ["grass1", "grass2", "grass3", "tall1"][r.randi() % (4 if z < -2.0 else 3)], x, z, r.randf() * TAU, 1.0, Color(gt.r * v, gt.g * v, gt.b * v))
			if r.randf() < 0.16: put(at, ["fl_white", "fl_pink", "fl_blue"][r.randi() % 3], x + 0.3, z, r.randf() * TAU)


# ------------------------------------------------------------------ every frame
func wanted() -> String:
	if game.mode == "forge" and game.forge != null: return "f_" + game.forge.set
	var B = game.B
	return "title" if B == null else ("night" if B.kind == "intro" else str(B.area).split("_")[0])


func update_view(dt: float) -> void:
	clock += dt
	var B = game.B
	var forging: bool = game.mode == "forge" and game.forge != null
	var title: bool = B == null and not forging
	var want := wanted()
	if want != set_name_: build(want)
	lamps()
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var wide: bool = vp.x > vp.y / crop * 1.05
	if forging: act_forge(game.forge, dt, wide)
	elif title: act_title(dt, wide)
	else: act_fight(B, dt, wide)
	frame_cam(title, wide, vp, dt, forging)
	ambient(dt)
	fx.animate(dt)


# After dark the stone lanterns light the ring, warm from the front.
func lamps() -> void:
	if dark <= 0.05 or not set_name_ in BY_HOUR: return
	Look.g("key_pos", Vector3(0.2, 2.6, 2.6))
	Look.g("key_col", Vector3(1.35, 0.86, 0.46) * dark * (0.97 + 0.03 * sin(clock * 5.0)))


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
	var making: bool = game.mode == "maker"
	sit.visible = not making
	sam.position.x = 0.0 if making else -0.60
	if making: game.maker.pose(sam, dt)
	else:
		sam.want_yaw = 0.10
		sam.pose = ""
	sam.animate(dt)
	sit.animate(dt)


# ------------------------------------------------------------------ Tetsu's forge
const FORGED := Vector3(0, 2.05, 0.45)     # where a new blade hangs in the air

func act_forge(F: Dictionary, dt: float, wide: bool) -> void:
	var B = game.blades
	if not is_same(fg.get("F"), F):
		for n in fg.get("nodes", []): n.queue_free()
		if sam: sam.queue_free()
		sam = null
		fg = {"F": F, "nodes": [], "zoom": 0.0, "up": 0.0, "hit": 0, "phase": "", "heat": 0.4, "lift": 0.0}
		for k in [["anvil", Vector3.ZERO, 0.0, 1.0], ["furnace", Vector3(1.95, 0, -1.55), -0.45, 1.0], ["rack", Vector3(-2.0, 0, -1.75), 0.35, 1.0]]:
			var mi := MeshInstance3D.new()
			mi.mesh = Actor.get_mesh(k[0])
			mi.material_override = Look.mat_for(k[0])
			mi.position = k[1]
			mi.rotation.y = k[2]
			holder.add_child(mi)
			fg.nodes.append(mi)
			fg[k[0]] = mi
		fg.smith = Actor.new().setup("smith", 1.0)
		fg.a = Actor.new().setup(F.a, 0.95 if F.a != "kurohebi" else 1.15, shells()).dress(F.forms[0])
		fg.b = Actor.new().setup(F.b, 0.95 if F.b != "kurohebi" else 1.15, shells()).dress(F.forms[1])
		for a in [fg.smith, fg.a, fg.b]:
			holder.add_child(a)
			fg.nodes.append(a)
		fg.mat = Look.sword_mat()
		fg.sword = Actor.make_sword(B.parts(F.id), fg.mat)
		holder.add_child(fg.sword)
		fg.nodes.append(fg.sword)
		var q := MeshInstance3D.new()      # a soft dark behind the new blade
		var qm := QuadMesh.new()
		qm.size = Vector2(40, 30)
		q.mesh = qm
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.render_priority = 3
		q.material_override = sm
		q.visible = false
		holder.add_child(q)
		fg.nodes.append(q)
		fg.dark = q
		fg.dmat = sm
	var t: float = game.frame - F.start
	var ph: String = F.phase
	var new: bool = ph != fg.phase
	fg.phase = ph
	var glow: Color = B.glow(F.id)
	var ca: Color = B.GLOW[F.a]
	var cb: Color = B.GLOW[F.b]
	var spread := 1.22 if wide else 0.90
	var home := [Vector3(-spread, 0, 0.55), Vector3(spread, 0, 0.55)]
	var top: float = 0.665 + fg.lift
	var steel := Vector3(0.04, top, 0)
	# the two of them step up in turn
	for i in 2:
		var a: Actor = fg.a if i == 0 else fg.b
		var go := 0.0
		if ph == "pour" and (F.hit == i or F.hit == 2): go = smoothstep(0.0, 1.0, clampf(t / 24.0, 0.0, 1.0)) * (0.34 if F.hit < 2 else 0.2)
		fg["go%d" % i] = lerpf(fg.get("go%d" % i, 0.0), go, 1.0 - exp(-dt * 8.0))
		var at: Vector3 = home[i].lerp(Vector3(0, 0, 0.55), fg["go%d" % i])
		if ph in ["born", "show"]: at = home[i] + Vector3(0.12 * (-1 if i == 0 else 1), 0, 0)
		var act := ""
		if new and ph == "pour" and (F.hit == i or F.hit == 2): act = "cast"
		if new and ph == "born": act = "cheer"
		place(a, at, cam.position if ph in ["in", "show"] else steel, act, dt)
		if ph == "pour" and (F.hit == i or F.hit == 2) and t > 14 and t < 110:
			var from := a.position + Vector3(0, a.tall * 0.7, 0.1)
			var v := (steel - from)
			fx.add({"p": from + Fx.rv(0.14), "v": v / 0.55 + Vector3(0, 0.9, 0), "g": 3.4, "life": 0.55, "s": 0.20, "s1": 0.08, "c": ca if i == 0 else cb, "k": Fx.GLOW if randf() < 0.6 else Fx.STAR, "a": 0.9, "spin": 3.0})
	place(fg.smith, Vector3(0.10, 0, -0.62), Vector3(0.1, 0, 4), "", dt)
	if F.hit != fg.hit:
		fg.hit = F.hit
		fg.heat = 1.0
		shake = 1.0
		fg.smith.play("strike")
		fg.smith.act_t = 0.11
		var good: int = F.grades[-1]
		var c: Color = [Color(1.0, 0.62, 0.25), Color(1.0, 0.80, 0.35), Color(1.0, 0.95, 0.62)][good]
		fx.burst(steel + Vector3(0, 0.05, 0.12), c, [8, 16, 30][good], [2.0, 3.0, 4.4][good])
		if good == 2:
			for i in 18:
				var an := i / 18.0 * TAU
				fx.add({"p": steel, "v": Vector3(cos(an) * 2.6, randf_range(1.6, 3.4), sin(an) * 1.6), "g": 7.0, "life": 0.9, "s": 0.13, "s1": 0.04, "c": ca if i % 2 == 0 else cb, "k": Fx.GLOW, "a": 0.9, "floor": 0.05})
	fg.heat = lerpf(fg.heat, 0.55 if ph in ["pour", "beat"] else 0.35, 1.0 - exp(-dt * 2.0))
	shake = lerpf(shake, 0.0, 1.0 - exp(-dt * 9.0))
	# the blade: glowing on the anvil, less so with each blow, then up into the air
	var sw: Node3D = fg.sword
	var flat := Transform3D(Basis(Vector3(0, 0, 1), -PI / 2) * Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3.ONE * 0.80), steel + Vector3(-0.42, 0.02, 0.0))
	var rise := 0.0
	if ph == "born": rise = smoothstep(0.0, 1.0, clampf(t / 40.0, 0.0, 1.0))
	elif ph == "show": rise = 1.0
	fg.turn = fg.get("turn", 0.0) + dt * (9.0 * (1.0 - clampf(t / 60.0, 0.0, 1.0)) + 0.55 if ph == "show" else 10.0 * rise)
	var look: float = 0.42 * sin(fg.turn * 0.9) if ph == "show" and t > 60 else fg.turn
	if ph == "show" and t <= 60: look = lerp_angle(fg.turn, 0.0, smoothstep(0.0, 1.0, t / 60.0))
	elif ph == "show": look = 0.42 * sin((t - 60.0) / 60.0 * 0.8)
	var tilt := -0.42 if wide else -0.30
	var hang := Transform3D(Basis(Vector3(0, 0, 1), tilt) * Basis(Vector3.UP, look) * Basis.from_scale(Vector3.ONE * (1.5 if wide else 1.7)), FORGED)
	hang.origin -= hang.basis.y * 0.33
	sw.transform = flat.interpolate_with(hang, rise) if rise < 1.0 else hang
	var hot: float = clampf([0.96, 0.72, 0.46, 0.22][mini(F.hit, 3)] + 0.25 * maxf(0.0, fg.heat - 0.55) + 0.05 * sin(clock * 7.0), 0.0, 1.0)
	if ph == "born": hot = lerpf(hot, 1.0, rise)
	if ph == "show": hot = maxf(0.0, 1.0 - t / 14.0)
	var hc := Color(1.0, 0.56, 0.16).lerp(glow, minf(F.hit / 3.0, 1.0) * 0.7).lerp(Color(1, 0.97, 0.85), rise)
	fg.mat.set_shader_parameter("flash", Color(hc.r, hc.g, hc.b, hot))
	if ph != "show" and randf() < 0.35: fx.add({"p": steel + Vector3(randf_range(-0.4, 0.4), 0.03, 0.05), "v": Vector3(randf_range(-0.2, 0.2), 0.8, 0), "life": 0.7, "s": 0.10, "s1": 0.03, "c": Color(1.0, 0.7, 0.3), "k": Fx.GLOW, "a": 0.9})
	if randf() < 0.25: fx.add({"p": Vector3(1.72, 0.45, -1.05) + Fx.rv(0.12), "v": Vector3(0, 0.7, 0.15), "life": 0.7, "s": 0.26, "s1": 0.05, "c": Color(1.0, 0.55, 0.16), "k": Fx.FLAME, "a": 0.4})
	if randf() < 0.10: fx.add({"p": Vector3(1.93, 1.95, -1.62), "v": Vector3(0.12, 0.5, 0), "life": 2.6, "s": 0.25, "s1": 0.9, "c": Color(0.8, 0.76, 0.8, 0.35), "k": Fx.PUFF, "out": 0.9, "rot": randf() * 6.0})
	if ph == "show":
		var back := sw.position - cam.basis.z * 0.9
		if new:
			for i in 3: fx.add({"p": FORGED, "wait": i * 0.10, "life": 0.8, "s": 0.6, "s1": 4.0 + i, "c": glow, "k": Fx.HALO, "a": 0.7})
			fx.burst(FORGED, glow.lerp(Color.WHITE, 0.4), 34, 4.6)
		if int(t) % 5 == 0: fx.add({"p": FORGED - cam.basis.z * 0.5, "life": 1.0, "s": 2.5, "s1": 2.9, "c": Color(glow, 0.20), "k": Fx.GLOW, "a": 1.0, "out": 0.6})
		if randf() < 0.5:
			var an := randf() * TAU
			fx.add({"p": FORGED + Vector3(cos(an) * 0.7, randf_range(-0.6, 0.5), sin(an) * 0.4), "v": Vector3(0, 0.4, 0), "life": 1.2, "s": 0.13, "s1": 0.03, "c": ca if randf() < 0.5 else cb, "k": Fx.STAR if randf() < 0.5 else Fx.GLOW, "a": 0.8, "spin": 2.0})
		fg.dark.global_transform = Transform3D(cam.basis, back)
	fg.dark.visible = ph == "show"
	fg.dmat.albedo_color = Color(0.07, 0.04, 0.10, 0.58 * clampf(t / 20.0, 0.0, 1.0) if ph == "show" else 0.0)
	fg.zoom = lerpf(fg.zoom, 1.0 if ph in ["beat", "ring"] else 0.0, 1.0 - exp(-dt * 4.0))
	fg.up = lerpf(fg.up, 1.0 if ph == "show" else (0.35 * rise if ph == "born" else 0.0), 1.0 - exp(-dt * 6.0))
	Look.g("key_pos", Vector3(0, 1.05, 0.45))
	Look.g("key_col", Vector3(1.5, 0.80, 0.34) * (0.5 + fg.heat * 0.9) if ph != "show" else Vector3(glow.r, glow.g, glow.b) * 0.9)
	if F.k != "" and not F.again: wonder(F, ph, t, new, steel)


# Something only that legend does while it is made.
func wonder(F: Dictionary, ph: String, _t: float, _new: bool, steel: Vector3) -> void:
	var on := ph in ["pour", "beat", "ring", "born"]
	var lift := 0.0
	match F.k:
		"steam":
			var much: float = 0.25 + 0.3 * F.hit
			if on and randf() < much: fx.add({"p": Vector3(randf_range(-1.4, 1.4), randf_range(0.1, 0.5), randf_range(-0.4, 0.8)), "v": Vector3(randf_range(-0.2, 0.2), 0.5, 0), "life": 1.8, "s": 0.3, "s1": 1.3, "c": Color(1, 0.98, 0.95, 0.32), "k": Fx.PUFF, "out": 0.9, "rot": randf() * 6.0})
		"mountain":
			lift = (0.16 + 0.05 * sin(clock * 1.7)) * clampf(F.hit, 0.0, 2.0) if ph != "in" else 0.0
			if lift > 0.05 and randf() < 0.3: fx.add({"p": Vector3(randf_range(-0.3, 0.3), 0.1 + lift, randf_range(-0.2, 0.2)), "v": Vector3(0.6, 0.05, 0), "life": 0.8, "s": 0.4, "s1": 0.7, "c": Color(0.85, 0.95, 1.0, 0.7), "k": Fx.SWIRL, "spin": 5.0})
		"river":
			if on and randf() < 0.12: fx.add({"p": steel + Vector3(0, -0.02, 0), "life": 1.2, "s": 0.3, "s1": 1.8, "c": Color(0.75, 0.88, 1.0, 0.7), "k": Fx.HALO, "a": 0.6})
			if on and randf() < 0.3: fx.add({"p": steel + Vector3(randf_range(-0.8, 0.8), 1.3, 0.1), "v": Vector3(0, -1.0, 0), "life": 1.1, "s": 0.10, "c": Color(0.8, 0.9, 1.0), "k": Fx.GLOW, "a": 0.9})
		"kiln":
			if on and randf() < 0.25 + 0.2 * F.hit: fx.add({"p": steel + Vector3(randf_range(-0.5, 0.5), -0.1, 0.1), "v": Vector3(randf_range(-0.4, 0.4), 1.2, 0), "life": 0.8, "s": 0.36, "s1": 0.06, "c": Color(1.0, 0.55, 0.14), "k": Fx.FLAME, "a": 0.4})
		"string":
			if on:
				for i in 3: fx.add({"p": steel + Vector3(0.03 * sin(clock * 3.0 + i), randf() * 4.5, 0), "life": 0.35, "s": 0.09, "s1": 0.05, "c": Color(1, 0.98, 0.86), "k": Fx.GLOW, "a": 0.9})
		"swallowed":
			var dim: float = [0.8, 0.45, 0.2, 0.12][mini(F.hit, 3)] if ph != "show" else 0.8
			fg.dim = lerpf(fg.get("dim", 0.8), dim, 0.04)
			Look.g("key_col", Vector3(0.9, 0.85, 1.3) * fg.dim * 0.8)
			Look.g("sun_col", Vector3(0.30, 0.40, 0.66) * fg.dim)
			Look.g("sky_col", Vector3(0.20, 0.25, 0.46) * (0.3 + 0.7 * fg.dim))
			if on and randf() < 0.3: fx.add({"p": steel + Vector3(randf_range(-0.6, 0.6), 0, 0.1), "v": Vector3(0, 0.3, 0), "life": 1.2, "s": 0.3, "s1": 0.8, "c": Color(0.25, 0.10, 0.45, 0.5), "k": Fx.PUFF, "rot": randf() * 6.0})
		"kizuna":
			if on:
				var an := clock * 2.4 + randf() * 0.3 + (PI if randf() < 0.5 else 0.0)
				fx.add({"p": Vector3(cos(an) * 1.0, 0.3 + 0.5 * F.hit * 0.5 + 0.2 * sin(an * 2.0), sin(an) * 0.6 + 0.1), "v": Vector3(0, 0.3, 0), "life": 1.0, "s": 0.2, "s1": 0.04, "c": Color(1.0, 0.92, 0.62) if randf() < 0.6 else Color(1.0, 0.45, 0.35), "k": Fx.STAR, "a": 0.9, "spin": 3.0})
	fg.lift = lerpf(fg.lift, lift, 0.06)
	fg.anvil.position.y = fg.lift


# Which way the attack goes, and the three places on the field.
func spots(wide: bool) -> Array:
	return ME["wide" if wide else "tall"]


func act_fight(B, dt: float, wide: bool) -> void:
	var sp := spots(wide)
	var right: Vector3 = (sp[2] - (sp[0] + sp[1]) * 0.5).cross(Vector3.UP).normalized()
	if sam == null:
		sam = Actor.new().setup("player", 1.0)
		holder.add_child(sam)
		var wears: String = game.blades.worn()
		if wears != "": sam.wield(game.blades.parts(wears))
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
	if not lg.is_empty() and (B.fx == null or not is_same(lg.f, B.fx)): legend_over()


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
	return {"kurohebi": 1.45, "magatsu": 1.6, "naobi": 1.25}.get(id, 1.12)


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
	if f.id.begins_with("leg_"):
		legend_strike(B, f, u, dt)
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


# ------------------------------------------------------------------ the seven legends' own strikes
func some(rate: float, dt: float) -> int:      # how many to make this frame, at so many a second
	var n := rate * dt
	return int(n) + (1 if randf() < n - int(n) else 0)


func prop(n: String, sc := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Actor.get_mesh(n)
	mi.material_override = Look.mat_for(n)
	mi.scale = Vector3.ONE * sc
	mi.visible = false
	holder.add_child(mi)
	lg.nodes.append(mi)
	return mi


func extra(id: String, sc: float, form := "") -> Actor:
	var a := Actor.new().setup(id, sc, mini(shells(), 6)).dress(form)
	a.visible = false
	holder.add_child(a)
	lg.nodes.append(a)
	return a


func dimmed(k: float) -> void:
	var m: Dictionary = lit
	Look.g("sun_col", m.sun * k)
	Look.g("sky_col", m.sky * (0.25 + 0.75 * k))
	Look.g("gnd_col", m.gnd * k)
	sky_mat.set_shader_parameter("dim", k)
	var far: Color = far_now
	gmat.set_shader_parameter("farc", Vector4(far.r * k, far.g * k, far.b * k, 1.0))


func legend_over() -> void:
	for n in lg.nodes: n.queue_free()
	lg = {}
	dimmed(1.0)
	relight()
	if pal:
		pal.scale = Vector3.ONE
		pal.visible = true
		fx.sparkle(pal.position, Color(1, 0.95, 0.75), 14)
	if foe: foe.scale = Vector3.ONE


# Both spirits turn to light and pour into the blade; you strike; then the legend does what it does.
func legend_strike(B, f: Dictionary, u: float, dt: float) -> void:
	var L = B.legend
	if L == null: return
	var k: String = L.k
	if lg.is_empty():
		lg = {"f": f, "kind": k, "nodes": [], "was": -1.0}
		lg.mate = extra(L.mate, {"kurohebi": 1.1, "naobi": 1.05}.get(L.mate, 0.95), L.form)
		match k:
			"mountain": lg.rock = prop("boulder", 2.1)
			"river": lg.moon = prop("moon", 0.8)
			"string":
				lg.moon = prop("moon", 0.62)
				lg.kite = extra("takosuzume", 1.25, L.form if L.mate == "takosuzume" else pal.form)
			"swallowed":
				lg.moon = prop("moon", 0.7)
				lg.snake = extra("kurohebi", 2.1)
			"kizuna":
				lg.all = []
				for s in B.party:
					if s.hp > 0 and lg.all.size() < 6: lg.all.append(extra(s.id, 0.62, game.tales.form(s)))
				lg.more = []
				for s in game.G.storage: if not s.id in lg.more: lg.more.append(s.id)
	var was: float = lg.was
	lg.was = u
	var at := func(x: float) -> bool: return was < x and u >= x
	var bl = game.blades
	var id: String = bl.worn()
	var glow: Color = bl.glow(id)
	var ca: Color = bl.GLOW[pal.who]
	var cb: Color = bl.GLOW[L.mate]
	var a := mid(sam)
	var b := mid(foe)
	var fro := (cam.position - b).normalized()
	var side := wf.cross(Vector3.UP).normalized()
	var ground := Vector3(foe.position.x, 0.05, foe.position.z)
	var tip := sam.position + Vector3(0, 0.95, 0) + wf * 0.35
	if sam.sword: tip = sam.sword.global_transform * Vector3(0, 0.45, 0)
	# the second spirit steps up on the other side of you
	var mate: Actor = lg.mate
	var home := sam.position - side * 0.9 - wf * 0.35
	if pal.position.distance_to(home) < 1.0: home = sam.position + side * 0.9 - wf * 0.35
	if home.x > 1.05 and cam.position.z < 7.0: home = sam.position - wf * 0.9
	var gone := smoothstep(0.20, 0.33, u)
	if u < 0.34:
		mate.visible = true
		place(mate, home, foe.position, "cast" if at.call(0.02) or was < 0.0 else "", dt)
		mate.scale = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.07, u) * (1.0 - gone))
		pal.scale = Vector3.ONE * maxf(0.001, 1.0 - gone)
		mate.set_flash(Color(1.8, 1.6, 1.2, smoothstep(0.12, 0.24, u)))
		pal.set_flash(Color(1.8, 1.6, 1.2, smoothstep(0.12, 0.24, u)))
		if was < 0.0: fx.burst(home + Vector3(0, 0.6, 0), cb, 16, 2.6)
		if u > 0.10:
			for q in [[pal, ca], [mate, cb]]:
				for i in some(34.0, dt):
					var from: Vector3 = q[0].position + Vector3(randf_range(-0.25, 0.25), 0.2 + randf() * 0.6, randf_range(-0.2, 0.2))
					fx.add({"p": from, "v": (tip - from) / 0.42 + Vector3(0, 1.2, 0), "g": 5.6, "life": 0.42, "s": 0.34, "s1": 0.10, "c": q[1], "k": Fx.GLOW if randf() < 0.6 else Fx.STAR, "a": 0.9})
	else:
		mate.visible = false
		pal.scale = Vector3.ONE * 0.001
	if u > 0.90:      # and home again
		pal.scale = Vector3.ONE * smoothstep(0.90, 1.0, u)
		pal.set_flash(Color(1.8, 1.6, 1.2, 1.0 - smoothstep(0.93, 1.0, u)))
	if at.call(0.34):
		for i in 3: fx.add({"p": tip, "wait": i * 0.07, "life": 0.45, "s": 0.3, "s1": 2.0 + i, "c": glow, "k": Fx.HALO, "a": 0.8})
		fx.burst(tip, glow.lerp(Color.WHITE, 0.3), 20, 3.0)
	# the blade shines until the strike is over
	if sam.smat: sam.smat.set_shader_parameter("flash", Color(1.9, 1.7, 1.25, 0.72 * smoothstep(0.16, 0.34, u) * (1.0 - smoothstep(0.80, 0.95, u))))
	if u > 0.2 and u < 0.85:
		for i in some(16.0, dt): fx.add({"p": tip + Fx.rv(0.14), "v": Vector3(0, 0.5, 0), "life": 0.4, "s": 0.24, "s1": 0.05, "c": ca if randf() < 0.5 else cb, "k": Fx.STAR, "a": 0.8})
	if at.call(0.43) or at.call(0.66): sam.play("strike")
	var push := sin(clampf((u - 0.42) / 0.14, 0.0, 1.0) * PI) * 0.45 + sin(clampf((u - 0.65) / 0.14, 0.0, 1.0) * PI) * 0.45
	sam.position += wf * push
	var one: bool = at.call(6.0 / 11.0)
	var two: bool = at.call(8.0 / 11.0)
	if one or two: shake = 1.6
	match k:
		"steam":
			if u > 0.36 and u < 0.56:      # it rolls over the ground
				var w := (u - 0.36) / 0.20
				for i in some(60.0, dt): fx.add({"p": sam.position.lerp(ground, w) + side * randf_range(-0.5, 0.5) + Vector3(0, 0.15, 0), "v": wf * 0.8 + Vector3(0, 0.5, 0), "life": 1.0, "s": 0.4, "s1": 1.1, "c": Color(1, 0.99, 0.96, 0.75), "k": Fx.PUFF, "rot": randf() * 6.0, "out": 0.8})
			if u > 0.53 and u < 0.90:      # and goes up under its feet
				for i in some(75.0, dt): fx.add({"p": ground + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.2, 0.4)), "v": Vector3(randf_range(-0.5, 0.5), randf_range(4.0, 6.0), 0), "drag": 1.1, "life": 1.0, "s": 0.35, "s1": 1.5, "c": Color(1, 1, 0.98, 0.7), "k": Fx.PUFF, "rot": randf() * 6.0, "out": 0.7})
				for i in some(60.0, dt): fx.add({"p": ground + Vector3(randf_range(-0.3, 0.3), 0, 0.3), "v": Vector3(randf_range(-1.4, 1.4), randf_range(4.0, 7.0), randf_range(0, 0.8)), "g": 9.0, "life": 1.1, "s": 0.20, "s1": 0.12, "c": Color(0.45, 0.85, 1.0), "k": Fx.DROP, "floor": 0.05})
				for i in some(26.0, dt): fx.add({"p": ground + Vector3(randf_range(-0.7, 0.7), 0.1, 0.5), "v": Vector3(0, 1.4, 0), "life": 0.5, "s": 0.5, "s1": 0.1, "c": Color(1.0, 0.55, 0.16), "k": Fx.FLAME, "a": 0.4})
				foe.position.y += 0.55 * sin((u - 0.53) / 0.37 * PI) + 0.05 * sin(clock * 30.0)
		"mountain":
			var r: MeshInstance3D = lg.rock
			var hit := 6.0 / 11.0
			r.visible = u > 0.40 and u < 8.0 / 11.0
			var y := 6.5 * (1.0 - pow(clampf((u - 0.40) / (hit - 0.40), 0.0, 1.0), 2.4)) + (0.42 if u < hit else 0.30 + 0.10 * absf(sin((u - hit) * 40.0)) * maxf(0.0, 1.0 - (u - hit) * 14.0))
			r.position = ground + Vector3(0, y, 0.25)
			r.rotation = Vector3(0.4 * (1.0 - clampf(u / hit, 0.0, 1.0)) * 6.0, u * 3.0 if u < hit else hit * 3.0, 0.1)
			if u > 0.38 and u < hit:
				for i in some(20.0, dt): fx.add({"p": r.position + Vector3(randf_range(-0.8, 0.8), 0.9, 0.4), "v": Vector3(0, 1.5, 0), "life": 0.5, "s": 0.5, "s1": 0.9, "c": Color(0.85, 0.95, 1.0, 0.7), "k": Fx.SWIRL, "rot": randf() * 6.0, "spin": 5.0})
				var sh := clampf((u - 0.38) / (hit - 0.38), 0.0, 1.0)      # its shadow gets there first
				fx.add({"p": ground + Vector3(0, 0.04, 0.4), "life": 0.09, "s": 0.4 + 2.2 * sh, "c": Color(0.08, 0.06, 0.05, 0.4 * sh), "k": Fx.PUFF, "a": 0.0})
			if one:
				fx.dust(ground + Vector3(0, 0, 0.5), 22, Color(0.86, 0.78, 0.62, 0.8), 0.7)
				for i in 18: fx.add({"p": ground + Vector3(randf_range(-0.6, 0.6), 0.2, 0.5), "v": Vector3(randf_range(-3, 3), randf_range(2.5, 5.0), randf_range(-0.5, 1.5)), "g": 10.0, "life": 1.0, "s": randf_range(0.12, 0.3), "c": Color(0.62, 0.55, 0.48), "k": Fx.STONE, "rot": randf() * 6.0, "spin": randf_range(-6, 6), "floor": 0.06})
				fx.add({"p": ground + Vector3(0, 0.2, 0.6), "life": 0.5, "s": 0.8, "s1": 5.0, "c": Color(1, 0.95, 0.8, 0.8), "k": Fx.HALO, "a": 0.6})
			foe.scale = Vector3(1.25, 0.32, 1.25) if u >= hit and u < 8.0 / 11.0 else Vector3.ONE.lerp(Vector3(0.85, 1.2, 0.85), maxf(0.0, sin(clampf((u - 8.0 / 11.0) * 6.0, 0.0, 1.0) * PI)))
			if two:
				for i in 34: fx.add({"p": ground + Vector3(randf_range(-0.8, 0.8), randf_range(0.2, 1.5), 0.4), "v": Vector3(randf_range(-4, 4), randf_range(1.5, 5.5), randf_range(-1, 2.5)), "g": 10.0, "life": 1.2, "s": randf_range(0.16, 0.46), "c": Color(0.62, 0.58, 0.50) if randf() < 0.7 else Color(0.45, 0.58, 0.26), "k": Fx.STONE, "rot": randf() * 6.0, "spin": randf_range(-7, 7), "floor": 0.07})
				fx.dust(ground + Vector3(0, 0.6, 0.6), 18, Color(0.90, 0.84, 0.70, 0.8), 0.7)
		"river":
			dimmed(1.0 - 0.55 * smoothstep(0.25, 0.40, u) * (1.0 - smoothstep(0.84, 1.0, u)))
			var m: MeshInstance3D = lg.moon
			var hit := 6.0 / 11.0
			m.visible = u > 0.34 and u < hit
			var up := foe.position + Vector3(0, 2.15, -0.7)
			m.position = up.lerp(ground, pow(clampf((u - 0.46) / (hit - 0.46), 0.0, 1.0), 2.0))
			m.scale = Vector3.ONE * maxf(0.001, 0.62 * smoothstep(0.34, 0.42, u))
			m.rotation.y = clock * 0.4
			if m.visible: fx.add({"p": m.position - fro * 0.6, "life": 0.16, "s": 3.4, "c": Color(0.80, 0.90, 1.0, 0.35), "k": Fx.GLOW, "a": 0.9})
			if one:
				for i in 4: fx.add({"p": ground + Vector3(0, 0.3, 0.4), "wait": i * 0.08, "life": 0.7, "s": 0.6, "s1": 4.0 + i * 1.4, "c": Color(0.75, 0.90, 1.0), "k": Fx.HALO, "a": 0.7})
				for i in 70: fx.add({"p": ground + Vector3(randf_range(-0.7, 0.7), 0.1, randf_range(0, 0.6)), "v": Vector3(randf_range(-2.8, 2.8), randf_range(3.0, 7.5), randf_range(-0.4, 1.4)), "g": 9.5, "life": 1.4, "s": randf_range(0.14, 0.34), "s1": 0.10, "c": Color(0.50, 0.80, 1.0) if i % 3 else Color(1.0, 0.98, 0.82), "k": Fx.DROP if i % 3 else Fx.GLOW, "a": 0.0 if i % 3 else 0.9, "floor": 0.05})
			if u > hit and u < 0.86:      # broken moonlight floats on the ground, and two of you walk on it
				for i in some(40.0, dt): fx.add({"p": ground + Vector3(randf_range(-2.2, 2.2), 0.05, randf_range(-0.4, 1.4)), "v": Vector3(0, 0.35, 0), "life": 0.7, "s": 0.26, "s1": 0.05, "c": Color(0.85, 0.94, 1.0), "k": Fx.STAR, "a": 0.9})
			if two: slashes(b, fro, [0.7, -0.9, 0.1], Color(0.70, 0.88, 1.0), 3.4)
		"kiln":
			var hot := smoothstep(0.34, 0.5, u) * (1.0 - smoothstep(0.85, 1.0, u))
			Look.g("key_pos", ground + Vector3(0, 0.7, 0.9))
			Look.g("key_col", Vector3(2.0, 0.85, 0.25) * hot)
			if u > 0.36 and u < 0.56:      # a crack of light runs to it
				var w := (u - 0.36) / 0.18
				for i in some(70.0, dt):
					var x := randf() * minf(w, 1.0)
					fx.add({"p": sam.position.lerp(ground, x) + side * 0.18 * sin(x * 17.0) + Vector3(0, 0.05, 0), "v": Vector3(0, randf_range(0.6, 1.5), 0), "life": 0.5, "s": 0.34, "s1": 0.06, "c": Color(1.0, 0.52, 0.12), "k": Fx.FLAME, "a": 0.5})
			if (u > 0.53 and u < 0.62) or (u > 0.71 and u < 0.84):
				var big := 1.0 if u < 0.65 else 1.5
				for i in some(110.0 * big, dt): fx.add({"p": ground + Vector3(randf_range(-0.4, 0.4), 0, randf_range(0, 0.5)), "v": Vector3(randf_range(-1.3, 1.3) * big, randf_range(3.5, 6.5) * big, randf_range(-0.2, 0.8)), "g": 8.5, "life": 0.95, "s": randf_range(0.3, 0.6) * big, "s1": 0.10, "c": Color(1.0, randf_range(0.36, 0.66), 0.12), "k": Fx.FLAME, "a": 0.45})
				for i in some(36.0, dt): fx.add({"p": ground + Vector3(randf_range(-0.4, 0.4), 0.2, 0.3), "v": Vector3(randf_range(-3, 3), randf_range(4, 7.5), randf_range(0, 1.6)), "g": 10.0, "life": 1.2, "s": randf_range(0.14, 0.32), "c": Color(0.42, 0.22, 0.16), "k": Fx.STONE, "rot": randf() * 6.0, "spin": 6.0, "floor": 0.06})
			if one or two: fx.add({"p": ground + Vector3(0, 0.4, 0.5), "life": 0.5, "s": 0.8, "s1": 5.5, "c": Color(1.0, 0.72, 0.30), "k": Fx.HALO, "a": 0.8})
		"string":
			dimmed(1.0 - 0.45 * smoothstep(0.25, 0.40, u) * (1.0 - smoothstep(0.88, 1.0, u)))
			var m: MeshInstance3D = lg.moon
			m.visible = u > 0.33
			m.position = foe.position + Vector3(0.75, 2.25, -1.3)
			m.scale = Vector3.ONE * maxf(0.001, 0.46 * smoothstep(0.33, 0.42, u) * (1.0 - smoothstep(0.93, 1.0, u)))
			fx.add({"p": m.position - fro * 0.5, "life": 0.16, "s": 2.6 * smoothstep(0.33, 0.42, u), "c": Color(1.0, 0.96, 0.75, 0.3), "k": Fx.GLOW, "a": 0.9})
			var ka: Actor = lg.kite
			ka.visible = u > 0.36 and u < 0.95
			var dive := clampf((u - 0.38) / 0.52, 0.0, 0.999) * 3.0
			var n := int(dive)
			var w := dive - n
			var from: Vector3 = m.position + side * [1.4, -1.6, 0.3][n] + Vector3(0, -0.4, 0.9)
			var through: Vector3 = b + side * [-1.7, 1.7, -0.2][n] + Vector3(0, [0.1, 0.1, 1.2][n], 0.6)
			var p := from.lerp(b + fro * 0.35, w * 2.0) if w < 0.5 else (b + fro * 0.35).lerp(through, (w - 0.5) * 2.0)
			place(ka, p - Vector3(0, 0.6, 0), through if w < 0.5 else through + (through - b), "strike" if ka.last == Vector3.INF else "", dt)
			for i in some(60.0, dt): fx.add({"p": p + Fx.rv(0.15), "life": 0.4, "s": 0.4, "s1": 0.08, "c": Color(0.62, 0.95, 0.80) if randf() < 0.6 else Color(1, 0.95, 0.7), "k": Fx.SWIRL if randf() < 0.4 else Fx.STAR, "a": 0.6, "rot": randf() * 6.0, "spin": 5.0})
			for i in 9:      # the line that holds it
				var q := i / 8.0
				fx.add({"p": p.lerp(m.position, q) - Vector3(0, sin(q * PI) * 0.35, 0), "life": 0.09, "s": 0.09, "c": Color(1, 0.97, 0.82), "k": Fx.GLOW, "a": 0.9})
			for i in 3:
				if at.call(0.38 + 0.52 * (i + 0.5) / 3.0):
					slashes(b, fro, [[0.5], [-0.7], [2.2]][i], Color(1.0, 0.95, 0.72), 2.8)
					fx.burst(b + fro * 0.4, Color(0.70, 1.0, 0.85), 12, 3.4)
					shake = 1.2
		"swallowed":
			var hit := 6.0 / 11.0
			var dark := smoothstep(0.26, 0.40, u) * (1.0 - smoothstep(8.0 / 11.0 - 0.02, 8.0 / 11.0 + 0.05, u))
			dimmed(1.0 - 0.86 * dark)
			Look.g("key_pos", b + Vector3(0, 1.6, 1.0))
			Look.g("key_col", Vector3(0.55, 0.35, 1.1) * dark * 1.3)
			var sn: Actor = lg.snake
			var rise := smoothstep(0.36, 0.47, u) * (1.0 - smoothstep(0.70, 0.76, u))
			var bite := smoothstep(0.49, hit, u) * (1.0 - smoothstep(0.62, 0.70, u))
			sn.visible = rise > 0.01
			if sn.visible:
				place(sn, foe.position + wf * (1.5 - 0.9 * bite) + Vector3(0, -3.0 * (1.0 - rise) - 0.5 * bite, 0), sam.position, "strike" if at.call(0.48) else "", dt)
				sn.rotation.x = 0.0
				for i in some(22.0, dt): fx.add({"p": sn.position + Vector3(randf_range(-1.2, 1.2), 0.3 + randf(), 0.8), "v": Vector3(0, 0.6, 0), "life": 1.0, "s": 0.4, "s1": 1.1, "c": Color(0.30, 0.12, 0.52, 0.55), "k": Fx.PUFF, "rot": randf() * 6.0})
			if one:
				for i in 26:
					var v := Fx.rv().normalized()
					fx.add({"p": b + v * 1.6, "v": -v * 3.4, "life": 0.45, "s": 0.4, "s1": 0.08, "c": Color(0.62, 0.36, 1.0), "k": Fx.GLOW if i % 2 else Fx.STAR, "a": 0.8})
				slashes(b, fro, [1.4, 1.75], Color(0.72, 0.46, 1.0), 3.2)
			var m: MeshInstance3D = lg.moon      # and out it comes again
			m.visible = u >= 8.0 / 11.0
			var o := clampf((u - 8.0 / 11.0) / 0.20, 0.0, 1.0)
			m.position = b + Vector3(0, 0.2 + 1.45 * (1.0 - pow(1.0 - o, 3.0)), -0.7)
			m.scale = Vector3.ONE * maxf(0.001, 0.55 * smoothstep(0.0, 0.35, o) * (1.0 - smoothstep(0.92, 1.0, u)))
			if m.visible: fx.add({"p": m.position - fro * 0.5, "life": 0.16, "s": 3.6, "c": Color(1.0, 0.97, 0.80, 0.4), "k": Fx.GLOW, "a": 0.9})
			if two:
				fx.burst(b + fro * 0.5, Color(1.0, 0.96, 0.78), 34, 4.6)
				for i in 3: fx.add({"p": b, "wait": i * 0.09, "life": 0.7, "s": 0.6, "s1": 4.5 + i, "c": Color(1.0, 0.95, 0.76), "k": Fx.HALO, "a": 0.8})
			if u > 0.74:      # what it took comes back to you
				for i in some(40.0, dt):
					var from := b + Fx.rv(0.4)
					fx.add({"p": from, "v": (a - from) / 0.6 + Vector3(0, 1.4, 0), "g": 4.7, "life": 0.6, "s": 0.26, "s1": 0.08, "c": Color(1.0, 0.95, 0.75) if randf() < 0.5 else Color(0.70, 0.50, 1.0), "k": Fx.GLOW, "a": 0.9})
		"kizuna":
			var n: int = lg.all.size()
			for i in n:      # everyone you have walked with, one by one
				var s: Actor = lg.all[i]
				var t0 := 0.33 + 0.03 * i
				var go := 0.45 + 0.23 * i / maxf(1.0, n - 1.0)
				s.visible = u > t0 and u < go + 0.06
				var an := lerpf(-1.25, 1.25, i / maxf(1.0, n - 1.0))
				var stand := sam.position - wf * (0.15 + 0.5 * cos(an)) + side * sin(an) * 1.25 + Vector3(0, 0.75 + 0.35 * cos(an), 0)
				var w := smoothstep(0.0, 1.0, clampf((u - go) / 0.06, 0.0, 1.0))
				if s.visible:
					var p := stand.lerp(b - Vector3(0, 0.3, 0), w) + Vector3(0, sin(w * PI) * 0.7, 0)
					place(s, p, foe.position, "strike" if at.call(go) else "", dt)
					s.set_flash(Color(1.8, 1.6, 1.2, maxf(1.0 - (u - t0) * 14.0, w)))
					s.scale = Vector3.ONE * smoothstep(t0, t0 + 0.03, u)
					var c: Color = bl.GLOW.get(s.who, glow)
					for j in some(24.0 + 70.0 * w, dt): fx.add({"p": p + Vector3(0, 0.3, 0) + Fx.rv(0.16), "life": 0.5, "s": 0.32, "s1": 0.05, "c": c, "k": Fx.STAR if randf() < 0.5 else Fx.GLOW, "a": 0.9})
				if at.call(go + 0.055):
					fx.burst(b + fro * 0.4 + Fx.rv(0.3), bl.GLOW.get(s.who, glow), 12, 3.4)
					shake = 1.0
			for i in lg.more.size():      # and the ones resting at the shrine send their light
				var go: float = 0.44 + 0.24 * i / maxf(1.0, lg.more.size() - 1.0)
				var w: float = (u - go) / 0.07
				if w < 0.0 or w > 1.0: continue
				var from := sam.position + side * (4.0 if i % 2 else -4.0) + Vector3(0, 1.4 + 0.5 * (i % 3), 0)
				var p := from.lerp(b, w * w) + Vector3(0, sin(w * PI) * 1.2, 0)
				for j in some(80.0, dt): fx.add({"p": p + Fx.rv(0.1), "life": 0.45, "s": 0.42, "s1": 0.05, "c": bl.GLOW.get(lg.more[i], glow), "k": Fx.STAR if randf() < 0.4 else Fx.GLOW, "a": 0.9})
			var rays := smoothstep(0.62, 8.0 / 11.0, u) * (1.0 - smoothstep(0.88, 1.0, u))
			Look.g("key_pos", b + Vector3(0, 1.0, 1.2))
			Look.g("key_col", Vector3(1.6, 1.2, 0.55) * rays)
			if two:
				slashes(b, fro, [0.72], Color(1.0, 0.92, 0.55), 4.6)
				slashes(b, fro, [0.72], Color(1.0, 0.35, 0.28), 3.4)
				fx.burst(b + fro * 0.5, Color(1.0, 0.90, 0.55), 40, 5.4)
				for i in 4: fx.add({"p": b, "wait": i * 0.08, "life": 0.8, "s": 0.8, "s1": 5.0 + i * 1.5, "c": Color(1.0, 0.92, 0.60) if i % 2 == 0 else Color(1.0, 0.50, 0.40), "k": Fx.HALO, "a": 0.8})
			if u > 8.0 / 11.0:
				for i in some(50.0, dt): fx.add({"p": b + Vector3(randf_range(-2, 2), randf_range(0.6, 2.4), randf_range(-0.6, 1.0)), "v": Vector3(-0.3, -0.5, 0.1), "life": 1.5, "s": 0.13, "c": Color(1.0, 0.86, 0.50) if randf() < 0.6 else Color(1.0, 0.52, 0.46), "k": Fx.PETAL, "rot": randf() * 6.0, "spin": 3.0, "sway": 0.8})
	if one and k != "string" and k != "swallowed": slashes(b, fro, [0.7], glow.lerp(Color.WHITE, 0.35), 3.0)


func slashes(b: Vector3, fro: Vector3, turns: Array, c: Color, size: float) -> void:
	for i in turns.size(): fx.add({"p": b + fro * 0.9 + Vector3(0, 0.3, 0), "wait": i * 0.09, "life": 0.34, "s": size * 0.8, "s1": size * 1.25, "c": c, "k": Fx.SLASH, "a": 0.8, "rot": turns[i]})


# Things in the air that belong to the place.
func ambient(dt: float) -> void:
	if air_q != quality:
		if air3d: air3d.queue_free()
		air_q = quality
		air3d = Sky3D.new().setup(quality, [0.22, 0.55, 1.0, 1.6], Vector2(60, 24))
		add_child(air3d)
	air3d.show_at(Vector3(0, 0, -2.0), air_now)
	next_petal -= dt
	if next_petal > 0.0: return
	next_petal = 0.22
	var c := Vector3(0, 0, -1)
	if dark > 0.6 and air_now.y < 0.3 and base in ["komori", "tsurugi", "kawase", "fuuga", "tenku"] and set_name_ in BY_HOUR:
		fx.add({"p": Vector3(randf_range(-4, 4), randf_range(0.2, 1.6), randf_range(-5, 0)), "v": Vector3(0.1, 0.08, 0), "life": 3.0, "s": 0.15, "c": Color(0.86, 1.0, 0.42), "k": Fx.GLOW, "a": 0.85, "sway": 0.5})
	match base:
		"title": fx.petals(Vector3(-0.8, 1.6, 0.4), Vector3(2.6, 2.6, 1.6))
		"night":
			fx.petals(Vector3(0, 1.6, -1.0), Vector3(3, 2, 2), Color(0.95, 0.72, 0.9))
			fx.add({"p": Vector3(randf_range(-4, 4), 0.3, randf_range(-5, -3)), "v": Vector3(0.1, 0.9, 0), "life": 2.4, "s": 0.13, "s1": 0.03, "c": Color(0.80, 0.42, 1.0), "k": Fx.GLOW, "a": 0.9, "sway": 0.5})
		"tsurugi", "tenku": fx.petals(Vector3(0, 1.8, -1.0), Vector3(3, 2, 2.5), Color(0.95, 0.42, 0.22) if base == "tsurugi" else Color(0.86, 0.70, 1.0))
		"komori": fx.petals(Vector3(0, 1.8, -1.5), Vector3(3, 2, 2.5), Color(0.62, 0.80, 0.30))
		"fuuga": fx.add({"p": Vector3(-4, randf_range(0.4, 3), randf_range(-4, 1)), "v": Vector3(3.0, 0.1, 0), "life": 2.4, "s": 0.09, "c": Color(0.75, 0.9, 0.5), "k": Fx.PETAL, "spin": 4.0, "sway": 0.6})
		"hotaru": fx.add({"p": Vector3(randf_range(-4, 4), randf_range(0.2, 1.8), randf_range(-5, 1)), "v": Vector3(0.1, 0.1, 0), "life": 3.0, "s": 0.16, "c": Color(1.0, 0.92, 0.45), "k": Fx.GLOW, "a": 0.8, "sway": 0.5})
		"shrine": fx.add({"p": Vector3(randf_range(-4, 4), 0.1, randf_range(-5, 1)), "v": Vector3(0, 0.7, 0), "life": 2.6, "s": 0.2, "s1": 0.04, "c": Color(0.72, 0.42, 1.0), "k": Fx.GLOW, "a": 0.8, "sway": 0.4})
	if foe and foe.visible and game.B != null and game.B.blighted and not game.B.calm:
		for i in 2: fx.add({"p": foe.position + Vector3(randf_range(-0.7, 0.7), randf_range(0.1, foe.tall), randf_range(-0.3, 0.5)), "v": Vector3(0, 0.5, 0), "life": 1.3, "s": 0.16, "s1": 0.03, "c": Color(0.82, 0.55, 1.0), "k": Fx.GLOW, "a": 0.8, "sway": 0.5})


func frame_cam(title: bool, wide: bool, vp: Vector2, _dt: float, forging := false) -> void:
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
	elif forging:
		fov = 32.0 if wide else rad_to_deg(2.0 * atan(tan(deg_to_rad(16.2)) / asp))
		var z: float = fg.get("zoom", 0.0)
		var v: float = fg.get("up", 0.0)
		pos = (Vector3(0, 1.62, 5.3) if wide else Vector3(0, 1.75, 5.4)).lerp(Vector3(0, 1.45, 4.5) if wide else Vector3(0, 1.6, 4.7), z)
		to = (Vector3(0, 0.52, 0) if wide else Vector3(0, 0.44, 0)).lerp(Vector3(0, 0.50, 0) if wide else Vector3(0, 0.38, 0), z)
		pos = pos.lerp(FORGED + (Vector3(0.62, 0.16, 3.5) if wide else Vector3(0, 0.10, 3.9)), v)
		to = to.lerp(FORGED + (Vector3(0.62, 0.0, 0) if wide else Vector3(0, -0.40, 0)), v)
	elif wide:
		pos = Vector3(-0.8, 2.5, 7.4); to = Vector3(-0.08, 0.44, -0.6); fov = 36.0
	else:
		pos = Vector3(0.0, 2.55, 6.0); to = Vector3(0.0, 0.32 - (0.714 - crop) * 6.0, -0.4)
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(17.9)) / asp))
	if not title and not forging and game.B != null and game.B.focus > 0.0 and pal:   # close on your spirit
		var u: float = smoothstep(0.0, 1.0, game.B.focus)
		var p := pal.position
		var d := (pal.tall * 0.5 + 0.55) * (3.6 if wide else 4.4) * 34.0 / fov
		pos = pos.lerp(p + Vector3(-0.10 * d, 0.42 * d * 0.5, d), u)
		to = to.lerp(p + Vector3(0, pal.tall * 0.5 - d * tan(deg_to_rad(fov) / 2.0) * 0.36, 0), u)
	if not lg.is_empty() and sam and foe:      # a legend's strike: close on the two of them, then on the foe
		var u: float = lg.was
		var w0 := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.34, 0.46, u))
		var w1 := smoothstep(0.36, 0.50, u if lg.kind != "kizuna" else u - 0.22) * (1.0 - smoothstep(0.88, 1.0, u))
		var c0 := (spots(wide)[0] + spots(wide)[1]) * 0.5 as Vector3
		var c1 := spots(wide)[2] as Vector3
		var y := to.y
		pos = pos.lerp(pos + (c0 + Vector3(0, 1.1, 0) - pos) * 0.24, w0).lerp(pos + (c1 + Vector3(0, 1.5, 0) - pos) * (0.34 if wide else 0.30), w1)
		to = to.lerp(Vector3(c0.x * 0.7, y + 0.08, c0.z * 0.5), w0).lerp(Vector3(c1.x * 0.75, y + 0.55, c1.z * 0.8), w1)
	pos.x += sin(clock * 0.25) * 0.10
	pos.y += sin(clock * 0.21 + 1.0) * 0.05
	if shake > 0.02 and not title:
		pos += Vector3(sin(clock * 71.0), cos(clock * 83.0), 0) * 0.06 * shake
	cam.position = pos
	cam.look_at(to)
	var near := 0.6
	var hf := 2.0 * near * tan(deg_to_rad(fov) / 2.0)
	cam.set_frustum(hf * crop, Vector2(0, hf * (1.0 - crop) / 2.0), near, 60.0)
	if title and game.mode == "maker":
		game.maker.frame(cam, sam.position, vp, _dt)
		pos = cam.position
		fov = cam.fov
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
