class_name Look
# light and materials shared by every scene
static var keep := []
static func g(n, v): RenderingServer.global_shader_parameter_set(n, v)
static func preset(n: String):
	g("sun_dir", Vector3(-0.50, 0.70, 0.52).normalized())
	g("sun_col", Vector3(1.20, 1.05, 0.86))
	g("sky_col", Vector3(0.56, 0.62, 0.74))
	g("gnd_col", Vector3(0.44, 0.37, 0.28))
	g("fog_col", Vector4(0.66, 0.80, 0.90, 0.0))
	g("key_pos", Vector3(0, 9, 0))
	g("key_col", Vector3.ZERO)
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 1)); im.generate_mipmaps()
	var t := ImageTexture.create_from_image(im)
	keep = [t]
	g("lmap", t.get_rid())
	g("lmap_rect", Vector4(0, 0, 0.01, 0.01))
static func model_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/model.gdshader")
	m.set_shader_parameter("atlas", load("res://art/atlas.png"))
	m.set_shader_parameter("detail", load("res://art/detail.png"))
	return m
static func sword_mat() -> ShaderMaterial:
	var m := model_mat()
	m.set_shader_parameter("atlas", load("res://art/blades.webp"))
	m.set_shader_parameter("lit", 1.0)
	return m
static func fur_mat(shells := 12, length := 0.045, density := 7.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fur.gdshader")
	m.set_shader_parameter("fur", load("res://art/fur.png"))
	m.set_shader_parameter("shells", float(shells))
	m.set_shader_parameter("flen", length)
	m.set_shader_parameter("fden", density)
	return m
static func fur_node(mesh: Mesh, shells := 12, length := 0.045, density := 7.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = shells
	for i in shells: mm.set_instance_transform(i, Transform3D())
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = fur_mat(shells, length, density)
	return n
static func leaf_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/leaf.gdshader")
	m.set_shader_parameter("leaf", load("res://art/leaf.png"))
	return m
static func grass_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grass.gdshader")
	return m
const LEAFY := ["tree", "cherry", "maple", "pine", "bamboo", "bush"]
const GRASSY := ["grass", "tall", "fl_", "petals", "lily", "reed"]
static func mat_for(n: String) -> ShaderMaterial:
	for k in LEAFY: if n.begins_with(k): return leaf_mat()
	for k in GRASSY: if n.begins_with(k): return grass_mat()
	if n.left(3) in ["bl_", "hl_", "lg_"]: return sword_mat()
	return model_mat()

# the light of a place: day, golden evening, dusk, or the night of the attack
const MOODS := {
	"day": {"dir": Vector3(-0.50, 0.70, 0.52), "sun": Vector3(1.40, 1.23, 0.98), "sky": Vector3(0.50, 0.59, 0.76), "gnd": Vector3(0.46, 0.38, 0.27), "fog": Vector4(0.80, 0.88, 0.90, 0.006), "lamp": Vector4(0.10, 0.06, 0.02, 0.90)},
	"golden": {"dir": Vector3(-0.62, 0.62, 0.48), "sun": Vector3(1.28, 0.86, 0.52), "sky": Vector3(0.54, 0.50, 0.62), "gnd": Vector3(0.46, 0.33, 0.25), "fog": Vector4(0.95, 0.70, 0.50, 0.004), "lamp": Vector4(1.15, 0.66, 0.28, 0.82)},
	"dusk": {"dir": Vector3(-0.55, 0.62, 0.55), "sun": Vector3(0.86, 0.68, 0.80), "sky": Vector3(0.46, 0.46, 0.74), "gnd": Vector3(0.34, 0.28, 0.34), "fog": Vector4(0.60, 0.52, 0.78, 0.006), "lamp": Vector4(1.35, 0.82, 0.40, 0.78)},
	"night": {"dir": Vector3(0.45, 0.72, 0.50), "sun": Vector3(0.30, 0.40, 0.66), "sky": Vector3(0.20, 0.25, 0.46), "gnd": Vector3(0.12, 0.12, 0.20), "fog": Vector4(0.10, 0.14, 0.28, 0.012), "lamp": Vector4(1.6, 0.90, 0.40, 0.60)},
	"moon": {"dir": Vector3(0.45, 0.76, 0.46), "sun": Vector3(0.52, 0.66, 1.02), "sky": Vector3(0.36, 0.42, 0.74), "gnd": Vector3(0.20, 0.22, 0.34), "fog": Vector4(0.20, 0.28, 0.52, 0.010), "lamp": Vector4(1.5, 0.95, 0.50, 0.78)},
	"room": {"dir": Vector3(-0.42, 0.78, 0.46), "sun": Vector3(0.84, 0.70, 0.54), "sky": Vector3(0.62, 0.56, 0.52), "gnd": Vector3(0.42, 0.33, 0.25), "fog": Vector4(0.2, 0.15, 0.1, 0.0), "lamp": Vector4(0.9, 0.58, 0.28, 0.45)},
}
static func mood(n: String) -> void:
	now = n
	tones = [n, n, 0.0, "rain", 0.0]
	var m: Dictionary = MOODS[n]
	g("sun_dir", m.dir.normalized()); g("sun_col", m.sun); g("sky_col", m.sky); g("gnd_col", m.gnd); g("fog_col", m.fog); g("lamp_col", m.lamp)
	unlamp()
static func unlamp() -> void:
	g("key_pos", Vector3(0, 9, 0)); g("key_col", Vector3.ZERO); g("key_fall", 0.12)
# the way shade falls on each map is painted in: how far it drifts for every step of height
const BAKED := {"day": Vector3(-0.50, 0.70, 0.52), "golden": Vector3(-0.62, 0.60, 0.48), "dusk": Vector3(-0.55, 0.62, 0.55), "night": Vector3(-0.50, 0.70, 0.52), "moon": Vector3(0.45, 0.76, 0.46)}
const CLOUDS := {"day": 0.20, "golden": 0.24, "dusk": 0.20}
static var now := "day"
static var tones := ["day", "day", 0.0, "rain", 0.0]   # the picture's colours: between this one and that one
static var drift := Vector4()
static func light(m: Dictionary) -> void:   # the living day: see day.gd
	now = "hour"
	tones = m.tones + [m.get("wt", "rain"), m.get("w", 0.0)]
	g("sun_dir", m.dir); g("sun_col", m.sun); g("sky_col", m.sky); g("gnd_col", m.gnd); g("fog_col", m.fog); g("lamp_col", m.lamp)
	if drift.w != m.c: drift.w = m.c; g("slope", drift)
const HOURS := {"m": Vector3(0.58, 0.62, 0.46), "e": Vector3(-0.70, 0.56, 0.44)}
static func ground_map(t: Texture2D, rect: Rect2, s: Texture2D = null, d := Vector3.ZERO) -> void:
	keep = [t, s]
	var cl: float = drift.w if d != Vector3.ZERO else CLOUDS.get(now, 0.0)
	if d == Vector3.ZERO: d = BAKED.get(now, BAKED.day)
	drift = Vector4(-d.x / d.y * 0.8, -d.z / d.y * 0.8, 1.0 if s else 0.0, cl)
	g("slope", drift)
	if s: g("smap", s.get_rid()); g("smap_rect", Vector4(rect.position.x, rect.position.y, 1.0 / rect.size.x, 1.0 / rect.size.y))
	g("lmap", t.get_rid()); g("lmap_rect", Vector4(rect.position.x, rect.position.y, 1.0 / rect.size.x, 1.0 / rect.size.y))
static func no_map() -> void:
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0)); im.generate_mipmaps()
	ground_map(ImageTexture.create_from_image(im), Rect2(0, 0, 100, 100))
