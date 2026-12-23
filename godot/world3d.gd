# Kizuna - Spirit Samurai. (c) 2026 Prisinisim. All rights reserved.
# The 3D view of the world: a tilted camera over handmade-looking land, with the
# people and spirits walking through it. The rules stay on the grid in game.gd;
# this node only shows them.
extends Node3D

const PITCH := 50.0      # camera angle down from level, degrees
const FOV := 32.0
const CH := 8            # props are drawn in squares of this many cells
const MOOD := {"hotaru": "golden", "tenku": "dusk", "hotaru_glade": "moon"}
const GRASS := {         # the colour of the grass in each place
	"komori": Color(1, 1, 1), "tsurugi": Color(1.06, 0.98, 0.86), "hotaru": Color(1.10, 0.98, 0.80),
	"kawase": Color(0.94, 1.02, 1.0), "fuuga": Color(0.98, 1.04, 0.90), "tenku": Color(0.86, 0.96, 1.06),
}

var game = null
var built_for = null
var cam: Camera3D
var holder: Node3D
var room: Node3D
const GAZE := 0.42         # people and spirits look up a little, so faces read from above
var me: Actor
var pal: Actor
var wears := ""      # the paired blade on your back
var pal_id := ""
var trail: Array[Vector3] = []
var people := {}
var things := {}          # Vector2i -> {tile name: Node3D}
var bubble: Sprite3D
var veils := {}            # Vector2i -> bushes that part for the moon rabbit
var worn_mask := ""
var sink := 0.0
var pal_sink := 0.0
var ground_mat: ShaderMaterial
var mood := ""
var lmap: Texture2D
var smap: Texture2D
var lrect := Rect2()
var wide := 8.0           # how many cells fit across the screen
var quality := 2          # 0 low, 1 middle, 2 high
var grass_nodes: Array = []
var look_at := Vector3.ZERO
var snap_cam := true
var zoom := 1.0           # only the test tool changes this
var fx: Fx
var air := 0.0
var steam: Array = []
var seen_glow = null
var seen_happy := -999
static var mats := {}


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 1.0
	cam.far = 90.0
	cam.rotation_degrees = Vector3(-PITCH, 0, 0)
	add_child(cam)


static func mat_of(n: String) -> ShaderMaterial:
	var k := "model"
	for a in Look.LEAFY: if n.begins_with(a): k = "leaf"
	for a in Look.GRASSY: if n.begins_with(a): k = "grass"
	if n.begins_with("house") or n.begins_with("torii"): k = "house"
	if not mats.has(k):
		var m := Look.mat_for({"model": "x", "leaf": "tree", "grass": "grass", "house": "x"}[k])
		if k == "house": m.set_shader_parameter("cut", true)
		mats[k] = m
	return mats[k]


static func hash2(x: int, y: int) -> int:
	return absi((x * 374761393 + y * 668265263) ^ (x * y * 2246822519)) % 1000


func tile(x: int, y: int) -> String:
	if y < 0 or y >= game.world.h or x < 0 or x >= game.world.w:
		var near: String = game.D.tiles[game.world.map[clampi(y, 0, game.world.h - 1)][clampi(x, 0, game.world.w - 1)]]
		return near if near == "gap" or (near in ["water", "deepwater"] and game.world.def.get("open", false)) else "tree"
	return game.D.tiles[game.world.map[y][x]]


# ------------------------------------------------------------------ building
func batch(parent: Node3D, n: String, xf: Array, tints = null) -> MultiMeshInstance3D:
	return batch_mesh(parent, n, xf, tints)


static func batch_mesh(parent: Node3D, n: String, xf: Array, tints = null) -> MultiMeshInstance3D:
	var mesh := Actor.get_mesh(n)
	if mesh == null or xf.is_empty(): return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, tints[i] if tints != null else Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat_of(n)
	parent.add_child(node)
	return node


func prop(parent: Node3D, n: String, at: Vector3, yaw := 0.0, sc := 1.0) -> Node3D:
	var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
	return batch(parent, n, [Transform3D(b, at)])


func build() -> void:
	built_for = game.world
	if holder: holder.queue_free()
	holder = Node3D.new()
	add_child(holder)
	people = {}
	things = {}
	veils = {}
	game.masks.seen = 1.0 if game.masks.worn() == "rabbit" else 0.0
	grass_nodes = []
	mood = ""
	pal = null
	pal_id = ""
	trail = []
	snap_cam = true
	steam = []
	fx = Fx.new().setup(150)
	holder.add_child(fx)
	if game.world.indoor:
		build_room()
	else:
		build_land()
	me = Actor.new().setup("player", 0.86, [0, 6, 8][quality])
	me.gaze = GAZE
	wears = ""
	worn_mask = ""
	sink = 0.0
	pal_sink = 0.0
	holder.add_child(me)
	for n in game.world.npcs:
		var a := Actor.new()
		if n.has("spirit"):
			a.setup(n.spirit, 0.80, [5, 8, 10][quality])
			if n.get("blighted", false): a.set_tint(Color(0.78, 0.60, 0.95))
		else:
			a.setup(look_of(n.id, n.sprite), 0.86)
		a.gaze = GAZE
		holder.add_child(a)
		people[n.id] = a
	bubble = Sprite3D.new()
	bubble.texture = load("res://art/bubble.png")
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.pixel_size = 0.0052
	bubble.no_depth_test = true
	bubble.render_priority = 5
	bubble.shaded = false
	bubble.visible = false
	holder.add_child(bubble)


