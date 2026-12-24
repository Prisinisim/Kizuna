# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Rain and mist in the air, for the land and for a fight. The pictures move by themselves; this only places them.
class_name Sky3D
extends Node3D

var streaks: MeshInstance3D
var sheets := []
var was := Vector4(-1, 0, 0, 0)


func setup(quality: int, heights: Array, size := Vector2(44, 34)) -> Sky3D:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var at := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var n: int = [420, 800, 1200][quality]
	var m: int = [70, 170, 260][quality]
	for i in n + m:
		var c := Color(r.randf(), r.randf(), r.randf(), r.randf_range(0.02, 0.96))
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			at.append(Vector3.ZERO)
			col.append(c)
			uv.append(q)
			uv2.append(Vector2(0.0 if i < n else 1.0, 0))
		idx.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = at
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	streaks = MeshInstance3D.new()
	streaks.mesh = me
	streaks.layers = 2
	streaks.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 40, 400))
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/rain.gdshader")
	mt.render_priority = 6
	streaks.material_override = mt
	add_child(streaks)
	for i in mini(heights.size(), quality + 2):
		var pm := PlaneMesh.new()
		pm.size = size
		var s := MeshInstance3D.new()
		s.mesh = pm
		s.layers = 2
		var k := ShaderMaterial.new()
		k.shader = load("res://shaders/fogbank.gdshader")
		k.set_shader_parameter("nz", load("res://art/gnoise.png"))
		k.render_priority = 5
		s.material_override = k
		s.position.y = heights[i]
		add_child(s)
		sheets.append(s)
	visible = false
	return self


func show_at(mid: Vector3, w: Vector4) -> void:
	if w != was:
		was = w
		Look.g("wet", w)
	visible = w.y > 0.01 or w.z > 0.01
	if not visible: return
	streaks.visible = w.y > 0.01
	if streaks.visible: streaks.material_override.set_shader_parameter("mid", mid)
	for s in sheets:
		s.visible = w.z > 0.01
		s.position.x = mid.x
		s.position.z = mid.z
