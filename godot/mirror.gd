# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Pictures of you as you look now: the round portrait in the menus, and the walk on the loading page.
# The world stands still for the few frames this takes, since the light is moved for it.
extends Node

var main
var face: ImageTexture      # your portrait; null until the first one is taken
var busy := false
var again := false          # your look changed while a picture was being taken
var walk := false           # the loading page's walk is wanted too


func take(with_walk := false) -> void:
	if DisplayServer.get_name() == "headless": return   # nothing is drawn there, so nothing would ever be ready
	walk = walk or with_walk
	if busy:
		again = true
		return
	busy = true
	var was: int = main.stage.render_target_update_mode
	main.still = true
	main.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var sv := SubViewport.new()
	sv.msaa_3d = Viewport.MSAA_4X
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.size = Vector2i(512, 512)
	add_child(sv)
	var cam := Camera3D.new()
	sv.add_child(cam)
	cam.current = true
	Look.mood("day")
	Look.g("fog_col", Vector4(0.66, 0.80, 0.90, 0.0))
	Look.g("lamp_col", Vector4(0, 0, 0, 0))
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 1))
	im.generate_mipmaps()
	Look.ground_map(ImageTexture.create_from_image(im), Rect2(0, 0, 0.01, 0.01))
	var you := Actor.new()
	sv.add_child(you)
	you.setup("player", 1.0, 0)
	you.shadow.visible = false
	again = true
	while again:
		again = false
		you.restyle()
		await _portrait(sv, cam, you)
	if walk:
		walk = false
		await _walk(sv, cam, you)
	sv.queue_free()
	if main.showing == "world": main.w3d.relight()
	elif main.showing == "arena": main.arena.relight()
	main.stage.render_target_update_mode = was
	main.settle = 40
	main.still = false
	busy = false
	if again: take()


func _shot(sv: SubViewport) -> Image:
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var im := sv.get_texture().get_image()
	if im: im.convert(Image.FORMAT_RGBA8)
	return im


func _portrait(sv: SubViewport, cam: Camera3D, you: Actor) -> void:
	sv.size = Vector2i(512, 512)
	you.body.rotation.y = deg_to_rad(20)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 18
	var d := 0.47 * 1.04 / tan(deg_to_rad(9.0))
	cam.look_at_from_position(Vector3(0, 1.17 + d * 0.16, d), Vector3(0, 1.17, 0))
	var im: Image = await _shot(sv)
	if im == null or im.is_empty(): return
	var out := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	var round_: Image = load("res://art/round.png").get_image()
	if round_.is_compressed(): round_.decompress()
	round_.convert(Image.FORMAT_RGBA8)
	out.blit_rect_mask(im, round_, Rect2i(0, 0, 512, 512), Vector2i.ZERO)
	out.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	out.fix_alpha_edges()
	out.generate_mipmaps()
	face = ImageTexture.create_from_image(out)


# Twelve steps in a row. The page that loads the game keeps them and shows you there next time.
const N := 12
const PX := 288
func _walk(sv: SubViewport, cam: Camera3D, you: Actor) -> void:
	if not OS.has_feature("web") and not "--walk" in OS.get_cmdline_user_args(): return
	sv.size = Vector2i(PX, PX)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.9
	cam.look_at_from_position(Vector3(0, 0.95 + 0.7, 8), Vector3(0, 0.95 - 0.02, 0))
	Look.g("sun_dir", Vector3(-0.12, 0.30, 0.95).normalized())
	you.seed_t = 0.0
	you.want_yaw = deg_to_rad(58)
	you.snap()
	var strip := Image.create(PX * N, PX, false, Image.FORMAT_RGBA8)
	var stride := 1.05
	for i in 40 + N:
		you.last = Vector3(-stride / N, 0, 0)
		if i == 40: you.gait = -stride / N
		you.t = 1.2
		you.animate(stride / N / 1.75)
		you.shadow.visible = false
		if i < 40: continue
		var c := (i - 40) / float(N) * TAU
		you.rot("head", 0.02 * sin(c * 2.0), -0.22 + 0.03 * sin(c), 0.02 * sin(c))
		you.mat.set_shader_parameter("jq", you.q)
		you.mat.set_shader_parameter("blink", 0.0)
		var im: Image = await _shot(sv)
		if im == null or im.is_empty(): return
		strip.blit_rect(im, Rect2i(0, 0, PX, PX), Vector2i((i - 40) * PX, 0))
	strip.fix_alpha_edges()
	var b := strip.save_webp_to_buffer(true, 0.82)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('kizuna_you','%s')}catch(e){}" % Marshalls.raw_to_base64(b), true)
	else: strip.save_png("user://walk.png")