func build_land() -> void:
	var w: int = game.world.w
	var h: int = game.world.h
	var area: String = game.world.area
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/%s.json" % area))
	var pad: int = data.pad
	lmap = load("res://world/%s.png" % area)
	lrect = Rect2(-pad, -pad, w + pad * 2, h + pad * 2)
	smap = load("res://world/%s_s.png" % area)
	Look.ground_map(lmap, lrect, smap)
	var pm := PlaneMesh.new()
	pm.size = Vector2(w + pad * 2, h + pad * 2)
	var gr := MeshInstance3D.new()
	gr.mesh = pm
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://shaders/ground.gdshader")
	ground_mat.set_shader_parameter("nz", load("res://art/gnoise.png"))
	var town: String = area.split("_")[0]
	var gt: Color = GRASS[town]
	for k in [["grass_a", Color(0.23, 0.43, 0.16)], ["grass_b", Color(0.38, 0.58, 0.23)]]:
		ground_mat.set_shader_parameter(k[0], Color(k[1].r * gt.r, k[1].g * gt.g, k[1].b * gt.b))
	ground_mat.set_shader_parameter("wild", wild_map(w, h))
	ground_mat.set_shader_parameter("wild_rect", Vector4(-1, -1, 1.0 / (w + 2), 1.0 / (h + 2)))
	gr.material_override = ground_mat
	gr.layers = 2
	_find_water(w, h)
	gr.position = Vector3(w / 2.0, 0, h / 2.0)
	holder.add_child(gr)
	# everything that never moves
	for n in data.items:
		var sq := {}
		for it in data.items[n]:
			var key := Vector2i(floori(it[0] / CH), floori(it[1] / CH))
			if not sq.has(key): sq[key] = [[], []]
			sq[key][0].append(Transform3D(Basis(Vector3.UP, deg_to_rad(it[2])).scaled(Vector3.ONE * it[3]), Vector3(it[0], 0, it[1])))
			sq[key][1].append(Color(it[4], it[5], it[6]))
		for key in sq:
			batch(holder, n, sq[key][0], sq[key][1])
	build_grass(w, h, gt)
	for y in h:
		for x in w:
			var t := tile(x, y)
			var c := Vector3(x + 0.5, 0, y + 0.5)
			var hs := hash2(x, y)
			match t:
				"chest", "chest_open":
					_rest(c, 0.36, 0.62)
					things[Vector2i(x, y)] = {"chest": prop(holder, "chest", c), "chest_open": prop(holder, "chest_open", c)}
				"bramble":
					things[Vector2i(x, y)] = {"bramble": prop(holder, "bramble", c, (hs % 4) * PI / 2)}
				"boulder":
					var b := prop(holder, "boulder", c, hs * 0.0063)
					_rest(c, 0.42, 0.80).reparent(b)
					things[Vector2i(x, y)] = {"boulder": b}
				"veil":
					veils[Vector2i(x, y)] = _veil(c, hs)
				"mist":
					things[Vector2i(x, y)] = {"mist": _mist(c)}
				"deepwater", "stones":
					things[Vector2i(x, y)] = {"stones": prop(holder, "step", c, hs * 0.0063)}


func _veil(c: Vector3, hs: int) -> Node3D:
	var n := Node3D.new()
	n.position = c
	holder.add_child(n)
	for i in 2:
		var at := Vector3((i - 0.5) * 0.46, 0, (0.14 if i == hs % 2 else -0.16))
		batch(n, "bush%d" % (1 + (hs / 3 + i) % 3), [Transform3D(Basis(Vector3.UP, hs * 0.0063 + i * 2.0).scaled(Vector3.ONE * (1.02 + 0.12 * ((hs + i) % 3))), at)], [Color(0.34, 0.62, 0.20)])
	return n


func _mist(c: Vector3) -> Node3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var qm := QuadMesh.new()
	qm.size = Vector2(1.9, 1.5)
	mm.mesh = qm
	mm.instance_count = 4
	for i in 4:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3((i % 2 - 0.5) * 0.6, 0.45 + 0.28 * (i / 2), (i - 1.5) * 0.24)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/mist.gdshader")
	m.set_shader_parameter("nz", load("res://art/gnoise.png"))
	n.material_override = m
	n.position = c
	holder.add_child(n)
	return n


# one dot per square: red where wild grass grows (dark ground with a clear edge), green where the
# ground falls away, blue where a moonlit trail is hidden
func wild_map(w: int, h: int) -> ImageTexture:
	var im := Image.create(w + 2, h + 2, false, Image.FORMAT_RGB8)
	for y in range(-1, h + 1):
		for x in range(-1, w + 1):
			var t := tile(x, y)
			im.set_pixel(x + 1, y + 1, Color(float(t == "tallgrass"), float(t == "gap"), float(t == "veil")))
	return ImageTexture.create_from_image(im)


