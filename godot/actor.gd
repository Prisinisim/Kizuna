# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# One person or spirit standing in the 3D world: its model, its soft fur, its shadow and how it moves.
class_name Actor
extends Node3D

static var meshes := {}
static var shadow_mesh: PlaneMesh
static func get_mesh(n: String) -> Mesh:
	if not meshes.has(n):
		var p := "res://mesh/%s.res" % n
		meshes[n] = load(p) if ResourceLoader.exists(p) else null
	return meshes[n]

var who := ""
var mat: ShaderMaterial
var fmat: ShaderMaterial
var body: MeshInstance3D
var fur: MultiMeshInstance3D
var worn: MeshInstance3D   # what its tale has given it to wear
var wmat: ShaderMaterial
var form := ""
var par := PackedInt32Array()
var sword: Node3D          # a paired blade, in the hand or on the back
var smat: ShaderMaterial
var mask: Node3D           # a spirit mask on the side of the head
var sail: MeshInstance3D   # the kite, when gliding
var air := 0.0             # how far the kite is open
var wet := 0.0             # how deep in the water
var shade: MeshInstance3D  # a paper umbrella, for the rain
var brolly := 0.0          # how far it is open
var brolly_kind := "wagasa_r"
var on_back := false
var shadow: MeshInstance3D
var joints := {}
var rest := PackedVector3Array()
var q := PackedVector4Array()
var kind := "human"      # human, beast, or loose (no legs: floats, hops or coils)
var info := {}
var tall := 1.0
var yaw := 0.0
var want_yaw := 0.0
var turn := 16.0          # how fast it turns to look the other way
var gait := 0.0          # distance walked, drives the legs
var moving := 0.0
var speed := 0.0
var gaze := 0.0            # how far the head tips up to meet a camera high above
var eye := 0.0              # which side the camera is on, 0 = the usual one
var pose := ""             # held for a photo
var was_pose := ""
var posed := 0.0
var seed_t := 0.0
var t := 0.0
var last := Vector3.INF
var act := ""            # one-off move: strike, cast, hurt, cheer, guard, faint
var act_t := 0.0
var lift := 0.0
var size := 1.0


func setup(n: String, scale_to := 0.85, shells := 8) -> Actor:
	who = n
	size = scale_to
	var m := get_mesh(n)
	if n == "player" or m == null: m = get_mesh(Hero.pieces(Hero.look)[0])
	body = MeshInstance3D.new()
	body.mesh = m
	mat = Look.model_mat()
	body.material_override = mat
	body.scale = Vector3.ONE * size
	add_child(body)
	if n == "player": restyle()
	info = m.get_meta("info", {})
	tall = (m.get_aabb().end.y if n != "player" else Hero.TALL) * size
	kind = info.get("kind", "beast" if info.has("sit") else "human")
	seed_t = randf() * 20.0
	var js: Array = m.get_meta("joints", [])
	var jp := PackedVector3Array()
	jp.resize(16)
	par.resize(16)
	q.resize(16)
	for i in 16:
		par[i] = -1
		q[i] = Vector4(0, 0, 0, 1)
	for i in js.size():
		jp[i] = Vector3(js[i].p[0], js[i].p[1], js[i].p[2])
		par[i] = int(js[i].parent)
		joints[js[i].name] = i
	rest = jp
	var f := get_mesh(n + "_fur")
	if f != null and shells > 0:
		fur = Look.fur_node(f, shells, info.get("flen", 0.062), info.get("fden", 8.5))
		body.add_child(fur)
		fmat = fur.material_override
	for mm in [mat, fmat]:
		if mm == null: continue
		mm.set_shader_parameter("rig", js.size() > 0)
		mm.set_shader_parameter("jp", jp)
		mm.set_shader_parameter("par", par)
		mm.set_shader_parameter("jq", q)
	if info.has("lid"):
		var c := Color(info.lid)
		mat.set_shader_parameter("lidc", c)
	if shadow_mesh == null:
		shadow_mesh = PlaneMesh.new()
		shadow_mesh.size = Vector2(3, 3)
	shadow = MeshInstance3D.new()
	shadow.mesh = shadow_mesh
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shadow.gdshader")
	sm.render_priority = -1
	sm.set_shader_parameter("size", Vector2(info.get("wide", 0.26 if kind == "human" else 0.30) * size, tall))
	shadow.material_override = sm
	shadow.layers = 2
	add_child(shadow)
	return self


