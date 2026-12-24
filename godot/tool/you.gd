# a grid of you, as the game draws you: godot res://tool/you.tscn -- out.png view mask
extends Node3D
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Look.preset("portrait")
	var hairs: Array = Hero.ALL.hair
	var n := hairs.size()
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.2
	cam.position = Vector3(5.0, 1.75, 12)
	get_window().size = Vector2i(1560, 700)
	var wear: Array = Hero.ALL.wear
	var fits: Array = Hero.ALL.outfit
	for i in 12:
		var l := Hero.first()
		l.hair = hairs[i % n][0]
		l.tone = Hero.ALL.tone[(i * 3 + 1) % Hero.ALL.tone.size()][0]
		l.wear = wear[i % wear.size()][0]
		l.outfit = fits[i % fits.size()][0]
		l.cloth = Hero.ALL.cloth[(i * 5) % Hero.ALL.cloth.size()][0]
		Hero.look = l
		var y := Actor.new()
		add_child(y)
		y.setup("player", 1.0, 0)
		y.position = Vector3(i % 6 * 2.0, 0.0 if i > 5 else 2.0, 0)
		y.want_yaw = deg_to_rad(float(a[1]))
		if a.size() > 2 and a[2] != "": y.put_mask(a[2])
		if a.size() > 3: y.pose = a[3]
		y.snap()
		for k in 60: y.animate(0.016)
		y.shadow.visible = false
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