# ------------------------------------------------------------------ the water's mirror
# Where there is water in view, the place is drawn once more upside down and laid into it.
var mirror: SubViewport
var mcam: Camera3D
var waters := []
var mirror_on := 0.0
var mirror_odd := false

func _find_water(w: int, h: int) -> void:
	waters = []
	mirror_on = 0.0
	var im := lmap.get_image()
	if im.is_compressed(): im.decompress()
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var p := (Vector2(x + 1, y + 1) - lrect.position) / lrect.size * Vector2(im.get_size())
			if im.get_pixel(clampi(int(p.x), 0, im.get_width() - 1), clampi(int(p.y), 0, im.get_height() - 1)).g > 0.52: waters.append(Vector2(x + 1, y + 1))


func _mirror(dt: float) -> void:
	if mirror == null:
		mirror = SubViewport.new()
		mirror.world_3d = get_viewport().find_world_3d()
		mirror.transparent_bg = true
		mirror.size = Vector2i(64, 64)
		mirror.positional_shadow_atlas_size = 0
		mcam = Camera3D.new()
		mcam.cull_mask = 1
		mcam.fov = FOV
		mirror.add_child(mcam)
		add_child(mirror)
	var near := false
	if quality > 0 and visible and not game.world.indoor and game.fade <= 0.9:
		var asp: float = cam.get_viewport().get_visible_rect().size.aspect()
		var hw := wide / 2.0 + 1.5
		var hh := wide / asp / 2.0 / sin(deg_to_rad(PITCH)) + 2.0
		for p in waters:
			if absf(p.x - look_at.x) < hw and absf(p.y - look_at.z) < hh:
				near = true
				break
	mirror_on = move_toward(mirror_on, 1.0 if near else 0.0, dt * 4.0)
	mirror_odd = not mirror_odd      # a phone draws the mirror every other frame
	if mirror_on <= 0.0: mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif quality > 1: mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif mirror_odd: mirror.render_target_update_mode = SubViewport.UPDATE_ONCE
	if mirror_on > 0.0:
		var s: Vector2i = Vector2i(Vector2(cam.get_viewport().size) * (0.4 if quality > 1 else 0.33))
		if mirror.size != s: mirror.size = s
		mcam.position = Vector3(cam.position.x, -cam.position.y, cam.position.z)
		mcam.rotation_degrees = Vector3(PITCH, 0, 0)
		mcam.near = cam.near
		mcam.far = cam.far
	if ground_mat:
		ground_mat.set_shader_parameter("mirror", mirror.get_texture())
		ground_mat.set_shader_parameter("mirrored", mirror_on)


# A chest or a stone rests on the ground: the same soft shadow people have.
func _rest(at: Vector3, r: float, tall: float) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(3, 3)
	var n := MeshInstance3D.new()
	n.mesh = pm
	n.layers = 2
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shadow.gdshader")
	m.set_shader_parameter("size", Vector2(r, tall))
	n.material_override = m
	n.position = at + Vector3(0, 0.015, 0)
	holder.add_child(n)
	return n


func build_grass(w: int, h: int, gt: Color) -> void:
	var drift := FastNoiseLite.new()
	drift.seed = 11
	drift.frequency = 0.16
	var sq := {}
	for y in range(-1, h + 1):
		for x in range(-1, w + 1):
			var t := tile(x, y)
			var hs := hash2(x, y)
			var key := Vector2i(floori(float(x) / CH), floori(float(y) / CH))
			var put := []
			match t:
				"grass", "flowers":
					put.append("grass%d" % (1 + hs % 3))
				"tallgrass":
					put.append("tall%d" % (1 + hs % 2))
				"tree":
					if hs % 2 == 0: put.append("grass%d" % (1 + hs % 3))
				"lantern", "sign", "shrine", "bramble", "boulder", "fence":
					put.append("grass3")
			if t == "flowers":
				put.append(["fl_pink", "fl_white", "fl_blue", "fl_red"][(hs / 7) % 4])
				put.append(["fl_white", "fl_pink"][(hs / 5) % 2])
			elif t == "grass" and drift.get_noise_2d(x, y) > 0.16 + 0.10 * float(hs % 10) / 10.0:   # flowers in drifts, thick in the middle
				var pal: Array = [["fl_white", "fl_pink"], ["fl_blue", "fl_white"], ["fl_pink", "fl_red"], ["fl_white", "fl_blue"]][hash2(x / 9, y / 9) % 4]
				put.append(pal[0])
				if hs % 3 > 0: put.append(pal[1])
			elif t == "grass" and hs % 100 < 11:
				put.append(["fl_white", "fl_pink", "fl_white", "fl_blue"][(hs / 100) % 4])
			for n in put:
				if not sq.has([n, key]): sq[[n, key]] = [[], []]
				var r := (hs / 3 + put.find(n)) % 4 * PI / 2
				var v := 0.90 + 0.20 * float((hs / 11) % 10) / 10.0
				sq[[n, key]][0].append(Transform3D(Basis(Vector3.UP, r), Vector3(x + 0.5, 0, y + 0.5)))
				if n.begins_with("tall"):   # wild grass keeps its own colour in every land
					sq[[n, key]][1].append(Color(v, v, v).lerp(Color(gt.r * v, gt.g * v, gt.b * v), 0.2))
				else:
					sq[[n, key]][1].append(Color(gt.r * v, gt.g * v, gt.b * v))
	for k in sq:
		var node := batch(holder, k[0], sq[k][0], sq[k][1])
		if node:
			node.layers = 2
			grass_nodes.append(node)


