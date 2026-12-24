class_name Kzm
static func pk(t: int, n: int, b: PackedByteArray, o: int, sz: int):
	var h := PackedByteArray()
	h.resize(8)
	h.encode_u32(0, t)
	h.encode_u32(4, n)
	h.append_array(b.slice(o, o + n * sz))
	return bytes_to_var(h)
static func load_raw(path: String) -> ArrayMesh:
	var b := FileAccess.get_file_as_bytes(path)
	var hl := b.decode_u32(0)
	var hd: Dictionary = JSON.parse_string(b.slice(4, 4 + hl).get_string_from_utf8())
	var o := 4 + hl
	var n := int(hd.n)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pk(TYPE_PACKED_VECTOR3_ARRAY, n, b, o, 12)
	o += n * 12
	a[Mesh.ARRAY_NORMAL] = pk(TYPE_PACKED_VECTOR3_ARRAY, n, b, o, 12)
	o += n * 12
	var c := PackedColorArray()
	c.resize(n)
	for i in n: c[i] = Color8(b[o + i * 4], b[o + i * 4 + 1], b[o + i * 4 + 2], b[o + i * 4 + 3])
	a[Mesh.ARRAY_COLOR] = c
	o += n * 4
	# this engine version reads only one number per custom slot, so four small values share one float
	var c0 := PackedFloat32Array()
	c0.resize(n)
	var c1 := PackedFloat32Array()
	c1.resize(n)
	for i in n:
		var q := o + i * 4
		var r := q + n * 4
		c0[i] = (b[q + 2] / 16) * 262144 + (b[q] >> 2) * 4096 + (b[q + 1] >> 2) * 64 + (b[q + 3] >> 2)
		c1[i] = (b[r + 2] * 256 + b[r]) * 256 + b[r + 1]
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_CUSTOM1] = c1
	o += n * 8
	a[Mesh.ARRAY_TEX_UV] = pk(TYPE_PACKED_VECTOR2_ARRAY, n, b, o, 8)
	o += n * 8
	a[Mesh.ARRAY_INDEX] = b.slice(o, o + int(hd.f) * 4).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | (Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.set_meta("joints", hd.joints)
	m.set_meta("info", hd.info)
	return m
