# Kizuna - Spirit Samurai. (c) 2026 Prisinisim. All rights reserved.
# The 3D view of the overworld: a tilted camera over a 3D village, with the
# pixel-art people walking through it. The game logic stays on the grid in
# game.gd; this node only shows it.
extends Node3D

const TEX_TILES = preload("res://assets/tiles.png")
const TEX_SPRITES = preload("res://assets/sprites.png")
const TEX_PROPS = preload("res://assets/props.png")
const TEX_SPIRITS = preload("res://assets/spirits.png")
const TEX_SIDE = preload("res://assets/house_side.png")
const TEX_GABLE = preload("res://assets/house_gable.png")
const TEX_ROOF = preload("res://assets/house_roof.png")

const PAD := 10          # forest cells drawn around the map
const K := 1.3           # stretch for upright things, so they read well from above
const PITCH := 54.0      # camera angle down from level, degrees
const DIST := 15.0
const FOV := 30.0
const WALL_H := 1.5 * K
const ROOF_H := 1.15

var game = null
var built_for = null
var cam: Camera3D
var ground: MeshInstance3D
var ground_tex := []
var ground_mat: StandardMaterial3D
var props_mat: StandardMaterial3D
var props_fade: StandardMaterial3D
var chunks := {}          # Vector3i(row, column / 4, is tree) -> MeshInstance3D
var faded := []
var player_spr: Card
var npc_spr := {}
var chest_spr := {}
var obstacles := {}       # Vector2i -> {"node", "tile"}
var bubble: Card
var shadows := {}
var holder: Node3D


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color8(30, 66, 52)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.fog_enabled = true
	env.fog_light_color = Color8(196, 226, 210)
	env.fog_density = 0.012
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.5
	cam.far = 80.0
	cam.rotation_degrees = Vector3(-PITCH, 0, 0)
	add_child(cam)
	cam.current = true


func _process(_delta: float) -> void:
	if game == null or game.world.is_empty() or game.world.indoor:
		return
	if not is_same(built_for, game.world):
		_build()
	_update()


# ------------------------------------------------------------------ building
func _mat(tex: Texture2D, cut := true, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	return m


func _hash(x: int, y: int) -> int:
	return absi((x * 374761393 + y * 668265263) ^ (x * y * 2246822519)) % 1000


func _tile_type(x: int, y: int) -> String:
	if y < 0 or y >= game.world.h or x < 0 or x >= game.world.w:
		return "tree"
	return game.D.tiles[game.world.map[y][x]]


func _build() -> void:
	built_for = game.world
	if holder:
		holder.queue_free()
	holder = Node3D.new()
	add_child(holder)
	npc_spr = {}
	chest_spr = {}
	obstacles = {}
	shadows = {}
	_build_ground()
	_build_props()
	_build_houses()
	player_spr = _person_sprite()
	shadows["player"] = _shadow()
	for n in game.world.npcs:
		if n.has("spirit"):
			npc_spr[n.id] = _spirit_card(n.spirit, n.get("blighted", false))
		else:
			npc_spr[n.id] = _person_sprite()
		shadows[n.id] = _shadow()
	bubble = _prop_sprite("bubble")
	bubble.visible = false


func _build_ground() -> void:
	var w: int = game.world.w
	var h: int = game.world.h
	var tiles_img: Image = TEX_TILES.get_image()
	tiles_img.convert(Image.FORMAT_RGBA8)
	var GFX: Dictionary = game.GFX
	var pw := (w + PAD * 2) * 16
	var ph := (h + PAD * 2) * 16
	ground_tex = []
	for phase in 2:
		var img := Image.create(pw, ph, false, Image.FORMAT_RGBA8)
		for cy in range(-PAD, h + PAD):
			for cx in range(-PAD, w + PAD):
				var t := _tile_type(cx, cy)
				var g: int = GFX.grass
				var dark := false
				match t:
					"path":
						g = game.cell_gfx[cy][cx]
					"tallgrass":
						g = GFX.tallgrass
					"flowers":
						g = GFX.flowers
					"water", "deepwater", "stones":
						g = GFX["water%d_%d" % [phase, _water_mask(cx, cy)]]
					"grass":
						g = game.cell_gfx[cy][cx]
					"tree":
						dark = true
						g = [GFX.grass, GFX.grass2, GFX.grass3][_hash(cx, cy) % 3]
				img.blit_rect(tiles_img, Rect2i(g * 16, 0, 16, 16), Vector2i((cx + PAD) * 16, (cy + PAD) * 16))
				if dark:
					for yy in 16:
						for xx in 16:
							var p := Vector2i((cx + PAD) * 16 + xx, (cy + PAD) * 16 + yy)
							img.set_pixelv(p, img.get_pixelv(p) * Color(0.62, 0.72, 0.66))
		ground_tex.append(ImageTexture.create_from_image(img))
	ground_mat = _mat(ground_tex[0], false)
	var q := PlaneMesh.new()
	q.size = Vector2(w + PAD * 2, h + PAD * 2)
	ground = MeshInstance3D.new()
	ground.mesh = q
	ground.material_override = ground_mat
	ground.position = Vector3(w / 2.0, 0, h / 2.0)
	holder.add_child(ground)


func _water_mask(x: int, y: int) -> int:
	# matches game.gd: bit set where the neighbour is NOT water (shore)
	var g: int = game._water_gfx(x, y)
	var name: String = game.D.tile_gfx[g]
	return int(name.split("_")[1])


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Rect2, tex_size: Vector2) -> void:
	# a = top left, b = top right, c = bottom right, d = bottom left
	var u0 := uv.position / tex_size
	var u1 := (uv.position + uv.size) / tex_size
	var verts := [a, b, c, a, c, d]
	var uvs := [Vector2(u0.x, u0.y), Vector2(u1.x, u0.y), Vector2(u1.x, u1.y),
		Vector2(u0.x, u0.y), Vector2(u1.x, u1.y), Vector2(u0.x, u1.y)]
	for i in 6:
		st.set_uv(uvs[i])
		st.add_vertex(verts[i])