# ------------------------------------------------------------------ indoors
const PAINT := {"tsurugi": Vector3(0.96, 0.88, 0.70), "hotaru": Vector3(0.98, 0.77, 0.64), "kawase": Vector3(0.72, 0.89, 0.98), "fuuga": Vector3(0.80, 0.93, 0.70), "tenku": Vector3(0.84, 0.78, 0.98)}

func _room_mat(kind: int, box: Vector4) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/room.gdshader")
	m.set_shader_parameter("nz", load("res://art/gnoise.png"))
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("box", box)
	m.set_shader_parameter("paint", PAINT.get(game.world.area.split("_")[0], Vector3(0.95, 0.88, 0.74)))
	return m


func _slab(r: Rect2, y: float, m: Material) -> void:
	var n := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = r.size
	n.mesh = pm
	n.material_override = m
	n.position = Vector3(r.position.x + r.size.x / 2.0, y, r.position.y + r.size.y / 2.0)
	holder.add_child(n)


func _wall(a: Vector3, b: Vector3, m: ShaderMaterial, orig: float) -> void:
	var n := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = b - a
	n.mesh = bm
	var k: ShaderMaterial = m.duplicate()
	k.set_shader_parameter("orig", orig)
	k.set_shader_parameter("high", b.y)
	n.material_override = k
	n.position = (a + b) / 2.0
	holder.add_child(n)


