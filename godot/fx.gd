# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Sparks, flames, drops, petals and smoke: one cheap batch of little pictures that always face you.
class_name Fx
extends MeshInstance3D

enum { GLOW, FLAME, DROP, PETAL, STONE, STAR, SWIRL, PUFF, SLASH, HALO, HEART }
var ps: Array = []
var most := 160
var corner := PackedVector2Array()
var order := PackedInt32Array()


func setup(n := 160) -> Fx:
	most = n
	mesh = ArrayMesh.new()
	mesh.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 140))
	for i in n:
		corner.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		order.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fx.gdshader")
	m.render_priority = 4
	material_override = m
	custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 140))
	return self


# o: p, v, life, s (size), s1 (size at the end), c, k (shape), g (pull down), drag, spin, a (glow 0..1), wait, rot, str (stretch), sway
func add(o: Dictionary) -> void:
	if ps.size() >= most: return
	o.t = -float(o.get("wait", 0.0))
	o.rot = o.get("rot", 0.0)
	o.v = o.get("v", Vector3.ZERO)
	ps.append(o)


# The little lights that drift off a spirit whose tale has taken shape.
func tale(a: Actor, much := 1.0) -> void:
	if a.form == "" or randf() > 0.10 * much: return
	var p := a.position + Vector3(randf_range(-0.3, 0.3), a.tall * randf_range(0.35, 0.95), randf_range(-0.2, 0.3))
	match a.form:
		"wildfire": add({"p": p, "v": Vector3(randf_range(-0.1, 0.1), 0.9, 0), "life": 0.8, "s": 0.15, "s1": 0.03, "c": Color(0.45, 0.75, 1.0) if a.who in ["hinoko", "toribi"] else Color(1.0, 0.55, 0.16), "k": GLOW, "a": 0.8, "sway": 0.4})
		"guardian": if randf() < 0.4: add({"p": p, "life": 0.7, "s": 0.05, "s1": 0.22, "c": Color(1.0, 0.86, 0.45), "k": STAR, "a": 0.8, "spin": 2.0})
		"trickster": if randf() < 0.4: add({"p": p + Vector3(0, 0.25, 0), "v": Vector3(randf_range(-0.4, 0.4), -0.15, 0), "life": 1.6, "s": 0.12, "c": Color(0.50, 0.80, 0.28) if randf() < 0.6 else Color(0.72, 0.45, 1.0), "k": PETAL, "spin": 3.0, "sway": 0.5})


func clear() -> void:
	ps.clear()
	mesh.clear_surfaces()


func animate(dt: float) -> void:
	var n := 0
	var at := PackedVector3Array()
	var tint := PackedColorArray()
	var size := PackedVector2Array()
	var kind := PackedFloat32Array()
	var keep: Array = []
	for o in ps:
		o.t += dt
		if o.t >= o.life: continue
		keep.append(o)
		if o.t < 0.0: continue
		o.v.y -= o.get("g", 0.0) * dt
		var dr: float = o.get("drag", 0.0)
		if dr > 0.0: o.v *= exp(-dt * dr)
		o.p += o.v * dt
		if o.has("sway"):
			o.p.x += sin(o.t * 2.3 + o.p.z * 3.0) * o.sway * dt
		if o.has("floor") and o.p.y < o.floor:
			o.p.y = o.floor
			o.v = Vector3(o.v.x * 0.3, absf(o.v.y) * 0.25, o.v.z * 0.3)
		o.rot += o.get("spin", 0.0) * dt
		var u: float = o.t / o.life
		var s: float = lerpf(o.s, o.get("s1", o.s), u)
		var fade: float = minf(1.0, o.t / minf(0.12, o.life * 0.3)) * minf(1.0, (1.0 - u) / o.get("out", 0.35))
		var c: Color = o.c
		var sz := Vector2(maxf(s, 0.001), 0.0)
		var tc := Color(c.r, c.g, c.b, c.a * fade)
		for i in 4:
			at.append(o.p)
			size.append(sz)
			tint.append(tc)
			kind.append(o.get("k", 0)); kind.append(o.get("a", 0.0)); kind.append(o.rot); kind.append(o.get("str", 1.0))
		n += 1
	ps = keep
	mesh.clear_surfaces()
	if n == 0: return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = at
	arr[Mesh.ARRAY_COLOR] = tint
	arr[Mesh.ARRAY_TEX_UV] = corner.slice(0, n * 4)
	arr[Mesh.ARRAY_TEX_UV2] = size
	arr[Mesh.ARRAY_CUSTOM0] = kind
	arr[Mesh.ARRAY_INDEX] = order.slice(0, n * 6)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


# ------------------------------------------------------------------ ready-made effects
static func rv(s := 1.0) -> Vector3:
	return Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))


func burst(at: Vector3, c: Color, n := 14, speed := 2.4, k := STAR, size := 0.22) -> void:
	add({"p": at, "life": 0.28, "s": 0.5, "s1": 2.1, "c": Color(c, 0.8), "k": GLOW, "a": 0.9})
	add({"p": at, "life": 0.34, "s": 0.4, "s1": 2.0, "c": Color(1, 1, 0.92, 0.8), "k": HALO, "a": 0.7})
	for i in n:
		var v := rv().normalized() * speed * randf_range(0.4, 1.0)
		add({"p": at + v * 0.04, "v": v, "drag": 3.0, "g": 1.4, "life": randf_range(0.35, 0.7), "s": size * randf_range(0.6, 1.2), "s1": size * 0.2, "c": c, "k": k, "a": 0.6 if k == STAR else 0.0, "rot": randf() * TAU, "spin": randf_range(-6, 6)})


func dust(at: Vector3, n := 6, c := Color(0.86, 0.76, 0.60, 0.6), s := 0.3) -> void:
	for i in n:
		var a := randf() * TAU
		add({"p": at + Vector3(cos(a), 0.1, sin(a)) * 0.1, "v": Vector3(cos(a), 0.4, sin(a)) * randf_range(0.4, 1.0), "drag": 3.0, "life": randf_range(0.4, 0.75), "s": s * 0.6, "s1": s * 1.8, "c": c, "k": PUFF, "rot": randf() * TAU, "out": 0.9})


func sparkle(at: Vector3, c: Color, n := 18, r := 0.6, h := 1.2) -> void:
	for i in n:
		var a := randf() * TAU
		add({"p": at + Vector3(cos(a) * r, randf() * h * 0.4, sin(a) * r), "v": Vector3(0, randf_range(0.5, 1.3), 0), "life": randf_range(0.6, 1.2), "wait": randf() * 0.5, "s": randf_range(0.10, 0.24), "s1": 0.04, "c": c, "k": STAR, "a": 0.7, "spin": 2.0})


func petals(at: Vector3, box: Vector3, c := Color(1.0, 0.80, 0.86)) -> void:
	add({"p": at + Vector3(randf_range(-box.x, box.x), randf_range(0, box.y), randf_range(-box.z, box.z)), "v": Vector3(randf_range(-0.5, -0.1), -0.42, randf_range(0.0, 0.2)), "life": randf_range(3.0, 5.5), "s": randf_range(0.07, 0.12), "c": c, "k": PETAL, "rot": randf() * TAU, "spin": randf_range(-2.5, 2.5), "sway": 0.6, "str": 1.2})
