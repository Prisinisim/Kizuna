# draws the loading screen's pictures: -- planet out.png size  |  -- walk name out.png
extends Node
var sv: SubViewport
var cam: Camera3D

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Look.preset("x")
	Look.mood("day")
	Look.g("sun_dir", Vector3(-0.12, 0.30, 0.95).normalized())
	Look.g("lamp_col", Vector4(0, 0, 0, 0))
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 1)); im.generate_mipmaps()
	Look.ground_map(ImageTexture.create_from_image(im), Rect2(0, 0, 0.01, 0.01))
	sv = SubViewport.new()
	sv.msaa_3d = Viewport.MSAA_4X
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	cam = Camera3D.new()
	sv.add_child(cam)
	cam.current = true
	if a[0] == "planet": await planet(a[1], int(a[2]))
	else:
		for n in a[0].split(","): await walker(n, a[1])
	get_tree().quit()

func shot() -> Image:
	for f in 3: await RenderingServer.frame_post_draw
	var im := sv.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im

func planet(out: String, px: int) -> void:
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../planet.json"))
	var R: float = L.R
	sv.size = Vector2i(px, px)
	Look.g("sun_dir", Vector3(0, 0, 1))
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = R; s.height = R * 2.0; s.radial_segments = 256; s.rings = 128
	ball.mesh = s
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial; render_mode unshaded;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; varying vec3 p;
void vertex() { p = normalize(VERTEX); }
void fragment() { float r = length(p.xy); vec3 c = texture(tex, p.xy * vec2(0.5, -0.5) + 0.5).rgb; ALBEDO = c * mix(0.80, 1.04, smoothstep(0.0, 0.75, p.z)); }"""
	m.set_shader_parameter("tex", ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://../planet_ground.png"))))
	ball.material_override = m
	sv.add_child(ball)
	for o in L.objs:   # [mesh, angle from the top, how far round to the front, size, turn]
		var th := deg_to_rad(90.0 - o[1])
		var ph := deg_to_rad(o[2])
		var up := Vector3(cos(th) * sin(ph), sin(th) * sin(ph), cos(ph))
		var side := Vector3(sin(th), -cos(th), 0)
		var b := Basis(side, up, side.cross(up)).rotated(up, deg_to_rad(o[4])).scaled(Vector3.ONE * o[3])
		var n := MultiMeshInstance3D.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.use_custom_data = true
		n.multimesh.use_colors = true
		n.multimesh.mesh = Actor.get_mesh(o[0])
		if n.multimesh.mesh == null: print("print no mesh ", o[0]); continue
		n.multimesh.instance_count = 1
		n.multimesh.set_instance_transform(0, Transform3D(b, up * (R - 0.02)))
		n.multimesh.set_instance_color(0, Color.WHITE)
		var t: Array = o[5] if o.size() > 5 else [1, 1, 1]
		n.multimesh.set_instance_custom_data(0, Color(t[0], t[1], t[2]))
		n.material_override = Look.mat_for(o[0])
		sv.add_child(n)
	cam.fov = 2.0 * rad_to_deg(atan(L.half / 40.0))
	cam.look_at_from_position(Vector3(0, 0, 40), Vector3.ZERO)
	(await shot()).save_png(out)

const N := 12
func walker(n: String, out: String) -> void:
	var w := Actor.new()
	sv.add_child(w)
	w.setup(n, 1.0, 14)
	w.shadow.visible = false
	w.seed_t = 0.0
	w.want_yaw = deg_to_rad(58)
	w.snap()
	sv.size = Vector2i(512, 512)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.9
	cam.look_at_from_position(Vector3(0, 0.95 + 0.7, 8), Vector3(0, 0.95 - 0.02, 0))
	var loose: bool = w.kind == "loose"
	var stride: float = {"human": 1.05, "beast": 1.44}.get(w.kind, 0.9)
	var sheet := Image.create(512 * N, 512, false, Image.FORMAT_RGBA8)
	for i in 40 + N:
		var k := (i - 40) / float(N)
		w.position.x = 0.0
		w.last = Vector3(-stride / N, 0, 0)
		if i == 40: w.gait = 0.0 - stride / N
		w.t = 1.2
		w.animate(stride / N / 1.75)
		w.shadow.visible = false
		var c := k * TAU
		if w.kind == "beast":
			for j in 3: w.rot("tail%d" % (j + 1), -0.26 + 0.05 * sin(c - j * 0.8), 0.24 * sin(c - j * 0.5), 0)
			w.rot("head", 0.05 * sin(c * 2.0), -0.25 + 0.04 * sin(c), 0.03 * sin(c))
		elif w.kind == "human":
			w.rot("head", 0.02 * sin(c * 2.0), -0.22 + 0.03 * sin(c), 0.02 * sin(c))
		else:
			w.body.position.y = w.info.get("float", 0.0) + 0.05 * sin(c)
			for q in w.joints:
				var j: int = w.joints[q]
				if str(q).begins_with("wing"): w.rot(q, 0, 0, (-1.0 if str(q).ends_with("R") else 1.0) * (0.35 + 0.5 * sin(c * 2.0)))
				else: w.rot(q, 0.09 * sin(c + j * 0.7), 0.10 * sin(c + j * 1.2), 0.09 * sin(c - j))
		for m in [w.mat, w.fmat]: if m: m.set_shader_parameter("jq", w.q); m.set_shader_parameter("blink", 0.0)
		if i >= 40: sheet.blit_rect(await shot(), Rect2i(0, 0, 512, 512), Vector2i((i - 40) * 512, 0))
	sheet.save_png(out + "/" + n + ".png")
	w.queue_free()
