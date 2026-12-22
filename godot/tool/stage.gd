# makes pictures of the world: godot ... res://tool/stage.tscn -- spec.json out.png
extends Node
class Fake:
	extends RefCounted
	const Data = preload("res://data.gd")
	var D: Dictionary = Data.DATA
	var TID := {}
	var world := {}
	var player := {}
	var G := {}
	var frame := 0
	var night := false
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var S: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var f := Fake.new()
	for i in f.D.tiles.size(): f.TID[f.D.tiles[i]] = i
	var ar: Dictionary = f.D.areas[S.area]
	var ns := []
	for n in ar.npcs:
		var m: Dictionary = n.duplicate(true)
		m.merge({"ox": 0, "oy": 0, "hidden": false, "bubble": false, "facing": "down"})
		ns.append(m)
	for n in S.get("npcs", []): ns.append(n.merged({"ox": 0, "oy": 0, "hidden": false, "bubble": false, "facing": "down"}))
	f.world = {"area": S.area, "map": ar.map, "w": ar.map[0].size(), "h": ar.map.size(), "npcs": ns, "indoor": ar.get("indoor", false), "houses": ar.get("houses", []), "def": ar}
	f.player = {"x": S.x, "y": S.y, "ox": S.get("ox", 0), "oy": S.get("oy", 0), "facing": S.get("facing", "down"), "moving": false}
	f.G = {"party": [{"id": S.get("pal", "kohaku")}]}
	f.night = S.get("night", false)
	var sv := SubViewport.new()
	sv.size = Vector2i(S.w, S.h)
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var w = load("res://world3d.gd").new()
	w.game = f
	sv.add_child(w)
	var t0 := Time.get_ticks_msec()
	w.update_view(0.016)
	print("print build ms ", Time.get_ticks_msec() - t0)
	for i in S.get("steps", 20):
		f.frame += 2
		if S.has("walk"):
			f.player.ox += S.walk[0]
			f.player.oy += S.walk[1]
		w.update_view(0.033)
	for i in 3:
		await get_tree().process_frame
		w.update_view(0.016)
	await RenderingServer.frame_post_draw
	var r := sv.get_viewport_rid()
	print("print tris ", RenderingServer.viewport_get_render_info(r, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.viewport_get_render_info(r, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	sv.get_texture().get_image().save_png(a[1])
	get_tree().quit()