func _upright(st: SurfaceTool, name: String, cx: float, cz: float, scale := 1.0, hscale := 1.0, lift := 0.0) -> void:
	var r: Array = game.D.props[name]
	var w: float = r[2] / 16.0 * scale
	var hh: float = r[3] / 16.0 * scale * K * hscale
	var size := Vector2(TEX_PROPS.get_width(), TEX_PROPS.get_height())
	var uv := Rect2(r[0], r[1], r[2], r[3])
	_quad(st, Vector3(cx - w / 2, lift + hh, cz), Vector3(cx + w / 2, lift + hh, cz),
		Vector3(cx + w / 2, lift, cz), Vector3(cx - w / 2, lift, cz), uv, size)


func _build_props() -> void:
	var w: int = game.world.w
	var h: int = game.world.h
	var tools := {}
	for cy in range(-PAD, h + PAD):
		for cx in range(-PAD, w + PAD):
			var t := _tile_type(cx, cy)
			if not t in ["tree", "tallgrass", "lantern", "sign", "shrine", "fence"]:
				continue
			var key := Vector3i(cy, int(floor(cx / 4.0)), 1 if t == "tree" else 0)
			if not tools.has(key):
				var nst := SurfaceTool.new()
				nst.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[key] = nst
			var st: SurfaceTool = tools[key]
			var hs := _hash(cx, cy)
			var x := cx + 0.5
			var z := cy + 0.5
			match t:
				"tree":
					var kind := "tree_round" if (hs % 5 < 3 and cy >= 0 and cy < h) else "tree_pine"
					var jx := (hs % 7 - 3) * 0.05
					var sc := 0.9 + (hs % 3) * 0.07
					_upright(st, "%s%d" % [kind, hs % 2], x + jx, z + 0.2, sc)
				"tallgrass":
					_upright(st, "tuft%d" % (hs % 2), x, cy + 0.3, 1.0, 1.0)
					_upright(st, "tuft%d" % ((hs + 1) % 2), x, cy + 0.85, 1.0, 0.6)
				"lantern":
					_upright(st, "lantern", x, z + 0.1)
				"sign":
					_upright(st, "sign", x, z + 0.1)
				"shrine":
					_upright(st, "shrine", x, z + 0.1, 1.0)
				"fence":
					_upright(st, "fence", x, z)
	props_mat = _mat(TEX_PROPS)
	props_fade = _mat(TEX_PROPS, false, Color(1, 1, 1, 0.38))
	props_fade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chunks = {}
	faded = []
	for key in tools:
		var mi := MeshInstance3D.new()
		mi.mesh = tools[key].commit()
		mi.material_override = props_mat
		holder.add_child(mi)
		chunks[key] = mi
	# chests change when opened, so they are their own sprites
	for cy in h:
		for cx in w:
			var t := _tile_type(cx, cy)
			if t == "chest" or t == "chest_open":
				var s := _prop_sprite("chest")
				s.position = Vector3(cx + 0.5, 0, cy + 0.6)
				chest_spr[Vector2i(cx, cy)] = s
	# things your spirits can clear, and the stepping stones a water spirit raises
	for cy in h:
		for cx in w:
			var t := _tile_type(cx, cy)
			if t == "bramble" or t == "boulder" or t == "mist":
				var c := _prop_sprite(t)
				var hs := _hash(cx, cy)
				c.position = Vector3(cx + 0.5 + (hs % 5 - 2) * 0.03, 0, cy + 0.55)
				obstacles[Vector2i(cx, cy)] = {"node": c, "tile": t}
			elif t == "deepwater" or t == "stones":
				var sp := _sprite_base()
				sp.texture = TEX_PROPS
				var r: Array = game.D.props["stones"]
				sp.region_rect = Rect2(r[0], r[1], r[2], r[3])
				sp.rotation_degrees = Vector3(-90, 0, 0)
				sp.position = Vector3(cx + 0.5, 0.02, cy + 0.5)
				obstacles[Vector2i(cx, cy)] = {"node": sp, "tile": "stones"}


