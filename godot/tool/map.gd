# draws each land from above for the map: godot res://tool/map.tscn -- outdir area...
extends Node
const PPC := 26.0
const PITCH := 62.0
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(400, 400)
	await get_tree().process_frame
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	m.game.picture = 2
	m.ui.quality = 2
	m.apply_quality()
	for i in 20: await get_tree().process_frame
	m.game.new_game()
	m.game.G.flags.intro_done = true
	m.game.G.party.append(m.game.make_spirit("kohaku", 5))
	m.game.mode = "world"
	m.game.busy = true
	for i in range(1, a.size()):
		m.game.G.area = a[i]
		m.game.G.player = {"x": 11, "y": 14, "facing": "down"}
		m.game.setup_world()
		for k in 30: await get_tree().process_frame
		m.set_process(false)
		m.w3d.me.visible = false
		if m.w3d.pal: m.w3d.pal.visible = false
		for id in m.w3d.people: m.w3d.people[id].visible = false
		if m.w3d.fx: m.w3d.fx.visible = false
		var w: float = m.game.world.w
		var h: float = m.game.world.h
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		var s := sin(deg_to_rad(PITCH))
		m.stage.size = Vector2i(int(w * PPC), int(h * s * PPC))
		c.keep_aspect = Camera3D.KEEP_WIDTH
		c.size = w
		c.rotation_degrees = Vector3(-PITCH, 0, 0)
		var dir := Vector3(0, s, cos(deg_to_rad(PITCH)))
		c.position = Vector3(w / 2.0, 0, h / 2.0) + dir * 45.0
		c.near = 1.0
		c.far = 120.0
		m.stage.add_child(c)
		c.current = true
		Look.g("see", Vector4(-99, 0, -99, 0))
		Look.g("to_cam", dir)
		Look.g("fog_col", Vector4(0, 0, 0, 0))
		for r in ["rip_a", "rip_b"]: m.w3d.ground_mat.set_shader_parameter(r, Vector4.ZERO)
		m.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for k in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.stage.get_texture().get_image().save_png(a[0] + "/" + a[i] + ".png")
		print("print ", a[i], m.stage.size)
		c.queue_free()
		m.w3d.cam.current = true
		m.set_process(true)
	get_tree().quit()