func build_room() -> void:
	var w: int = game.world.w
	var h: int = game.world.h
	var id: String = game.world.area
	var town: String = id.split("_")[0]
	var what: String = id.split("_")[1]
	lmap = load("res://world/room_%s.png" % what)
	lrect = Rect2(-2, -2, w + 4, h + 4)
	smap = null
	Look.ground_map(lmap, lrect)
	var z0 := 0.9 if what == "onsen" else 1.35      # where the back wall stands
	var x0 := 0.90
	var x1 := w - 0.90
	var z1 := h - 0.12
	var box := Vector4(x0, z0, x1, z1 + 2.0)
	# floors, in blocks of the same kind
	var floors := {}
	for y in range(0, h):
		for x in range(0, w):
			var t := tile(x, y)
			var k := 0
			if t == "tatami": k = 1
			elif what == "onsen" and y <= 4: k = 3
			elif what in ["dojo", "home"] and y < 2: k = 1
			if not floors.has(k): floors[k] = Rect2(x, y, 1, 1)
			else: floors[k] = floors[k].merge(Rect2(x, y, 1, 1))
	for k in floors:
		var r: Rect2 = floors[k].intersection(Rect2(x0, z0, x1 - x0, z1 - z0))
		_slab(r, 0.004 if k == 1 else (0.002 if k == 3 else 0.0), _room_mat(k, box))
		if k == 1:      # a dark edge where the straw mats meet the boards
			prop_box(Vector3(r.get_center().x, 0.012, r.end.y), Vector3(r.size.x, 0.024, 0.07), Color(0.42, 0.24, 0.14))
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.115, 0.075, 0.062)
	_slab(Rect2(-30, -30, w + 60, h + 60), -0.30, dark)
	var wm := _room_mat(2, box)
	var top := 2.35
	wm.set_shader_parameter("span", (x1 - x0) / roundf((x1 - x0) / 2.0))
	_wall(Vector3(x0 - 0.22, -0.3, z0 - 0.22), Vector3(x1 + 0.22, top, z0), wm, x0)
	_wall(Vector3(x0 - 0.22, -0.3, z0), Vector3(x0, top, z1), wm, z0)
	_wall(Vector3(x1, -0.3, z0), Vector3(x1 + 0.22, top, z1), wm, z0)
	prop_box(Vector3(w / 2.0, -0.12, z1 + 0.06), Vector3(x1 - x0 + 0.44, 0.30, 0.14), Color(0.42, 0.24, 0.14))
	# what stands in each square
	var put := {}
	var pool := Rect2()
	for y in h:
		for x in w:
			var t := tile(x, y)
			var c := Vector3(x + 0.5, 0, y + 0.5)
			var hs := hash2(x, y)
			match t:
				"scroll":
					if what == "dojo": _add(put, "ban_" + town, Vector3(c.x, 0.12, z0 + 0.02))
					elif what != "onsen": _add(put, "scroll", Vector3(c.x, 0.30, z0 + 0.01), 0.0, 1.15)
				"shelf": _add(put, "shelf", Vector3(c.x, 0, z0 + 0.20 if y == 1 else c.z), 0.0, 1.04)
				"counter": _add(put, "counter", c + Vector3(0, 0, 0.02))
				"pillar": _add(put, "pillar", c)
				"rock": _add(put, "rock%d" % (1 + hs % 2), c + Vector3((hs % 7 - 3) * 0.02, -0.04, 0.0), hs * 0.0063, 0.86 + (hs % 5) * 0.05)
				"mat":
					if tile(x - 1, y) == "mat": _add(put, "doormat", Vector3(x, 0.004, y + 0.36))
				"pool": pool = Rect2(x, y, 1, 1) if pool.size == Vector2.ZERO else pool.merge(Rect2(x, y, 1, 1))
	match what:
		"dojo":
			for x in [4.35, 6.0, 7.65]: _add(put, "shoji", Vector3(x, 0.12, z0 + 0.03))
			_add(put, "rack", Vector3(1.75, 0, 2.05), 0.25)
			_add(put, "drum", Vector3(10.15, 0, 2.15), -0.35)
			for p in [Vector3(1.40, 0, 1.75), Vector3(10.6, 0, 1.75), Vector3(1.32, 0, 12.4), Vector3(10.68, 0, 12.4)]: _add(put, "andon", p)
			_add(put, "dummy", Vector3(1.42, 0, 5.9), 0.5, 0.92)
			_add(put, "dummy", Vector3(10.58, 0, 8.9), -0.5, 0.92)
			_add(put, "cushion", Vector3(5.5, 0.01, 2.65))
		"onsen":
			for i in 10: _add(put, "screen", Vector3(1.40 + i * 1.022, 0, z0 + 0.14), 0.0, 1.02)
			_add(put, "bush1", Vector3(1.45, 0, 1.45), 0.4, 0.85)
			_add(put, "bush2", Vector3(10.55, 0, 1.45), 1.4, 0.85)
			_add(put, "toro", Vector3(1.42, 0, 2.05), 0.0, 0.62)
			_add(put, "toro", Vector3(10.58, 0, 2.05), 0.0, 0.62)
			for p in [Vector3(1.30, 0, 5.45), Vector3(10.7, 0, 5.45)]: _add(put, "andon", p)
			_add(put, "bucket", Vector3(9.55, 0, 5.22), 0.4, 0.9)
			_add(put, "bucket", Vector3(9.95, 0, 5.32), 1.4, 0.8)
			_add(put, "stool", Vector3(1.40, 0, 6.6), 0.3)
			_add(put, "stool", Vector3(10.55, 0, 7.2), -0.4)
		"shop":
			_add(put, "shoji", Vector3(5.0, 0.12, z0 + 0.03))
			_add(put, "ware1", Vector3(1.6, 0.775, 3.52))
			_add(put, "ware2", Vector3(4.3, 0.775, 3.46))
			_add(put, "daruma", Vector3(3.62, 0.775, 3.50), 0.15, 0.8)
			_add(put, "andon", Vector3(5.35, 0, 1.72))
			_add(put, "barrel", Vector3(1.40, 0, 6.62), 0.0, 0.8)
			_add(put, "bonsai", Vector3(8.62, 0, 6.72), 0.3, 0.9)
			_add(put, "daruma", Vector3(7.55, 1.52, 5.5), -0.1, 0.8)
		"home":
			_add(put, "shoji", Vector3(4.0, 0.12, z0 + 0.03))
			_add(put, "futon", Vector3(1.55, 0.01, 2.75), 0.0, 0.86)
			_add(put, "table", Vector3(5.75, 0.01, 2.95), 0.0, 0.95)
			_add(put, "cushion", Vector3(5.05, 0.01, 3.05), 0.0, 0.9)
			_add(put, "andon", Vector3(6.68, 0, 1.72))
			_add(put, "bonsai", Vector3(1.38, 0, 4.42), 0.2, 0.9)
	for n in put: batch(holder, n, put[n])
	if pool.size != Vector2.ZERO:
		var b2 := Vector4(pool.position.x + 0.1, pool.position.y + 0.1, pool.end.x - 0.1, pool.end.y - 0.1)
		_slab(pool.grow(0.35), 0.10, _room_mat(5, b2))
		for i in 4: steam.append(Vector3(pool.position.x + (i + 0.5) * pool.size.x / 4.0, 0.2, pool.get_center().y))


func _add(put: Dictionary, n: String, at: Vector3, yaw := 0.0, sc := 1.0) -> void:
	if not put.has(n): put[n] = []
	put[n].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), at))


func prop_box(at: Vector3, size: Vector3, c: Color) -> void:
	var n := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	n.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	n.material_override = m
	n.position = at
	holder.add_child(n)


# The person's own look: the same job can be done by different faces.
const LOOKS := {"tsurugi_master": "m_earth", "hotaru_master": "m_fire", "kawase_master": "m_water", "fuuga_master": "m_wind", "tenku_master": "m_sky", "t3_ryo": "monk", "t5_sen": "monk", "t4_sailor": "sailor", "t5_hiker": "hiker", "t2_old": "granny"}
const GIRLS := ["tsurugi_s1", "hotaru_s1", "kawase_s1", "fuuga_s1", "tenku_s1", "t6_yuki"]

static func look_of(id: String, sprite: String) -> String:
	if LOOKS.has(id): return LOOKS[id]
	if id.ends_with("_granny"): return "granny"
	if id.ends_with("_bather"): return "bather"
	if sprite == "student" and id in GIRLS: return "student_g"
	return sprite