func _build_houses() -> void:
	var i := 0
	for hz in game.world.houses:
		var x0: float = hz.x0
		var x1: float = hz.x1 + 1
		var z0: float = hz.y0
		var z1: float = hz.y1 + 1
		var zm := (z0 + z1) / 2.0
		var front_tex: Texture2D = load("res://assets/house_front_%s_%d.png" % [game.world.area, i])
		i += 1
		# front wall
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var fs := Vector2(front_tex.get_width(), front_tex.get_height())
		_quad(st, Vector3(x0, WALL_H, z1), Vector3(x1, WALL_H, z1), Vector3(x1, 0, z1), Vector3(x0, 0, z1), Rect2(Vector2.ZERO, fs), fs)
		_add_mesh(st, _mat(front_tex, false))
		# side walls, a little darker
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ss := Vector2(TEX_SIDE.get_width(), TEX_SIDE.get_height())
		_quad(st, Vector3(x0, WALL_H, z0), Vector3(x0, WALL_H, z1), Vector3(x0, 0, z1), Vector3(x0, 0, z0), Rect2(Vector2.ZERO, ss), ss)
		_quad(st, Vector3(x1, WALL_H, z1), Vector3(x1, WALL_H, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Rect2(Vector2.ZERO, ss), ss)
		_add_mesh(st, _mat(TEX_SIDE, false, Color(0.78, 0.74, 0.8)))
		# gable triangles
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for gx in [x0, x1]:
			st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(gx, WALL_H, z0))
			st.set_uv(Vector2(0.5, 0)); st.add_vertex(Vector3(gx, WALL_H + ROOF_H, zm))
			st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(gx, WALL_H, z1))
		_add_mesh(st, _mat(TEX_GABLE, false, Color(0.8, 0.76, 0.82)))
		# roof slopes, hanging over the walls
		var ox := 0.3
		var oz := 0.4
		var top := WALL_H + ROOF_H
		var eave := WALL_H - oz * ROOF_H / (zm - z0)
		var rs := Vector2(TEX_ROOF.get_width(), TEX_ROOF.get_height())
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_quad(st, Vector3(x0 - ox, top, zm), Vector3(x1 + ox, top, zm), Vector3(x1 + ox, eave, z1 + oz), Vector3(x0 - ox, eave, z1 + oz), Rect2(Vector2.ZERO, rs), rs)
		_add_mesh(st, _mat(TEX_ROOF, false))
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_quad(st, Vector3(x0 - ox, top, zm), Vector3(x1 + ox, top, zm), Vector3(x1 + ox, eave, z0 - oz), Vector3(x0 - ox, eave, z0 - oz), Rect2(Vector2.ZERO, rs), rs)
		_add_mesh(st, _mat(TEX_ROOF, false, Color(0.7, 0.7, 0.8)))
		# a soft shadow on the ground in front of the house
		var sh := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(x1 - x0 + 0.6, 0.35)
		sh.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.albedo_color = Color(0.05, 0.12, 0.08, 0.28)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sh.material_override = smat
		sh.position = Vector3((x0 + x1) / 2.0, 0.01, z1 + 0.17)
		holder.add_child(sh)