# You: put on the pieces and colours of your own look.
var bits := []
func restyle(look := Hero.look) -> void:
	for b in bits: b.queue_free()
	bits = []
	var ps := Hero.pieces(look)
	body.mesh = get_mesh(ps[0])
	for n in ps.slice(1):
		var mi := MeshInstance3D.new()
		mi.mesh = get_mesh(n)
		mi.material_override = mat
		body.add_child(mi)
		bits.append(mi)
	Hero.paint(mat, look)


# A spirit whose tale has taken shape: guardian, wildfire or trickster.
const HUE := {"guardian": Color(0.90, 0.96, 1.12), "wildfire": Color(1.16, 0.84, 0.76), "trickster": Color(1.0, 0.95, 1.06)}
func dress(f: String) -> Actor:
	var m := get_mesh("w_%s_%s" % [who, f]) if f != "" else null
	if m == null: return self
	form = f
	worn = MeshInstance3D.new()
	worn.mesh = m
	wmat = Look.model_mat()
	worn.material_override = wmat
	for k in ["rig", "jp", "par", "jq"]: wmat.set_shader_parameter(k, mat.get_shader_parameter(k))
	body.add_child(worn)
	set_tint(HUE[f])
	return self


# Where a joint has carried the body around it.
func bone(n: String) -> Transform3D:
	var i: int = joints.get(n, -1)
	var at := Transform3D()
	while i >= 0:
		var b := Basis(Quaternion(q[i].x, q[i].y, q[i].z, q[i].w))
		at = Transform3D(b, rest[i] - b * rest[i]) * at
		i = par[i]
	return at


# A paired blade, put together from its parts.
static func make_sword(parts: Array, m: ShaderMaterial) -> Node3D:
	var n := Node3D.new()
	for k in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = get_mesh(k)
		mi.material_override = m
		n.add_child(mi)
	return n


func wield(parts: Array, back := false) -> void:
	if sword: sword.queue_free()
	sword = null
	on_back = back
	if parts.is_empty() or not joints.has("foreR"): return
	smat = Look.sword_mat()
	sword = make_sword(parts, smat)
	body.add_child(sword)
	hold_sword()


# One plain thing in the hand, like a wooden sword; "" to put it away.
func carry(n: String) -> void:
	if sword: sword.queue_free()
	sword = null
	on_back = false
	if n == "" or not joints.has("foreR"): return
	smat = Look.model_mat()
	var it := MeshInstance3D.new()
	it.mesh = get_mesh(n)
	it.material_override = smat
	sword = it
	body.add_child(sword)
	hold_sword()


# Half of a red cord around the left wrist.
var cord: MeshInstance3D
func tie(on := true) -> Actor:
	if cord: cord.queue_free()
	cord = null
	if not on or not joints.has("foreL"): return self
	cord = MeshInstance3D.new()
	cord.mesh = get_mesh("braid")
	cord.material_override = Look.model_mat()
	body.add_child(cord)
	hold_cord()
	return self
func hold_cord() -> void:
	var y := Vector3(0.054, -0.128, 0.043).normalized()
	var z := (Vector3(0.6, 0.2, 1.0) - y * Vector3(0.6, 0.2, 1.0).dot(y)).normalized()
	cord.transform = bone("foreL") * Transform3D(Basis(y.cross(z), y, z), Vector3(0.279, 0.483, 0.045))


const GRIP := Vector3(-0.292, 0.452, 0.055)
func hold_sword() -> void:
	if on_back:
		var b := Basis(Vector3(0, 0, 1), deg_to_rad(-112.0)) * Basis(Vector3.UP, PI)
		sword.transform = bone("torso") * Transform3D(b * Basis.from_scale(Vector3.ONE * 0.78), Vector3(-0.40, 0.80, -0.25))
		return
	var y := Vector3(-0.10, -0.12, 1.0).normalized()    # along the blade
	var x := (Vector3(0, -1, 0) - y * Vector3(0, -1, 0).dot(y)).normalized()   # the edge, down
	sword.transform = bone("foreR") * Transform3D(Basis(x, y, x.cross(y)), GRIP)