# ------------------------------------------------------------------ every frame
# The rules tick 60 times a second and the screen may not: glide from the last tick to this one.
func _spot(o: Dictionary) -> Vector3:
	var p: Vector2 = game.at_px(o)
	var was: Vector2 = o.get("was", p)
	if was.distance_to(p) < 6.0: p = was.lerp(p, Engine.get_physics_interpolation_fraction())
	return Vector3(p.x / 16.0, 0, p.y / 16.0)


# Coming back from a fight: hand the light back to this place.
func relight() -> void:
	mood = ""
	if lmap: Look.ground_map(lmap, lrect, smap)


func set_mood() -> void:
	var m: String = "night" if game.night else ("room" if game.world.indoor else MOOD.get(game.world.area, "day"))
	if m != mood:
		mood = m
		Look.mood(m)


func update_view(dt: float) -> void:
	if game == null or game.world.is_empty(): return
	if not is_same(built_for, game.world): build()
	set_mood()
	var p: Dictionary = game.player
	var at := _spot(p)
	var jump := me.position.distance_to(at) > 1.5
	me.position = at
	me.face(p.facing)
	if p.look != Vector2.ZERO and p.look_for == p.facing: me.want_yaw = atan2(p.look.x, p.look.y)
	me.turn = 22.0
	if jump or snap_cam: me.snap()
	var worn: String = game.blades.worn()
	if worn != wears:
		wears = worn
		me.wield(game.blades.parts(worn) if worn != "" else [], true)
	_masked(at, dt)
	me.animate(dt)
	_follow(at, dt, jump or snap_cam)
	bubble.visible = false
	for n in game.world.npcs:
		if not people.has(n.id): continue
		var a: Actor = people[n.id]
		a.visible = not n.hidden
		if n.hidden: continue
		a.position = _spot(n)
		if n.get("asleep", false):
			if n.get("stir", false) and a.act == "faint": a.play("cheer")
			elif not n.get("stir", false): a.act = "faint"
			if n.get("stir", false): a.want_yaw = atan2(at.x - a.position.x, at.z - a.position.z)
		if n.facing in ["up", "down", "left", "right"]: a.face(n.facing)
		if snap_cam: a.snap()
		if absf(at.x - a.position.x) + absf(at.z - a.position.z) < 16.0: a.animate(dt)
		if n.bubble:
			bubble.visible = true
			bubble.position = a.position + Vector3(0, a.tall + 0.42 + 0.05 * sin(game.frame * 0.12), 0)
	for key in things:
		var now := tile(key.x, key.y)
		for t in things[key]:
			things[key][t].visible = t == now
	_effects(at, dt)
	_camera(at, dt)
	_mirror(dt)
	Look.g("feet", Vector4(at.x, 0, at.z, 1))