func _add_mesh(st: SurfaceTool, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	holder.add_child(mi)


func _sprite_base() -> Sprite3D:
	var s := Sprite3D.new()
	s.pixel_size = 1.0 / 16.0
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.region_enabled = true
	holder.add_child(s)
	return s


# An upright card: a quad that draws one frame of a sheet, cut out by alpha,
# so it sorts with everything else through the depth buffer.
class Card:
	extends MeshInstance3D
	var tex: Texture2D
	var mat: StandardMaterial3D
	var frame_rect := Rect2()
	var flipped := false

	func setup(t: Texture2D, w_px: float, h_px: float, k: float) -> void:
		tex = t
		var q := QuadMesh.new()
		q.size = Vector2(w_px / 16.0, h_px / 16.0 * k)
		q.center_offset = Vector3(0, h_px / 32.0 * k, 0)
		mesh = q
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = t
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = mat

	func show_frame(r: Rect2, flip: bool) -> void:
		if r == frame_rect and flip == flipped:
			return
		frame_rect = r
		flipped = flip
		var ts := Vector2(tex.get_width(), tex.get_height())
		var sc := r.size / ts
		var off := r.position / ts
		if flip:
			mat.uv1_scale = Vector3(-sc.x, sc.y, 1)
			mat.uv1_offset = Vector3(off.x + sc.x, off.y, 0)
		else:
			mat.uv1_scale = Vector3(sc.x, sc.y, 1)
			mat.uv1_offset = Vector3(off.x, off.y, 0)


func _person_sprite() -> Card:
	var c := Card.new()
	c.setup(TEX_SPRITES, 16, 16, K)
	holder.add_child(c)
	return c


func _prop_sprite(name: String) -> Card:
	var r: Array = game.D.props[name]
	var c := Card.new()
	c.setup(TEX_PROPS, r[2], r[3], K)
	c.show_frame(Rect2(r[0], r[1], r[2], r[3]), false)
	holder.add_child(c)
	return c


func _spirit_card(id: String, blighted: bool) -> Card:
	var c := Card.new()
	c.setup(TEX_SPIRITS, 40, 40, K)
	var i: int = game.D.spirit_order.find(id)
	c.show_frame(Rect2(i * 40, 0, 40, 40), false)
	c.scale = Vector3(0.6, 0.6, 0.6)
	if blighted:
		c.mat.albedo_color = Color(0.86, 0.66, 1.0)
	holder.add_child(c)
	return c


func _shadow() -> Sprite3D:
	var s := _sprite_base()
	s.texture = TEX_PROPS
	var r: Array = game.D.props["shadow"]
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.rotation_degrees = Vector3(-90, 0, 0)
	s.modulate = Color(1, 1, 1, 0.9)
	return s


# ------------------------------------------------------------------ every frame
func _place_person(spr: Card, sh: Sprite3D, who: String, fr: Dictionary, x: float, z: float) -> void:
	var idx: int = game.sprite_index(who, fr.f)
	spr.show_frame(Rect2(idx * 16, 0, 16, 16), fr.flip)
	spr.position = Vector3(x, 0, z)
	sh.position = Vector3(x, 0.015, z - 0.02)


func _update() -> void:
	var f: int = game.frame
	ground_mat.albedo_texture = ground_tex[(f / 32) % 2]
	var p: Dictionary = game.player
	var px: float = p.x + 0.5 + p.ox / 16.0
	var pz: float = p.y + 0.5 + p.oy / 16.0
	_place_person(player_spr, shadows["player"], "player", game.player_frame(), px, pz + 0.05)
	bubble.visible = false
	for n in game.world.npcs:
		var s: Card = npc_spr[n.id]
		s.visible = not n.hidden
		shadows[n.id].visible = not n.hidden
		if n.hidden:
			continue
		var nx: float = n.x + 0.5 + n.ox / 16.0
		var nz: float = n.y + 0.5 + n.oy / 16.0
		if n.has("spirit"):
			var bob := sin(f * 0.08 + n.x) * 0.06
			s.position = Vector3(nx, 0.05 + bob, nz + 0.05)
			shadows[n.id].position = Vector3(nx, 0.015, nz + 0.03)
		else:
			_place_person(s, shadows[n.id], n.sprite, game.npc_frame(n), nx, nz + 0.05)
		if n.bubble:
			bubble.visible = true
			bubble.position = Vector3(nx, 1.25 * K + 0.1, nz + 0.05)
	for key in chest_spr:
		var opened: bool = game.world.map[key.y][key.x] == game.TID.chest_open
		var r: Array = game.D.props["chest_open" if opened else "chest"]
		chest_spr[key].show_frame(Rect2(r[0], r[1], r[2], r[3]), false)
	for key in obstacles:
		var o: Dictionary = obstacles[key]
		var now: String = game.D.tiles[game.world.map[key.y][key.x]]
		o.node.visible = now == o.tile
	# things standing between the camera and the player turn see-through
	for mi in faded:
		mi.material_override = props_mat
	faded = []
	var pcy := int(floor(pz))
	for row in range(pcy + 1, pcy + 3):
		for ck in range(int(floor((px - 2.5) / 4.0)), int(floor((px + 2.5) / 4.0)) + 1):
			for kind in ([0, 1] if row == pcy + 1 else [1]):
				var key := Vector3i(row, ck, kind)
				if chunks.has(key):
					chunks[key].material_override = props_fade
					faded.append(chunks[key])
	# camera follows the player, kept back from the side edges
	var w: float = game.world.w
	var tx := clampf(px, 6.0, w - 6.0)
	var target := Vector3(tx, 0.55, pz)
	var a := deg_to_rad(PITCH)
	cam.position = target + Vector3(0, sin(a) * DIST, cos(a) * DIST)


func cell_screen(x: int, y: int, vp_scale: float) -> Vector2:
	"""Where the middle of a map cell shows on the 160x144 game screen."""
	var p := cam.unproject_position(Vector3(x + 0.5, 0.4, y + 0.6))
	return p / vp_scale
