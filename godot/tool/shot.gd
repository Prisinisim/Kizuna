extends Node
# preview: -- shot spec.json out.png
func _ready():
	var ar := OS.get_cmdline_user_args()
	var S: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ar[0]))
	Look.preset(S.get("look", "portrait"))
	for k in S.get("globals", {}):
		var g = S.globals[k]
		RenderingServer.global_shader_parameter_set(k, Vector3(g[0], g[1], g[2]) if g.size() == 3 else Vector4(g[0], g[1], g[2], g[3]))
	var W := int(S.w)
	var H := int(S.h)
	var sheet := Image.create(W * S.views.size(), H, false, Image.FORMAT_RGBA8)
	var sv := SubViewport.new()
	sv.size = Vector2i(W, H)
	sv.msaa_3d = Viewport.MSAA_4X
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	sv.transparent_bg = S.get("alpha", false)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	var bg = S.get("bg", [0.62, 0.78, 0.90])
	env.environment.background_color = Color(bg[0], bg[1], bg[2])
	if not S.get("alpha", false): sv.add_child(env)
	for o in S.objs:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = MultiMesh.new()
		mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mi.multimesh.use_custom_data = true
		mi.multimesh.use_colors = true
		mi.multimesh.mesh = Kzm.load_raw("res://../raw/%s.kzm" % o.m)
		mi.multimesh.instance_count = 1
		mi.multimesh.set_instance_transform(0, Transform3D())
		mi.multimesh.set_instance_color(0, Color.WHITE)
		var tc = o.get("t", [1, 1, 1])
		mi.multimesh.set_instance_custom_data(0, Color(tc[0], tc[1], tc[2]))
		mi.material_override = Look.mat_for(o.m)
		if o.has("look"): Hero.paint(mi.material_override, Hero.clean(o.look))
		var p = o.get("p", [0, 0, 0])
		mi.position = Vector3(p[0], p[1], p[2])
		mi.rotation_degrees.y = o.get("yaw", 0)
		mi.scale = Vector3.ONE * o.get("s", 1.0)
		sv.add_child(mi)
		if FileAccess.file_exists("res://../raw/%s_fur.kzm" % o.m): mi.add_child(Look.fur_node(Kzm.load_raw("res://../raw/%s_fur.kzm" % o.m), int(S.get("shells", 14)), S.get("flen", 0.045), S.get("fden", 7.0)))
	var cam := Camera3D.new()
	sv.add_child(cam)
	cam.current = true
	var i := 0
	for v in S.views:
		cam.fov = v.get("fov", 24)
		cam.look_at_from_position(Vector3(v.eye[0], v.eye[1], v.eye[2]), Vector3(v.at[0], v.at[1], v.at[2]))
		for f in 3: await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i * W, 0))
		i += 1
	sheet.save_png(ar[1])
	get_tree().quit()