func put_mask(m: String) -> void:
	if mask: mask.queue_free()
	mask = null
	if m == "" or not joints.has("head"): return
	var mi := MeshInstance3D.new()
	mi.mesh = get_mesh("msk_" + m)
	mi.material_override = Look.model_mat()
	body.add_child(mi)
	mask = mi
	hold_mask()


const MASK_AT := Vector3(0.36, 1.30, 0.17)
func hold_mask() -> void:
	mask.transform = bone("head") * Transform3D(Basis(Vector3.UP, deg_to_rad(44.0)) * Basis(Vector3.RIGHT, -0.22) * Basis.from_scale(Vector3.ONE * 0.96), MASK_AT)


func hold_sail() -> void:
	if air <= 0.01:
		if sail: sail.visible = false
		return
	if sail == null:
		sail = MeshInstance3D.new()
		sail.mesh = get_mesh("sail")
		sail.material_override = Look.model_mat()
		body.add_child(sail)
	sail.visible = true
	sail.transform = Transform3D(Basis(Vector3.RIGHT, 0.10 * sin(t * 5.0)).scaled(Vector3(air, lerpf(0.5, 1.0, air), air)), Vector3(0, 1.62, 0.06))


# A paper umbrella, open over the shoulder while it rains.
func hold_brolly() -> void:
	if brolly <= 0.01:
		if shade: shade.visible = false
		return
	if shade == null:
		shade = MeshInstance3D.new()
		shade.mesh = get_mesh(brolly_kind)
		shade.material_override = Look.model_mat()
		body.add_child(shade)
	shade.visible = true
	var hand := bone("foreR") * GRIP
	var y := Vector3(0.20, 0.80, -0.62).normalized()
	var b := Basis(Quaternion(Vector3.UP, y)) * Basis(Vector3.UP, gait * 1.4 + 0.12 * sin(t * 0.8))
	var o := smoothstep(0.25, 1.0, brolly)
	shade.transform = Transform3D(b * Basis.from_scale(Vector3(lerpf(0.12, 1.0, o), lerpf(0.7, 1.0, o), lerpf(0.12, 1.0, o))), hand)


func set_flash(c: Color) -> void:
	if smat: smat.set_shader_parameter("flash", c)
	mat.set_shader_parameter("flash", c)
	if wmat: wmat.set_shader_parameter("flash", c)
	if fmat: fmat.set_shader_parameter("flash", c)


func set_tint(c: Color) -> void:
	mat.set_shader_parameter("tint", c)
	if fmat: fmat.set_shader_parameter("tint", c)


func play(a: String) -> void:
	act = a
	act_t = 0.0


func face(d: String) -> void:
	want_yaw = {"down": 0.0, "up": PI, "left": -PI / 2, "right": PI / 2}[d]


func snap() -> void:
	yaw = want_yaw
	last = position


func rot(j: String, x: float, y := 0.0, z := 0.0) -> void:
	if not joints.has(j): return
	var k := Quaternion.from_euler(Vector3(x, y, z))
	q[joints[j]] = Vector4(k.x, k.y, k.z, k.w)


func _pulse(a: float, b: float, c: float) -> float:
	return clampf(minf(act_t / maxf(a, 0.001), (c - act_t) / maxf(c - b, 0.001)), 0.0, 1.0)