# What your mask does to you and to the land: swimming, gliding, moonlit trails.
func _masked(at: Vector3, dt: float) -> void:
	var M = game.masks
	var m: String = M.worn()
	if m != worn_mask:
		worn_mask = m
		me.put_mask(m)
	me.air = M.sail()
	var under := tile(floori(at.x), floori(at.z))
	var wet := m == "kappa" and under in ["water", "deepwater"]
	sink = lerpf(sink, 1.0 if wet else 0.0, 1.0 - exp(-dt * 9.0))
	me.wet = sink
	me.lift = -0.40 * sink + M.height()
	var pw := 0.0
	if pal:
		var pt := tile(floori(pal.position.x), floori(pal.position.z))
		pw = 1.0 if pt in ["water", "deepwater"] else 0.0
		pal_sink = lerpf(pal_sink, pw, 1.0 - exp(-dt * 9.0))
		var fl: float = pal.info.get("float", 0.0)
		pal.wet = pal_sink
		pal.lift = lerpf(pal.lift, (-pal.tall * 0.30 * pal_sink if fl <= 0.0 else 0.0) + M.height() * 1.15, 1.0 - exp(-dt * 10.0))
	if ground_mat:
		ground_mat.set_shader_parameter("rip_a", Vector4(at.x, at.z, sink, 0.30))
		var pl: bool = pal != null and pal.info.get("float", 0.0) <= 0.0
		ground_mat.set_shader_parameter("rip_b", Vector4(pal.position.x, pal.position.z, pal_sink, 0.26) if pl else Vector4.ZERO)
		ground_mat.set_shader_parameter("seen", M.seen)
	var s: float = move_toward(M.seen, 1.0 if m == "rabbit" else 0.0, dt * 1.6)
	M.seen = s
	for c in veils:
		var n: Node3D = veils[c]
		var k := clampf(s * 1.7 - 0.10 * (hash2(c.x, c.y) % 7), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		n.visible = k < 0.99
		n.scale = Vector3(1.0 - 0.35 * k, 1.0 - 0.95 * k, 1.0 - 0.35 * k)
		n.position.y = -0.12 * k
		var far := Vector2(c.x + 0.5 - at.x, c.y + 0.5 - at.z).length()
		if far < 9.0 and randf() < dt * lerpf(0.22, 1.5, s):
			fx.add({"p": Vector3(c.x + randf(), lerpf(0.7, 0.08, s), c.y + randf()), "v": Vector3(0, 0.45, 0), "life": 1.6, "s": 0.15 + 0.05 * s, "c": Color(0.74, 0.86, 1.0), "k": Fx.GLOW, "a": 0.9, "sway": 0.3})
	if sink > 0.5 and me.moving > 0.3 and randf() < dt * 14.0:
		fx.add({"p": at + Vector3(randf_range(-0.3, 0.3), 0.06, randf_range(-0.25, 0.25)), "v": Vector3(randf_range(-0.5, 0.5), 1.3, randf_range(-0.3, 0.3)), "g": 4.0, "life": 0.45, "s": 0.10, "c": Color(0.92, 1.0, 1.0), "k": Fx.GLOW, "a": 0.7})


# Lights, steam, sparkles and petals in the air around you.
func _effects(at: Vector3, dt: float) -> void:
	air -= dt
	var g = game.glow
	if g != null:
		var c := Vector3(g.cx + 0.5, 0, g.cy + 0.5)
		if not is_same(g, seen_glow):
			fx.add({"p": c + Vector3(0, 0.5, 0), "life": 0.7, "s": 0.6, "s1": 3.2, "c": g.col, "k": Fx.HALO, "a": 0.7})
			fx.burst(c + Vector3(0, 0.6, 0), g.col, 14, 2.2)
		if randf() < 0.7: fx.sparkle(c, g.col, 1, 0.5)
	seen_glow = g
	if pal and game.pal_happy != seen_happy:
		seen_happy = game.pal_happy
		if game.frame - game.pal_happy < 20:
			pal.play("cheer")
			pal.want_yaw = atan2(at.x - pal.position.x, at.z - pal.position.z)
			for i in 3: fx.add({"p": pal.position + Vector3((i - 1) * 0.22, pal.tall, 0.1), "v": Vector3((i - 1) * 0.2, 0.9, 0), "wait": i * 0.12, "life": 0.9, "s": 0.26, "c": Color(1.0, 0.45, 0.42), "k": Fx.HEART, "out": 0.5})
	if air <= 0.0:
		air = 0.16
		var town: String = game.world.area.split("_")[0]
		if game.night:
			var s := Vector3(11.5, 0.2, 53.5)
			for i in 3: fx.add({"p": s + Vector3(randf_range(-1.6, 1.6), randf_range(0, 1.6), randf_range(-0.8, 0.8)), "v": Vector3(0, 1.1, 0), "life": 1.1, "s": randf_range(0.5, 1.0), "s1": 0.2, "c": Color(0.72, 0.32, 1.0), "k": Fx.FLAME, "a": 0.35})
			fx.add({"p": s + Vector3(randf_range(-1.2, 1.2), 1.8, 0), "v": Vector3(0.2, 1.0, 0), "life": 2.2, "s": 0.6, "s1": 1.8, "c": Color(0.30, 0.24, 0.44, 0.5), "k": Fx.PUFF})
		elif not game.world.indoor and randf() < 0.55:
			var c: Color = {"tsurugi": Color(0.95, 0.45, 0.22), "fuuga": Color(0.70, 0.86, 0.42), "tenku": Color(0.88, 0.74, 1.0), "hotaru": Color(1.0, 0.92, 0.5)}.get(town, Color(1.0, 0.80, 0.86))
			if town == "hotaru": fx.add({"p": at + Vector3(randf_range(-5, 5), randf_range(0.3, 1.6), randf_range(-6, 4)), "v": Vector3(0.1, 0.1, 0), "life": 3.0, "s": 0.16, "c": c, "k": Fx.GLOW, "a": 0.8, "sway": 0.5})
			else: fx.petals(at + Vector3(0, 2.0, -1), Vector3(5, 1.5, 5), c)
		for s in steam:
			if absf(s.z - at.z) < 9.0: fx.add({"p": s + Vector3(randf_range(-0.9, 0.9), 0.2, randf_range(-0.6, 0.6)), "v": Vector3(0.05, 0.45, 0), "life": 2.0, "s": 0.5, "s1": 1.3, "c": Color(1, 1, 1, 0.28), "k": Fx.PUFF, "rot": randf() * TAU, "out": 0.7})
	fx.animate(dt)


func _follow(at: Vector3, dt: float, jump: bool) -> void:
	var party: Array = game.G.get("party", [])
	var id: String = party[0].id if party.size() > 0 and not game.world.get("no_pal", false) else ""
	var form: String = game.tales.form(party[0]) if id != "" else ""
	if id + form != pal_id:
		if pal: pal.queue_free()
		pal = null
		pal_id = id + form
		if id != "":
			pal = Actor.new().setup(id, 0.80, [6, 9, 12][quality]).dress(form)
			pal.gaze = GAZE
			holder.add_child(pal)
			jump = true
	if pal == null: return
	if jump:
		var back: Vector3 = {"up": Vector3(0.35, 0, 0.8), "down": Vector3(-0.55, 0, -0.55), "left": Vector3(0.85, 0, 0.1), "right": Vector3(-0.85, 0, 0.1)}[game.player.facing]
		if game.world.indoor: back = Vector3(0, 0, 0)
		trail = [at + back, at]
		pal.position = at + back
		pal.want_yaw = me.want_yaw
		pal.snap()
	if trail.is_empty() or trail[-1].distance_to(at) > 0.06: trail.append(at)
	# walk along the player's own footprints, a little less than a step behind
	var left := 0.98
	var goal: Vector3 = trail[0]
	for i in range(trail.size() - 1, 0, -1):
		var d: float = trail[i].distance_to(trail[i - 1])
		if d >= left:
			goal = trail[i].lerp(trail[i - 1], left / maxf(d, 0.001))
			while i > 1:
				trail.pop_front()
				i -= 1
			break
		left -= d
	var off := goal - at
	if off.length() < 0.62:   # never stand inside the player
		var side := Vector3(-off.z, 0, off.x) if off.length() > 0.05 else Vector3(0.7, 0, 0.1)
		goal = at + (off + side.normalized() * 0.5).normalized() * 0.70
	if tile(floori(goal.x), floori(goal.z)) == "gap" and game.masks.fly == null:   # nobody waits over thin air
		for o in [Vector3(0.7, 0, 0.1), Vector3(-0.7, 0, 0.1), Vector3(0, 0, -0.7), Vector3(0, 0, 0.7)]:
			var c := at + o as Vector3
			if game.walkable(floori(c.x), floori(c.z)): goal = c
	var was := pal.position
	pal.position = pal.position.lerp(goal, 1.0 - exp(-dt * 13.0))
	var mv := pal.position - was
	if mv.length() > dt * 0.55: pal.want_yaw = atan2(mv.x, mv.z)
	elif me.moving < 0.05: pal.want_yaw = lerp_angle(pal.want_yaw, me.want_yaw, 1.0 - exp(-dt * 2.0))
	pal.animate(dt)
	fx.tale(pal)


func _camera(at: Vector3, dt: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var asp := vp.x / maxf(vp.y, 1.0)
	wide = clampf(lerpf(4.5, 13.2, inverse_lerp(0.46, 1.78, asp)), 4.4, 17.0)
	var half := tan(deg_to_rad(FOV) / 2.0)
	var dist := wide / 2.0 / (half * asp)
	var w: float = game.world.w
	var hw := minf(wide / 2.0 - 1.0, w / 2.0)
	var t := Vector3(clampf(at.x, hw, w - hw), 0.5, at.z + (0.0 if asp > 1.0 else 0.35))
	if game.world.indoor:
		wide = clampf(wide, 6.0, maxf(w + 1.0, (game.world.h + 1.2) * sin(deg_to_rad(PITCH)) * asp))
		dist = wide / 2.0 / (half * asp)
		hw = minf(wide / 2.0 - 0.6, w / 2.0)
		var hz := minf(wide / asp / 2.0 / sin(deg_to_rad(PITCH)) - 1.0, game.world.h / 2.0)
		t = Vector3(clampf(at.x, hw, w - hw), 0.5, clampf(at.z, hz, game.world.h - hz) - 0.1)
		if asp < 1.0: t.z = maxf(t.z, at.z - 0.24 * wide / asp / 2.0 / sin(deg_to_rad(PITCH)))   # keep you clear of the buttons
	look_at = t if snap_cam else look_at.lerp(t, 1.0 - exp(-dt * 15.0))
	snap_cam = false
	var a := deg_to_rad(PITCH)
	var dir := Vector3(0, sin(a), cos(a))
	dist *= zoom
	cam.position = look_at + dir * dist
	cam.near = maxf(dist - 14.0, 0.5)
	cam.far = dist + 40.0
	Look.g("to_cam", dir)
	Look.g("see", Vector4(at.x, 0.6, at.z, 0.0 if game.world.indoor else 1.35))


# Which cell a point of the picture is over.
func screen_cell(p: Vector2) -> Vector2i:
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	if d.y > -0.01: return Vector2i(-9, -9)
	var h := o + d * (-(o.y - 0.0) / d.y)
	# a tap on someone's body means them, not the ground behind them
	for id in people:
		var a: Actor = people[id]
		if not a.visible or a.position.z - look_at.z > (cam.position.z - look_at.z) * 0.72: continue
		var s := cam.unproject_position(a.position + Vector3(0, a.tall * 0.5, 0))
		var r := cam.unproject_position(a.position).distance_to(cam.unproject_position(a.position + Vector3(0, a.tall, 0))) * 0.55
		if s.distance_to(p) < r: return Vector2i(floori(a.position.x), floori(a.position.z))
	return Vector2i(floori(h.x), floori(h.z))


func ground_screen(c: Vector2i) -> Vector2:
	return cam.unproject_position(Vector3(c.x + 0.5, 0.0, c.y + 0.5))


func cell_screen(x: int, y: int) -> Vector2:
	return cam.unproject_position(Vector3(x + 0.5, 0.4, y + 0.6))


func actor_screen(id: String) -> Vector2:
	var a: Actor = me if id == "player" else people.get(id)
	return cam.unproject_position(a.position + Vector3(0, a.tall + 0.25, 0)) if a else Vector2.ZERO