func animate(dt: float) -> void:
	t += dt
	var step := Vector3.ZERO if last == Vector3.INF else position - last
	step.y = 0.0
	last = position
	var d := step.length()
	if d > 1.0: d = 0.0
	speed = lerpf(speed, d / maxf(dt, 0.001), 1.0 - exp(-dt * 14.0))
	moving = clampf(speed / 1.6, 0.0, 1.0)
	gait += d
	yaw = lerp_angle(yaw, want_yaw, 1.0 - exp(-dt * turn))
	var tt := t + seed_t
	var bob := 0.0
	var lean := 0.0
	var twist := 0.0
	var run := clampf((speed - 4.2) / 3.0, 0.0, 1.0)
	posed = move_toward(posed, 1.0 if pose != "" and pose == was_pose else 0.0, dt * 5.0)
	if posed <= 0.0: was_pose = pose
	var pk := smoothstep(0.0, 1.0, posed)
	var drop := 0.0
	if act != "":
		act_t += dt
	match kind:
		"human":
			var ph := gait * TAU / lerpf(1.05, 1.5, run)
			var sw := sin(ph) * moving
			var amp := lerpf(0.62, 0.95, run)
			var br := sin(tt * 2.0) * 0.5 + 0.5
			bob = absf(cos(ph)) * 0.035 * moving + br * 0.004
			var la := -sw * amp * 0.75
			var ra := sw * amp * 0.75
			var lz := 0.05 + 0.03 * br
			var rz := -lz
			var lf := -0.25 * moving - 0.7 * run
			var rf := lf
			var tx := 0.05 * moving + 0.16 * run
			var ty := sw * 0.10
			var hx := sin(tt * 0.7) * 0.025
			var hy := sin(tt * 0.43) * 0.07 * (1.0 - moving)
			match act:
				"strike":
					var a := _pulse(0.10, 0.12, 0.5)
					var wind := _pulse(0.09, 0.10, 0.18)
					ra = lerpf(ra, -2.6, wind)
					ra = lerpf(ra, -0.5, a) if act_t > 0.12 else ra
					ty += 0.6 * wind - 0.75 * (a if act_t > 0.12 else 0.0)
					tx += 0.22 * a
					rf = -0.3
					if act_t > 0.5: act = ""
				"cast":
					var a := _pulse(0.14, 0.5, 0.8)
					la = lerpf(la, -1.7, a); ra = lerpf(ra, -1.7, a)
					lf = lerpf(lf, -0.5, a); rf = lerpf(rf, -0.5, a)
					tx -= 0.08 * a
					if act_t > 0.8: act = ""
				"cheer":
					var a := _pulse(0.16, 0.9, 1.2)
					la = lerpf(la, -2.7, a); ra = lerpf(ra, -2.7, a)
					lz += 0.35 * a; rz -= 0.35 * a
					bob += absf(sin(act_t * 9.0)) * 0.10 * a
					if act_t > 1.2: act = ""
				"guard":
					la = -1.25; ra = -1.25; lf = -1.3; rf = -1.3; tx += 0.10; lz = -0.25; rz = 0.25
				"hurt":
					var a := _pulse(0.05, 0.12, 0.45)
					tx -= 0.35 * a; hx -= 0.25 * a; la -= 0.7 * a; ra -= 0.7 * a; lz += 0.5 * a; rz -= 0.5 * a
					if act_t > 0.45: act = ""
				"talk":
					hx += sin(tt * 7.0) * 0.05
					ra = lerpf(ra, -0.9 + sin(tt * 5.0) * 0.15, _pulse(0.2, 1e9, 1e9 + 1))
					rf = -0.7
				"faint":
					lean = -clampf(act_t / 0.5, 0.0, 1.0) * 1.45
			var rfz := 0.0
			var lfz := 0.0
			var seat := 0.0
			if pk > 0.0:
				match was_pose:
					"wave":
						la = lerpf(la, -2.75, pk); lz = lerpf(lz, 0.45 + 0.16 * sin(tt * 7.0), pk); lf = lerpf(lf, -0.12, pk); lfz = 0.30 * sin(tt * 7.0 - 0.6) * pk
						hx -= 0.04 * pk; ty += 0.08 * pk
					"cheer":
						la = lerpf(la, -2.75, pk); ra = lerpf(ra, -2.75, pk); lz = lerpf(lz, 0.42, pk); rz = lerpf(rz, -0.42, pk)
						bob += absf(sin(tt * 6.0)) * 0.13 * pk; hx -= 0.10 * pk
					"bow":
						tx += 0.72 * pk; hx += 0.55 * pk; la = lerpf(la, -0.55, pk); ra = lerpf(ra, -0.55, pk); lf = lerpf(lf, -0.35, pk); rf = lerpf(rf, -0.35, pk)
					"sit":
						seat = pk; tx -= 0.10 * pk; hx += 0.06 * pk; la = lerpf(la, -0.42, pk); ra = lerpf(ra, -0.42, pk); lz = lerpf(lz, 0.06, pk); rz = lerpf(rz, -0.06, pk); lf = lerpf(lf, -0.55, pk); rf = lerpf(rf, -0.55, pk)
					"draw":
						ra = lerpf(ra, -1.15, pk); rf = lerpf(rf, -0.55, pk); rz = lerpf(rz, 0.10, pk); la = lerpf(la, -0.45, pk); lz = lerpf(lz, 0.35, pk); ty -= 0.35 * pk; tx += 0.06 * pk
			if brolly > 0.0:   # the hand that holds the umbrella rests at the shoulder
				ra = lerpf(ra, -0.55 + 0.05 * sw, brolly)
				rf = lerpf(rf, -1.75, brolly)
				rz = lerpf(rz, 0.10, brolly)
			if wet > 0.02:      # paddling: long strokes, legs out behind
				var st := tt * lerpf(2.2, 6.5, moving)
				la = lerpf(la, -1.45 + 0.75 * sin(st) , wet); ra = lerpf(ra, -1.45 - 0.75 * sin(st), wet)
				lz = lerpf(lz, 0.35, wet); rz = lerpf(rz, -0.35, wet)
				lf = lerpf(lf, -0.35, wet); rf = lerpf(rf, -0.35, wet)
				lean += 0.34 * wet * moving
				bob = lerpf(bob, 0.035 * sin(tt * 2.6), wet)
				ty = lerpf(ty, 0.12 * sin(st), wet)
			if air > 0.0:       # hanging from the kite
				la = lerpf(la, -2.85, air); ra = lerpf(ra, -2.85, air)
				lz = lerpf(lz, -0.10, air); rz = lerpf(rz, 0.10, air)
				lf = lerpf(lf, -0.15, air); rf = lerpf(rf, -0.15, air)
				lean += 0.22 * air
				sw = lerpf(sw, 0.35 * sin(tt * 3.0), air)
				twist = 0.05 * sin(tt * 2.1) * air
			rot("torso", tx, ty, 0)
			hx -= gaze * maxf(0.0, cos(yaw - eye))
			rot("head", hx - tx * 0.6, hy - ty * 0.7 - gaze * 1.1 * sin(yaw - eye), -gaze * 0.75 * sin(yaw - eye))
			rot("hair", 0.10 * moving + 0.25 * run + sin(tt * 1.6) * 0.04, 0, -sw * 0.12 + sin(tt * 1.1) * 0.04)
			rot("armL", la, 0, lz)
			rot("armR", ra, 0, rz)
			rot("foreL", lf, 0, lfz)
			rot("foreR", rf, 0, rfz)
			rot("legL", lerpf(sw * amp, -1.42, seat), 0, 0.16 * seat)
			rot("legR", lerpf(-sw * amp, -1.42, seat), 0, -0.16 * seat)
			drop = 0.30 * seat
			rot("shinL", maxf(0.0, -cos(ph)) * 0.9 * moving * amp, 0, 0)
			rot("shinR", maxf(0.0, cos(ph)) * 0.9 * moving * amp, 0, 0)
			rot("hips", 0, -ty * 0.8, sw * 0.03)
		"beast":
			var ph := gait * TAU / 0.72
			var a := 0.75 * moving
			bob = absf(sin(ph)) * 0.03 * moving
			rot("legFL", sin(ph) * a); rot("legBR", sin(ph + 0.5) * a)
			rot("legFR", -sin(ph) * a); rot("legBL", -sin(ph + 0.5) * a)
			var wag := sin(tt * (3.0 + 4.0 * moving)) * (0.16 + 0.10 * moving)
			rot("tail1", 0.10 * sin(tt * 1.3) - 0.30 * moving, wag, 0)
			rot("tail2", 0.08 * sin(tt * 1.3 - 0.7), wag * 0.9, 0)
			rot("tail3", 0.08 * sin(tt * 1.3 - 1.4), wag * 0.8, 0)
			var hx := sin(tt * 0.9) * 0.05
			var hy := sin(tt * 0.5) * 0.16 * (1.0 - moving)
			var hz := sin(tt * 0.31) * 0.07 * (1.0 - moving)
			match act:
				"strike":
					var p := _pulse(0.12, 0.2, 0.5)
					lean = 0.30 * p; bob += 0.20 * p; hx -= 0.2 * p
					if act_t > 0.5: act = ""
				"cast":
					var p := _pulse(0.14, 0.5, 0.8)
					lean = -0.22 * p; hx -= 0.35 * p
					rot("tail1", -0.5 * p, wag, 0)
					if act_t > 0.8: act = ""
				"cheer":
					bob += absf(sin(act_t * 10.0)) * 0.16
					if act_t > 1.2: act = ""
				"hurt":
					var p := _pulse(0.05, 0.12, 0.45)
					lean = -0.25 * p; hz += 0.3 * p
					if act_t > 0.45: act = ""
				"faint":
					lean = 0.0
			rot("body", 0.02 * sin(tt * 2.2), 0, 0)
			if pk > 0.0 and was_pose == "roar": hx -= 0.30 * pk
			if pk > 0.0 and was_pose == "nap": hx += 0.34 * pk
			rot("head", hx - gaze * 0.9 * maxf(0.0, cos(yaw - eye)), hy - gaze * 0.9 * sin(yaw - eye), hz - gaze * 0.6 * sin(yaw - eye))
		_:
			# spirits without a walk: each floats or hops, its loose parts swaying
			var fl: float = info.get("float", 0.0)
			bob = fl + sin(tt * 1.9) * 0.045 * (1.0 if fl > 0.0 else 0.0)
			var hop: float = info.get("hop", 0.0)
			if hop > 0.0:
				bob += absf(sin(gait * TAU / 0.9)) * hop * moving + maxf(0.0, sin(tt * 2.6)) * 0.012
			for n in joints:
				var i: int = joints[n]
				var k := i * 0.7
				var amp := 0.10
				if n.begins_with("wing"): 
					var s := -1.0 if n.ends_with("R") else 1.0
					rot(n, 0, 0, s * (0.35 + 0.55 * sin(tt * (7.0 + 5.0 * moving))))
					continue
				if n == "body" or n == "root": amp = 0.03
				rot(n, sin(tt * 1.7 + k) * amp, sin(tt * 1.1 + k * 1.7) * amp * 1.2, sin(tt * 1.4 - k) * amp)
			match act:
				"strike":
					var p := _pulse(0.12, 0.2, 0.5)
					lean = 0.40 * p
					if act_t > 0.5: act = ""
				"cast":
					var p := _pulse(0.14, 0.5, 0.8)
					lean = -0.20 * p; bob += 0.10 * p
					if act_t > 0.8: act = ""
				"cheer":
					bob += absf(sin(act_t * 9.0)) * 0.14
					if act_t > 1.2: act = ""
				"hurt":
					var p := _pulse(0.05, 0.12, 0.45)
					lean = -0.30 * p; twist = sin(act_t * 40.0) * 0.12 * p
					if act_t > 0.45: act = ""
	if pk > 0.0 and kind != "human":
		match was_pose:
			"hop": bob += absf(sin(tt * 5.5)) * 0.24 * pk; lean -= 0.10 * pk
			"roar": lean -= (0.20 + 0.03 * sin(tt * 16.0)) * pk; bob += 0.02 * pk
			"nap": bob = lerpf(bob, info.get("float", 0.0) * 0.45 + 0.012 * sin(tt * 1.4), pk); lean += 0.10 * pk
	body.position.y = (bob - drop) * size + lift
	body.rotation = Vector3(lean, yaw + twist, 0)
	mat.set_shader_parameter("jq", q)
	if fmat: fmat.set_shader_parameter("jq", q)
	if wmat: wmat.set_shader_parameter("jq", q)
	if sword: hold_sword()
	if cord: hold_cord()
	if mask: hold_mask()
	if air > 0.0 or sail: hold_sail()
	if brolly > 0.0 or shade: hold_brolly()
	var bl := fmod(tt, 3.7 + 0.6 * sin(seed_t))
	mat.set_shader_parameter("blink", 1.0 if act == "faint" or (pose == "nap" and pk > 0.5) else (clampf(1.0 - absf(bl - 0.09) / 0.09, 0.0, 1.0) if bl < 0.18 else 0.0))
	shadow.material_override.set_shader_parameter("up", body.position.y)
	shadow.visible = wet < 0.4
	shadow.position = Vector3(0, 0.02 - position.y, 0)
