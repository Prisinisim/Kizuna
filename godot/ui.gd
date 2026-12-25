# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Everything flat: the cards, buttons, bars and words over the 3D picture, and the fingers,
# mouse and keys that press them. Sizes are in points; S is how many screen pixels a point has.
extends Node2D

const INK := Color("#43291a")
const SUB := Color("#8a6845")
const CREAM := Color("#fff8ea")
const DARK := Color("#3b2114")
const RED := Color("#d63f2c")
const GOLD := Color("#ffd06a")
const RING := {"fire": Color("#e8573a"), "water": Color("#3f86dc"), "wind": Color("#38ac8c"), "earth": Color("#b57a44"), "sky": Color("#8a5fd0")}
const RARE := {"COMMON": Color("#8a6845"), "RARE": Color("#2f6fd0"), "PAIRED": Color("#a03fa0"), "LEGEND": Color("#d8782a")}
const ST := [["strike", "sword", "Strike"], ["guard", "shield", "Guard"], ["counter", "counter", "Counter"]]
const FACES := 256.0

var game = null
var main = null
var sheet: Texture2D
var logo: Texture2D
var faces: Texture2D
var face_at := {}
var tfaces: Texture2D      # and as their tales have shaped them
var tface_at := {}
var swords: Texture2D      # paired blades, a blade and a hilt laid over each other
var sword_at := {}
var reg := {}
var mpics: Texture2D       # the three spirit masks
var tf: Font
var bf: Font
var ci: RID

var W := 390.0
var H := 844.0
var S := 1.0
var top := 14.0          # kept clear for the phone's clock and camera
var low := 14.0          # kept clear for the phone's home bar
var inset := [0.0, 0.0, 0.0, 0.0]
var wide := false
var touch := false
var quality := 1

var hot := []            # what can be pressed this frame, later ones on top
var ptr := {}            # finger or mouse -> what it is doing
var hover := Vector2(-999, -999)
var hover_moved := false
var press := {}          # id -> 0..1, eases buttons down and up
var stick := Vector2.ZERO
var stick_c := Vector2.ZERO
var bars := {}           # shown bar values, so they glide
var A := 1.0             # see-through amount for what is drawn now
var zc := Vector2.ZERO
var zs := 1.0
var clock := 0.0
var last_over := ""
var dt := 0.016
var wraps := {}
var tb_rect := Rect2()
var mark = null          # where you tapped the ground


func _ready() -> void:
	sheet = load("res://art/ui.png")
	logo = load("res://art/logo.png")
	reg = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui.json"))
	if ResourceLoader.exists("res://art/faces.png"):
		faces = load("res://art/faces.png")
		face_at = JSON.parse_string(FileAccess.get_file_as_string("res://art/faces.json"))
		tfaces = load("res://art/tfaces.webp")
		tface_at = JSON.parse_string(FileAccess.get_file_as_string("res://art/tfaces.json"))
	swords = load("res://art/swords.webp")
	sword_at = JSON.parse_string(FileAccess.get_file_as_string("res://art/swords.json"))
	mpics = load("res://art/masks.webp")
	lpics = load("res://art/look.webp")
	tf = load("res://font/title.ttf")
	bf = load("res://font/body.ttf")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ci = get_canvas_item()
	touch = DisplayServer.is_touchscreen_available()


func layout() -> void:
	var v := get_viewport_rect().size
	wide = v.x > v.y * 1.05
	if wide:
		S = v.y / (400.0 if touch else 520.0)
		if v.x / S < 700.0: S = v.x / 700.0
	else:
		S = minf(v.x / 390.0, v.y / 700.0)
	S = maxf(S, 0.3)
	W = v.x / S
	H = v.y / S
	top = 14.0 + inset[0] / S
	low = 14.0 + inset[2] / S


func set_quality(q: int) -> void:
	quality = q
	game.picture = q
	main.apply_quality()


# ------------------------------------------------------------------ drawing helpers
func P(p: Vector2) -> Vector2:
	return (zc + (p - zc) * zs) * S


func col(c: Color) -> Color:
	return Color(c.r, c.g, c.b, c.a * A)


# A panel stretched to fit: r is the part you see, its soft shadow falls outside.
func np(n: String, r: Rect2, c := Color.WHITE) -> void:
	var g: Dictionary = reg[n]
	var pd: Array = g.k.pad
	var m: Array = g.k.m
	var k := zs * S / 3.0
	var o := P(r.position)
	draw_set_transform(o, 0, Vector2(k, k))
	var out := Rect2(-pd[0], -pd[1], r.size.x * 3.0 + pd[0] + pd[2], r.size.y * 3.0 + pd[1] + pd[3])
	var f := minf(1.0, 0.95 * minf(out.size.x / (m[0] + m[2]), out.size.y / (m[1] + m[3])))
	if f < 1.0:    # too small for its corners: draw it bigger and shrink it
		draw_set_transform(o, 0, Vector2(k, k) * f)
		out = Rect2(out.position, out.size)
		out = Rect2(-pd[0], -pd[1], r.size.x * 3.0 / f + pd[0] + pd[2], r.size.y * 3.0 / f + pd[1] + pd[3])
	# nine pieces by hand: the middle strips never squeeze the picture by more than half,
	# or the small copies of the sheet would smear the edges sideways
	var cc := col(c)
	var mid := Vector2(out.size.x - m[0] - m[2], out.size.y - m[1] - m[3])
	var src := Vector2(g.r[2] - m[0] - m[2], g.r[3] - m[1] - m[3])
	var use := Vector2(minf(src.x, mid.x * 1.6), minf(src.y, mid.y * 1.6))
	var dx := [out.position.x, out.position.x + m[0], out.position.x + m[0] + mid.x, out.end.x]
	var dy := [out.position.y, out.position.y + m[1], out.position.y + m[1] + mid.y, out.end.y]
	var sx := [[0.0, m[0]], [m[0] + (src.x - use.x) / 2.0, use.x], [m[0] + src.x, m[2]]]
	var sy := [[0.0, m[1]], [m[1] + (src.y - use.y) / 2.0, use.y], [m[1] + src.y, m[3]]]
	for j in 3:
		for i in 3:
			draw_texture_rect_region(sheet, Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j]), Rect2(g.r[0] + sx[i][0], g.r[1] + sy[j][0], sx[i][1], sy[j][1]), cc, false, true)
	draw_set_transform(Vector2.ZERO)


# One picture from the sheet, d points across, centred on c.
var hpics: Texture2D = load("res://art/hours.png")
func pic(n: String, c: Vector2, d: float, tint := Color.WHITE, spin := 0.0) -> void:
	if n.begins_with("hour"):
		var e := d * S * zs
		draw_set_transform(P(c), spin)
		draw_texture_rect_region(hpics, Rect2(-e / 2.0, -e / 2.0, e, e), Rect2(int(n.substr(4)) * 192.0, 294 if e < 58.0 else (196 if e < 115.0 else 0), 48 if e < 58.0 else (96 if e < 115.0 else 192), 48 if e < 58.0 else (96 if e < 115.0 else 192)), col(tint))
		draw_set_transform(Vector2.ZERO)
		return
	if not reg.has(n): return
	var r: Array = reg[n].r
	var k: float = d * S * zs / r[2]
	draw_set_transform(P(c), spin, Vector2(k, k))
	draw_texture_rect_region(sheet, Rect2(-r[2] / 2.0, -r[3] / 2.0, r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), col(tint))
	draw_set_transform(Vector2.ZERO)


# A round button whose face is r points in radius, centred on c.
func rnd(n: String, c: Vector2, r: float, tint := Color.WHITE) -> void:
	var g: Dictionary = reg[n]
	var k: float = r / g.k.r
	var off := Vector2(g.r[2] / 2.0 - g.k.c[0], g.r[3] / 2.0 - g.k.c[1]) * k
	pic(n, c + off, g.r[2] * k, tint)


func disc(cname: String, icon: String, c: Vector2, r: float) -> void:
	if icon.begins_with("hour"):
		pic(icon, c, r * 2.25)
		return
	rnd("d_" + (cname if reg.has("d_" + cname) else "red"), c, r)
	pic("i_" + icon, c, r * 1.25)


func face(id: String, c: Vector2, d: float, dim := false, form := "") -> void:
	if form != "" and tface_at.has(id + "_" + form):
		var q: Array = tface_at[id + "_" + form]
		var e := d * S * zs
		draw_texture_rect_region(tfaces, Rect2(P(c) - Vector2(e, e) / 2.0, Vector2(e, e)), Rect2(q[0] * 192.0, q[1] * 192.0, 192.0, 192.0), col(Color(0.55, 0.5, 0.5, 0.75) if dim else Color.WHITE))
		return
	if id == "player" and main.mirror.face:
		var w := d * S * zs
		draw_texture_rect(main.mirror.face, Rect2(P(c) - Vector2(w, w) / 2.0, Vector2(w, w)), false, col(Color(0.55, 0.5, 0.5, 0.75) if dim else Color.WHITE))
		return
	if faces == null or not face_at.has(id):
		disc("blue" if id == "player" else "red", "sword" if id == "player" else "paw", c, d * 0.44)
		return
	var p: Array = face_at[id]
	var o := P(c)
	var s := d * S * zs
	draw_texture_rect_region(faces, Rect2(o - Vector2(s, s) / 2.0, Vector2(s, s)), Rect2(p[0] * FACES, p[1] * FACES, FACES, FACES),
		col(Color(0.55, 0.5, 0.5, 0.75) if dim else Color.WHITE))


# A paired blade, d points across. dark: only its outline, for one you haven't made.
func sword(id: String, c: Vector2, d: float, dark := false, spin := 0.0) -> void:
	var e := d * S * zs
	for k in game.blades.parts(id):
		if not sword_at.has(k): continue
		var q: Array = sword_at[k]
		draw_set_transform(P(c), spin)
		draw_texture_rect_region(swords, Rect2(-e / 2.0, -e / 2.0, e, e), Rect2(q[0] * 160.0, q[1] * 160.0, 160.0, 160.0), col(Color(0.12, 0.07, 0.10, 0.82) if dark else Color.WHITE))
	draw_set_transform(Vector2.ZERO)


# A spirit mask, d points across.
func mask_pic(m: String, c: Vector2, d: float, tint := Color.WHITE, spin := 0.0) -> void:
	var e := d * S * zs
	draw_set_transform(P(c), spin)
	draw_texture_rect_region(mpics, Rect2(-e / 2.0, -e / 2.0, e, e), Rect2(game.masks.ORDER.find(m) * 384.0, 0, 384, 384), col(tint))
	draw_set_transform(Vector2.ZERO)


# The sun or the moon, with the ring filling as this part of the day runs out. Press it to rest until later.
func hour_dial(c: Vector2) -> void:
	var p: int = game.day.phase()
	var h: float = game.day.here()
	begin("rest", c)
	pic("hour%d" % p, c, 46, Color(1.08, 1.08, 1.08) if last_over == "rest" else Color.WHITE)
	if game.world.area != "hotaru_glade":
		var long: float = fposmod(game.day.STARTS[(p + 1) % 4] - game.day.STARTS[p], 24.0)
		var k: float = fposmod(h - game.day.STARTS[p], 24.0) / long
		draw_arc(P(c), 20.3 * S * zs, -PI / 2.0, -PI / 2.0 + TAU * clampf(k, 0.0, 1.0), 40, col(Color("#ffd45e")), 3.2 * S * zs, true)
	sky_mark(c + Vector2(-18, 19), 27.0, game.world.area)
	end()
	if not touch: tx("T", c + Vector2(25, 19), 12, CREAM, 1, tf, 1.6)
	add_hot("rest", Rect2(c - Vector2.ONE * 26.0, Vector2.ONE * 52.0), func(): if world_open(): game.queued["rest"] = true)


# Rain or mist, on a little disc of its own.
func sky_mark(c: Vector2, d: float, area: String) -> void:
	var k: String = game.weather.kind(area)
	var e := glide("sky" + str(int(d)), 0.0 if k == "clear" else 1.0, 7.0)
	if k != "clear": sky_last = k
	if e > 0.02: pic("hour5" if sky_last == "mist" else "hour4", c, d * e)

var sky_last := "rain"


# The button that changes your mask: shows the one you wear, or a faint one when your face is bare.
func mask_btn(c: Vector2, r: float) -> void:
	var on: String = game.masks.worn()
	begin("mask", c)
	rnd("d_sky" if on != "" else "d_earth", c, r, Color(1.08, 1.08, 1.08) if last_over == "mask" else Color.WHITE)
	mask_pic(on if on != "" else game.masks.owned()[0], c + Vector2(0, -r * 0.06), r * (1.9 if on != "" else 1.45), Color.WHITE if on != "" else Color(1, 0.95, 0.85, 0.42))
	end()
	add_hot("mask", Rect2(c - Vector2.ONE * (r + 6.0), Vector2.ONE * (r + 6.0) * 2.0), func(): if world_open(): game.queued["mask"] = true)


# A spirit gives you its face.
func draw_mask() -> void:
	var c: Dictionary = game.masks.card
	var M: Dictionary = game.masks.ALL[c.m]
	var e := 1.0 - pow(1.0 - clampf((game.frame - c.born) / 18.0, 0.0, 1.0), 3.0)
	scrim(0.55 * e)
	A = e
	var w := minf(W - 28.0, 440.0)
	var vl := lines_of(M.verse, 16.0, w - 56.0, bf)
	var fl := lines_of(c.foot, 14.0, w - 56.0, bf)
	var d := minf(230.0, H * 0.34)
	var h := 104.0 + vl.size() * 21.0 + 14.0 + fl.size() * 18.0 + 30.0
	var y0 := (H - h - d * 0.80) / 2.0 + d * 0.80
	var r := Rect2((W - w) / 2.0, y0 + (1.0 - e) * 30.0, w, h)
	np("panel", r)
	var m := r.get_center().x
	var at := Vector2(m, r.position.y - d * 0.32)
	for i in 12:   # slow rays of light behind it
		var a0 := i * TAU / 12.0 + clock * 0.18
		var p := PackedVector2Array([P(at), P(at + Vector2.from_angle(a0 - 0.10) * d * 0.95), P(at + Vector2.from_angle(a0 + 0.10) * d * 0.95)])
		draw_polygon(p, PackedColorArray([col(Color(1, 0.88, 0.55, 0.55)), col(Color(1, 0.88, 0.55, 0.0)), col(Color(1, 0.88, 0.55, 0.0))]))
	mask_pic(c.m, at + Vector2(0, 5.0 * sin(clock * 2.0)), d * (0.6 + 0.4 * e), Color.WHITE, 0.05 * sin(clock * 1.4))
	var y := r.position.y + d * 0.20
	tx(game.nice(c.head), Vector2(m, y + 14), 14.0, SUB, 1, bf)
	fit(M.name, Vector2(m, y + 43), 27, w - 48, Color("#7a4fb8"), 1)
	fit(M.does, Vector2(m, y + 66), 16, w - 40, RED, 1)
	y += 76.0
	for l in vl:
		tx(l, Vector2(m, y + 16), 16.0, INK, 1, bf)
		y += 21.0
	y += 10.0
	for l in fl:
		tx(l, Vector2(m, y + 13), 14.0, SUB, 1, bf)
		y += 18.0
	if game.frame - c.born > 24: pic("i_down", Vector2(m, r.end.y - 14 + 2.0 * sin(clock * 5.0)), 15, RED)
	A = 1.0
	hot.clear()
	add_hot("maskcard", Rect2(0, 0, W, H), func(): game.queued["a"] = true)


# Words. pos is on the baseline; al is 0 left, 1 middle, 2 right.
func tx(t: String, pos: Vector2, size: float, c := INK, al := 0, font: Font = null, line := 0.0, lc := DARK) -> float:
	var f := font if font else tf
	var px := maxi(int(round(size * S * zs)), 6)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var o := P(pos)
	o.x -= w * al * 0.5
	if line > 0.0:
		var lw := maxi(int(round(line * 2.0 * S * zs)), 1)
		draw_string_outline(f, o + Vector2(0, line * 0.55 * S), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, lw, col(lc))
		draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, lw, col(lc))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col(c))
	return w / (S * zs)


func tw(t: String, size: float, font: Font = null) -> float:
	return (font if font else tf).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * size / 64.0


# Words that must fit a width: shrinks a little if needed.
func fit(t: String, pos: Vector2, size: float, w: float, c := INK, al := 0, font: Font = null, line := 0.0) -> float:
	var n := tw(t, size, font)
	return tx(t, pos, size * minf(1.0, w / maxf(n, 1.0)), c, al, font, line)


# The same, with the lines made about as long as each other.
func even(t: String, size: float, w: float, font: Font = null) -> Array:
	var best := lines_of(t, size, w, font)
	var n := best.size()
	while n > 1 and w > 60.0:
		w -= 8.0
		var l := lines_of(t, size, w, font)
		if l.size() > n: break
		best = l
	return best


func lines_of(t: String, size: float, w: float, font: Font = null) -> Array:
	var key := "%s|%.1f|%.0f|%d" % [t, size, w, 1 if font == bf else 0]
	if wraps.has(key): return wraps[key]
	if wraps.size() > 400: wraps.clear()
	var out := []
	var line := ""
	for word in t.split(" ", false):
		var more: String = word if line == "" else line + " " + word
		if line != "" and tw(more, size, font) > w:
			out.append(line)
			line = word
		else:
			line = more
	if line != "": out.append(line)
	wraps[key] = out
	return out


func bar(r: Rect2, v: float, c: Color) -> void:
	np("bar", r)
	var g := 2.2
	var iw := r.size.x - g * 2.0
	var ih := r.size.y - g * 2.0
	v = clampf(v, 0.0, 1.0)
	if v > 0.004:
		var fw := maxf(iw * v, ih)
		np("fill", Rect2(r.position + Vector2(g, g), Vector2(fw, ih)), c)
		if fw > 12.0:
			np("shine", Rect2(r.position + Vector2(g + 3.0, g + 1.2), Vector2(fw - 6.0, ih * 0.26)))


func hp_col(v: float) -> Color:
	return Color("#6cc04a") if v > 0.5 else (Color("#f0b13a") if v > 0.22 else Color("#e8503a"))


func glide(id: String, v: float, rate := 10.0) -> float:
	bars[id] = lerpf(bars.get(id, v), v, 1.0 - exp(-dt * rate))
	return bars[id]


func scrim(a: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(W, H) * S), Color(0.16, 0.09, 0.05, a * A))


# ------------------------------------------------------------------ things you can press
func add_hot(id: String, r: Rect2, cb: Callable, o := {}) -> void:
	hot.append({"id": id, "r": r, "cb": cb, "o": o})


func down(id: String) -> float:
	return press.get(id, 0.0)


func over(id: String) -> bool:
	return not touch and hot_at(hover).get("id", "") == id


# The scale of a button while it is held.
func begin(id: String, c: Vector2) -> void:
	zc = c
	zs = 1.0 - 0.06 * down(id)


func end() -> void:
	zs = 1.0


func round_btn(id: String, n: String, c: Vector2, r: float, cb: Callable, label := "", grow := 6.0) -> void:
	begin(id, c)
	rnd(n, c, r, Color(1.08, 1.08, 1.08) if last_over == id else Color.WHITE)
	end()
	if label != "":
		tx(label, c + Vector2(0, r + 17), 14, CREAM, 1, tf, 2.0)
	add_hot(id, Rect2(c - Vector2.ONE * (r + grow), Vector2.ONE * (r + grow) * 2.0), cb)


# A wide button: style is a panel name, icon may be "".
func pill(id: String, style: String, r: Rect2, t: String, icon := "", size := 18.0, cb := Callable(), sel := false) -> void:
	begin(id, r.get_center())
	var light := style in ["row", "row_on", "panel_s"]
	np(style, r, Color(1.06, 1.06, 1.06) if last_over == id else Color.WHITE)
	if sel and not light: ring_glow(r)
	var iw := size * 1.25 if icon != "" else 0.0
	var avail := r.size.x - 22.0 - iw - (6.0 if icon != "" else 0.0)
	var nat := tw(t, size)
	var sz := size * minf(1.0, avail / maxf(nat, 1.0))
	var full := minf(nat, avail) + iw + (6.0 if icon != "" else 0.0)
	var x := r.get_center().x - full / 2.0
	var cy := r.get_center().y
	if icon != "":
		pic("i_" + icon, Vector2(x + iw / 2.0, cy), iw, RED if light else CREAM)
		x += iw + 6.0
	tx(t, Vector2(x, cy + sz * 0.34), sz, INK if light else CREAM, 0, tf, 0.0 if light else 1.6, DARK)
	end()
	if cb.is_valid(): add_hot(id, r, cb)


func ring_glow(r: Rect2) -> void:
	var a := 0.55 + 0.25 * sin(clock * 5.0)
	var g := r.grow(3.0)
	draw_style(g, 20.0, Color(1.0, 0.86, 0.45, a), 3.0)


func draw_style(r: Rect2, rad: float, c: Color, line := 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(rad * S * zs))
	sb.corner_detail = 10
	if line > 0.0:
		sb.draw_center = false
		sb.set_border_width_all(maxi(int(line * S), 1))
		sb.border_color = col(c)
	else:
		sb.bg_color = col(c)
	var a := P(r.position)
	draw_style_box(sb, Rect2(a, r.size * S * zs))


# ------------------------------------------------------------------ fingers, mouse and keys
func hot_at(p: Vector2) -> Dictionary:
	for i in range(hot.size() - 1, -1, -1):
		if hot[i].r.has_point(p): return hot[i]
	return {}


func point_down(idx: int, px: Vector2) -> void:
	if game.calm.spar != null and game.calm.spar.get("open", false):   # anywhere will do, and at once
		game.queued["a"] = true
		return
	var p := px / S
	var h := hot_at(p)
	if h.is_empty():
		if touch and idx >= 0 and world_open() and p.y > H * 0.45 and p.x < W * 0.5:
			stick_c = _stick_home() if p.distance_to(_stick_home()) < 75.0 else Vector2(clampf(p.x, 60, W), clampf(p.y, 60, H - 60))
			ptr[idx] = {"kind": "stick", "from": p, "t": Time.get_ticks_msec(), "far": 0.0, "home": p.distance_to(_stick_home()) < 75.0}
			point_move(idx, px)
			return
		ptr[idx] = {"kind": "bg", "from": p, "at": p, "moved": false}
		return
	ptr[idx] = {"kind": "btn", "id": h.id, "cb": h.cb, "from": p, "at": p, "o": h.o, "moved": false, "scroll0": 0.0}
	if h.o.has("slide"): _slide(h, p)
	if h.o.has("menu"): ptr[idx].scroll0 = h.o.menu.scroll


func _slide(h: Dictionary, p: Vector2) -> void:
	var r: Rect2 = h.o.slide
	h.cb.call(clampi(int(round((p.x - r.position.x) / r.size.x * 10.0)), 0, 10))


func point_move(idx: int, px: Vector2) -> void:
	var p := px / S
	if idx < 0:
		if hover.distance_to(p) > 0.5: hover_moved = true
		hover = p
	if not ptr.has(idx): return
	var q: Dictionary = ptr[idx]
	if q.kind == "stick":
		var v: Vector2 = (p - stick_c) / 46.0
		stick = v.limit_length(1.0)
		q.far = maxf(q.far, p.distance_to(q.from))
		_steer()
		return
	if q.kind == "bg" and game.photo.on:
		var was: Vector2 = q.at
		q.at = p
		photo_drag(idx, p - was)
	elif q.kind == "bg" and game.maker.on: game.maker.turn((p.x - q.at.x) * 0.014)
	q.at = p
	if q.o.has("slide") if q.has("o") else false:
		_slide({"o": q.o, "cb": q.cb}, p)
		return
	if p.distance_to(q.from) > 9.0:
		q.moved = true
	if q.has("o") and q.o.has("menu") and q.moved:
		q.o.menu.scroll = q.scroll0 - (p.y - q.from.y)
		q.o.menu.look = -2


func point_up(idx: int, px: Vector2) -> void:
	if not ptr.has(idx): return
	var q: Dictionary = ptr[idx]
	ptr.erase(idx)
	pinch = 0.0
	var p := px / S
	if q.kind == "stick":
		stick = Vector2.ZERO
		_steer()
		# a quick tap out on the grass still means "walk there"
		if not q.home and q.far < 9.0 and Time.get_ticks_msec() - q.t < 260: background_tap(px)
		return
	if q.kind == "btn":
		if q.o.has("slide"): return
		if q.o.has("menu") and q.moved: return
		if hot_at(p).get("id", "") == q.id:
			q.cb.call()
		return
	if q.moved and p.distance_to(q.from) > 24.0: return
	background_tap(px)


func background_tap(px: Vector2) -> void:
	if game.summary != null:
		game.queued["b"] = true
	elif game.mode == "forge" and game.menus.is_empty():
		game.queued["a"] = true
	elif reading() or game.ending != null or (game.mode == "title" and game.menus.is_empty()):
		game.queued["a"] = true
	elif not game.menus.is_empty():
		var m: Dictionary = game.menus[-1]
		if m.cancel and m.kind in ["list", "pause", "options", "map", "book", "rack"]: game.queued["b"] = true
	elif world_open():
		var c: Vector2i = game.w3d.screen_cell(main.to_stage(px))
		if game.walk_to(c.x, c.y):
			main.tap_mark(c, px)
			game.sfx("blip")


func wheel(d: float) -> void:
	if game.photo.on: game.photo.pull(1.0 + d * 0.09)
	elif not game.menus.is_empty():
		var m: Dictionary = game.menus[-1]
		if m.has("scroll"):
			m.scroll += d * 46.0
			m.look = -2


func _steer() -> void:
	game.steer = stick


func let_go() -> void:
	ptr.clear()
	stick = Vector2.ZERO
	for k in game.held: game.held[k] = false
	game.running = false
	game.steer = Vector2.ZERO


func reading() -> bool:
	return game.tb != null and not game.tb.ask


# True while you can walk around.
func world_open() -> bool:
	return game.mode == "world" and game.tb == null and game.menus.is_empty() and not game.busy and game.ending == null \
		and game.summary == null and game.fade <= 0.3 and not game.night and not game.world.is_empty() and game.wipe <= 0.0


# ------------------------------------------------------------------ the text box
func tb_width() -> float:
	if wide and game.mode == "battle" and game.B != null and game.menus.is_empty() and game.card == null: return minf(battle_sheet().size.x - 16.0, 620.0)
	return minf(W - 24.0, 620.0)


func pages(body: String, _who: String) -> Array:
	var w := tb_width() - 44.0
	var lines := lines_of(body, 17.5, w, bf)
	var per := 3
	var out := []
	var i := 0
	while i < lines.size():
		out.append(" ".join(lines.slice(i, i + per)))
		i += per
	return out if not out.is_empty() else [body]


func draw_text_box() -> void:
	var tb = game.tb
	if tb == null or (tb.text == "" and tb.name == ""): return
	var w := tb_width()
	var fight: bool = game.mode == "battle" and game.B != null
	var lines := lines_of(tb.text, 17.5, w - 44.0, bf)
	var n := maxi(lines.size(), 1 if tb.ask else (2 if wide else 3))
	var h := 26.0 + n * 25.0 + (10.0 if tb.name != "" else 0.0)
	var r := Rect2((W - w) / 2.0, H - low - h, w, h)
	if fight:
		var b := battle_sheet()
		if wide:
			r = Rect2((W - w) / 2.0, H - low - h, w, h)
		else:
			r = Rect2(12, b.position.y + 42.0, W - 24.0, h)
		if not game.menus.is_empty() or (game.card != null and game.mode == "battle"):
			r.position.y = H - low - h
	tb_rect = r
	if fight and not wide and game.menus.is_empty() and game.card == null:
		var b := battle_sheet()
		var mid := (b.position.y + 32.0 + H - low - 44.0) / 2.0
		var big := lines_of(tb.text, 20.0, w - 44.0, bf)
		var ty := mid - big.size() * 14.0 + 21.0
		var n_left: int = tb.chars
		for l in big:
			if n_left <= 0: break
			var lw := tw(l, 20.0, bf)
			tx(l.substr(0, n_left), Vector2((W - lw) / 2.0, ty), 20.0, INK, 0, bf)
			n_left -= l.length() + 1
			ty += 28.0
		if tb.name != "": pill("", "red", Rect2((W - tw(tb.name, 16) - 34.0) / 2.0, mid - big.size() * 14.0 - 40.0, tw(tb.name, 16) + 34.0, 30), tb.name, "", 16)
		if tb.arrow: pic("i_down", Vector2(W / 2.0, mid + big.size() * 14.0 + 18.0 + 2.5 * sin(clock * 6.0)), 17, RED)
		return
	np("panel_s" if fight and game.menus.is_empty() and game.card == null else "panel", r)
	var y := r.position.y + 31.0 + (6.0 if tb.name != "" else 0.0)
	var left: int = tb.chars
	for l in lines:
		if left <= 0: break
		tx(l.substr(0, left), Vector2(r.position.x + 22, y), 17.5, INK, 0, bf)
		left -= l.length() + 1
		y += 25.0
	if tb.name != "":
		var nw := tw(tb.name, 16) + 34.0
		pill("", "red", Rect2(r.position.x + 14, r.position.y - 15, nw, 30), tb.name, "", 16)
	if tb.arrow:
		pic("i_down", r.end - Vector2(22, 18 - 2.5 * sin(clock * 6.0)), 17, RED)


# ------------------------------------------------------------------ menus
func pick(m: Dictionary, i: int) -> void:
	if not game.menus.is_empty() and is_same(game.menus[-1], m): m.pick = i


# ------------------------------------------------------------------ photo mode
var pinch := 0.0

func photo_drag(idx: int, by: Vector2) -> void:
	var on := []
	for i in ptr: if ptr[i].kind == "bg": on.append(ptr[i].at)
	if on.size() >= 2:
		var d: float = on[0].distance_to(on[1])
		if pinch > 0.0: game.photo.pull(clampf(pinch / maxf(d, 1.0), 0.8, 1.25))
		pinch = d
		return
	pinch = 0.0
	if on.size() == 1: game.photo.turn(Vector2(-by.x * 0.0085, by.y * 0.16))


func draw_photo() -> void:
	var F = game.photo
	draw_photo_frame(F)
	if F.snap: return
	var a: float = clampf((game.frame - game.menus[-1].born) / 14.0, 0.0, 1.0) if not F.leaving else 0.0
	bars.shot = lerpf(bars.get("shot", 0.0), a, 1.0 - exp(-dt * 14.0))
	A = bars.shot
	var rows: Array = F.rows()
	var step := minf((W - 28.0) / 6.0, 66.0) if not wide else 66.0
	var y := H - low - (150.0 if not wide else 52.0)
	var x0 := W / 2.0 - step * 2.5
	var shut := Vector2(W / 2.0, H - low - 56.0)
	if wide:
		x0 = W / 2.0 - step * 2.5 - 46.0
		shut = Vector2(x0 + step * 5.0 + 88.0, y + 4.0)
	var names := ["You", "Spirits", "Who", "Look", "Frame", "Film"]
	var pics := ["", "", "team", "eye", "frame", "film"]
	var cols := ["red", "red", "gold", "wind", "blue", "sky"]
	var back := Rect2(x0 - step * 0.5 - 6.0, y - 36.0, step * 6.0 + 12.0, 84.0)
	np("panel", back)
	add_hot("card_photo", back, func(): pass)
	for i in 6:
		var c := Vector2(x0 + step * i, y - 6.0)
		var ok: bool = F.usable(rows[i])
		var was := A
		if not ok: A *= 0.35
		begin("ph%d" % i, c)
		if i == 0: face("player", c, 47.0)
		elif i == 1 and not game.G.party.is_empty(): face(game.G.party[0].id, c, 47.0, false, game.tales.form(game.G.party[0]))
		else: disc(cols[i], pics[i] if pics[i] != "" else "paw", c, 20.0)
		end()
		fit(F.word(rows[i]) if ok else names[i], c + Vector2(0, 37), 12.5, step - 5.0, INK, 1)
		A = was
		if ok: add_hot("ph%d" % i, Rect2(c.x - step / 2.0, y - 34.0, step, 80.0), F.next.bind(rows[i]))
		if not touch and ok: keycap(str(i + 1), c + Vector2(17, -21))
	round_btn("shutter", "b_shutter", shut, 36 if not wide else 34, func(): game.queued["a"] = true)
	round_btn("phx", "b_close", Vector2(W - 36.0, top + 24.0), 21, func(): game.queued["b"] = true)
	if not touch:
		tx("Space", shut + Vector2(0, 52 if not wide else 50), 12, CREAM, 1, tf, 1.6)
		tx("Esc", Vector2(W - 36.0, top + 60.0), 12, CREAM, 1, tf, 1.6)
	var t: float = game.frame - game.menus[-1].born
	if F.n_taken == 0 and t < 420:
		A = bars.shot * clampf((420.0 - t) / 40.0, 0.0, 1.0)
		var say := "Drag to look round, pinch to zoom" if touch else "Drag or use the arrows to look round, scroll to zoom"
		var sz := minf(15.0, 15.0 * (W - 110.0) / tw(say, 15.0))
		tx(say, Vector2((W - 58.0) / 2.0 if not wide else W / 2.0, top + 30.0), sz, CREAM, 1, tf, 1.8)
	A = 1.0
	if F.flash > 0.0: draw_rect(Rect2(Vector2.ZERO, Vector2(W, H) * S), Color(1, 0.99, 0.95, F.flash * F.flash))


# The border of a print or a postcard. It is part of the picture.
func draw_photo_frame(F) -> void:
	var f: String = F.word("frame")
	if f == "No frame" or F.leaving: return
	var short := minf(W, H)
	var e := short * (0.045 if f == "Print" else 0.032)
	var foot := short * (0.17 if f == "Print" else 0.032)
	var paper := Color("#fffaf0")
	for r in [Rect2(0, 0, W, e), Rect2(0, H - foot, W, foot), Rect2(0, 0, e, H), Rect2(W - e, 0, e, H)]:
		draw_rect(Rect2(r.position * S, r.size * S), paper)
	var line := maxf(1.0, S)
	draw_rect(Rect2(Vector2(e, e) * S, Vector2(W - e * 2.0, H - e - foot) * S), Color(0.36, 0.23, 0.13, 0.30), false, line)
	if f == "Print":
		var sz := foot * 0.30
		fit(F.place(), Vector2(W / 2.0, H - foot * 0.42), sz, W - e * 2.0 - sz * 4.0, INK, 1)
		for sx in [-1, 1]: pic("i_knot", Vector2(W / 2.0 + sx * (minf(tw(F.place(), sz), W - e * 2.0 - sz * 4.0) / 2.0 + sz * 1.1), H - foot * 0.42 - sz * 0.33), sz * 1.1, RED)
		return
	var lw := short * 0.30
	var lh := lw * logo.get_height() / logo.get_width()
	draw_texture_rect(logo, Rect2(Vector2(e * 2.0, e * 1.8) * S, Vector2(lw, lh) * S), false)
	tx(F.place(), Vector2(W - e * 2.4, H - foot - short * 0.035), short * 0.044, CREAM, 2, tf, 2.4)


func draw_menus() -> void:
	if game.menus.is_empty():
		if game.card != null: draw_list(game.card, false)
		return
	var m: Dictionary = game.menus[-1]
	match m.kind:
		"battle": pass
		"title": draw_title_menu(m)
		"map": draw_map(m)
		"photo": draw_photo()
		"maker": draw_maker(m)
		"book": draw_book(m)
		"pair": draw_pair(m)
		"rack": draw_rack(m)
		"buttons":
			if game.card != null: draw_list(game.card, false)
			draw_buttons(m)
		_: draw_list(m, true)


# ------------------------------------------------------------------ the mirror
var lpics: Texture2D
const LOOKS := {"face": 0, "hair": 6, "outfit": 17, "wear": 21, "mark": 26}   # where each row's pictures start (wear and mark have a "nothing" before the first)

func draw_maker(m: Dictionary) -> void:
	var M = game.maker
	var e := 1.0 - pow(1.0 - _age(m), 3.0)
	if M.cheer: e = glide("maker", 0.0, 9.0)
	else: bars.maker = e
	var flat := wide and H < 440.0
	var pw := (minf(W * 0.53, 480.0) if flat else 384.0) if wide else W - 16.0
	var inner := pw - 28.0
	var rows: Array = M.rows()
	# how the choices stand: colours in one line if they fit, pictures six across
	var tall := 0.0
	var geo := []
	for k in rows:
		var n: int = Hero.ALL[k].size()
		var sw: bool = k in Hero.SWATCH
		var cols := n
		if sw: cols = n if inner / n >= 36.0 else int(ceil(n / 2.0))
		else: cols = maxi(n if inner / n >= 54.0 else 6, 6)
		var cw := minf(inner / cols, 48.0 if sw else 66.0)
		var ch := minf(cw, 40.0 if sw else (52.0 if flat else 60.0))
		M.per[k] = cols
		geo.append([cols, cw, ch, int(ceil(n / float(cols))), sw])
		tall += 23.0 + ch * geo[-1][3] + 4.0
	var h := 56.0 + (glide("makerh", tall, 14.0)) + 64.0
	var r := Rect2(W - pw - 14.0 + (1.0 - e) * (pw + 30.0), clampf((H - h) / 2.0, 10.0, 99.0), pw, h) if wide else Rect2(8.0, H - low + 6.0 - h + (1.0 - e) * (h + 30.0), pw, h)
	if wide: M.free = Rect2(0.02, 0.17, (W - pw - 14.0) / W - 0.04, 0.78)
	else: M.free = Rect2(0.03, (top + 62.0) / H, 0.94, (H - low - h - top - 62.0) / H)
	var foot: float = r.end.y
	if wide: M.free = Rect2(0.02, (top + 70.0) / H, (W - pw - 14.0) / W - 0.04, (H - top - 70.0 - 26.0) / H)
	# the words over your head
	var cx := (W - pw - 14.0) / 2.0 if wide else W / 2.0
	A = e
	var room := (W - pw - 40.0) if wide else W - 110.0
	fit("Who are you?" if M.first else "Your look", Vector2(cx, top + 25.0), 27, room, CREAM, 1, tf, 2.4)
	fit("You can change this any time from the menu." if M.first else "Changes show everywhere, fights and photos too.", Vector2(cx, top + 48.0), 13.5, room + (60.0 if not wide else 0.0), CREAM, 1, tf, 1.8)
	if not touch and wide:
		keycap("Q", Vector2(cx - 62.0, H - low - 4.0))
		keycap("E", Vector2(cx - 38.0, H - low - 4.0))
		tx("or drag to turn", Vector2(cx - 22.0, H - low), 13, CREAM, 0, tf, 1.6)
	if not M.first: round_btn("mkx", "b_back", Vector2(34.0, top + 22.0), 20, func(): m.act = "back")
	np("panel", r)
	add_hot("card_maker", r, func(): pass)
	# tabs
	var tabw := inner / 4.0
	for i in 4:
		var c := Vector2(r.position.x + 14.0 + tabw * (i + 0.5), r.position.y + 29.0)
		var on: bool = i == M.tab
		pill("mkt%d" % i, "red" if on else "row", Rect2(c - Vector2(tabw / 2.0 - 3.0, 18.0), Vector2(tabw - 6.0, 36.0)), M.TABS[i][0], "", 15.5, func(): _mk_tab(i), on and M.row == -1 and M.keyed)
	var y := r.position.y + 56.0
	for j in rows.size():
		var k: String = rows[j]
		var q: Array = geo[j]
		var here: bool = M.keyed and M.row == j
		if here: draw_style(Rect2(r.position.x + 8.0, y + 1.0, pw - 16.0, 21.0 + q[2] * q[3] + 3.0), 11.0, Color(1.0, 0.80, 0.36, 0.26 + 0.06 * sin(clock * 5.0)))
		var tw_ := tx(Hero.TITLES[k], Vector2(r.position.x + 18.0, y + 16.0), 13.5, SUB)
		tx(Hero.word(game.G.look, k), Vector2(r.position.x + 24.0 + tw_, y + 16.0), 14.5, INK)
		y += 23.0
		var all: Array = Hero.ALL[k]
		var x0: float = r.position.x + 14.0 + (inner - q[1] * q[0]) / 2.0 if not wide or q[1] * q[0] > inner - 20.0 else r.position.x + 14.0
		x0 = r.position.x + 14.0 + (inner - q[1] * q[0]) / 2.0
		for i in all.size():
			var c := Vector2(x0 + q[1] * (i % q[0] + 0.5), y + q[2] * (i / q[0] + 0.5))
			_mk_choice(k, i, c, q[1], q[2], q[4])
		y += q[2] * q[3] + 4.0
	# the two buttons
	var by := foot - 58.0
	var bw := (inner - 10.0) / 2.0
	var at_foot: bool = M.row == rows.size() and M.keyed
	pill("mks", "gold", Rect2(r.position.x + 14.0, by, bw, 46.0), "Surprise me", "star", 17, func(): m.act = "surprise", at_foot and M.btn == 0)
	pill("mkd", "red", Rect2(r.position.x + 24.0 + bw, by, bw, 46.0), "That's me!" if M.first else "Done", "check", 18, func(): m.act = "done", at_foot and M.btn == 1)
	A = 1.0


# A picture with round corners.
func _round_pic(t: Texture2D, r: Rect2, src: Rect2, rad: float) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var ts := t.get_size()
	var inn := r.grow(-rad)
	for q in 4:
		var c: Vector2 = [inn.end, Vector2(inn.position.x, inn.end.y), inn.position, Vector2(inn.end.x, inn.position.y)][q]
		for i in 6:
			var p := c + Vector2.from_angle((q + i / 5.0) * PI / 2.0) * rad
			pts.append(p)
			uvs.append((src.position + (p - r.position) / r.size * src.size) / ts)
	draw_colored_polygon(pts, col(Color.WHITE), uvs, t)


func _mk_tab(i: int) -> void:
	game.maker.keyed = false
	game.maker.go_tab(i)


func _mk_pick(k: String, i: int) -> void:
	game.maker.keyed = false
	game.maker.row = game.maker.rows().find(k)
	game.maker.pick(k, i)


func _mk_choice(k: String, i: int, c: Vector2, w: float, h: float, sw: bool) -> void:
	var id := "mk_%s%d" % [k, i]
	var v: Array = Hero.ALL[k][i]
	var on: bool = game.G.look[k] == v[0]
	var o := glide(id, 1.0 if on else 0.0, 16.0)
	begin(id, c)
	var lit := 0.6 if last_over == id else 0.0
	if sw:
		var d := minf(w, h) - 9.0 + o * 3.0
		if o > 0.02: draw_style(Rect2(c - Vector2.ONE * (d / 2.0 + 3.5), Vector2.ONE * (d + 7.0)), 40.0, Color("#e8a32c", o))
		draw_style(Rect2(c - Vector2.ONE * (d / 2.0 + 1.5), Vector2.ONE * (d + 3.0)), 40.0, Color("#fffaf0") if o > 0.3 else Color(0.36, 0.22, 0.12, 0.30))
		var a := Color(v[2])
		draw_style(Rect2(c - Vector2.ONE * d / 2.0, Vector2.ONE * d), 40.0, a.lightened(0.12 * lit))
		if k == "eyes":
			draw_style(Rect2(c - Vector2.ONE * d * 0.22, Vector2.ONE * d * 0.44), 40.0, Color("#1c1418"))
			draw_style(Rect2(c + Vector2(-d * 0.24, -d * 0.30), Vector2.ONE * d * 0.24), 40.0, Color(1, 1, 1, 0.95))
		elif k == "cloth":   # the trim, a stripe across the coat
			draw_style(Rect2(c + Vector2(-d * 0.13, -d * 0.44), Vector2(d * 0.26, d * 0.88)), 9.0, Color(v[3]))
			draw_style(Rect2(c + Vector2(-d * 0.05, -d * 0.44), Vector2(d * 0.10, d * 0.88)), 3.0, a.darkened(0.25))
		else: draw_style(Rect2(c + Vector2(-d * 0.27, -d * 0.36), Vector2(d * 0.30, d * 0.20)), 9.0, Color(1, 1, 1, 0.28))
	else:
		var box := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h)).grow(-2.5)
		if o > 0.02: draw_style(box.grow(2.0), 14.0, Color("#e8a32c", o))
		draw_style(box, 12.0, Color("#fff6e2").lerp(Color("#ffe9b8"), maxf(o, lit)) if o > 0.3 or lit > 0.0 else Color("#f3e4c6"))
		var p: int = LOOKS[k] + i
		if v[0] == "": pic("i_x", c, h * 0.36, Color(0.55, 0.40, 0.28, 0.6))
		else:
			var e := P(box.position)
			var sz := box.size * S * zs
			var top_ := (1.0 - sz.y / sz.x) * 0.5 if sz.y < sz.x else 0.0
			var cut := Rect2(p % 8 * 160.0, p / 8 * 160.0 + 160.0 * top_, 160.0, 160.0 * (1.0 - 2.0 * top_)).grow(-1.5)
			_round_pic(lpics, Rect2(e, sz).grow(-1.5 * S), cut, 10.0 * S * zs)
	end()
	add_hot(id, Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h)), _mk_pick.bind(k, i))


func _age(m: Dictionary) -> float:
	return clampf((game.frame - m.born) / 9.0, 0.0, 1.0)


func draw_buttons(m: Dictionary) -> void:
	var n: int = m.rows.size()
	var cols: int = m.cols
	var rows := int(ceil(n / float(cols)))
	var bh := 48.0
	var gap := 9.0
	var w := minf(tb_width(), 460.0)
	if cols == 1: w = 270.0
	var x0 := (W - w) / 2.0
	if cols == 1 and W > H and game.tb != null: x0 = tb_rect.end.x - w   # beside the people talking, not over them
	var bw := (w - gap * (cols - 1)) / cols
	var y0 := H - low - 80.0
	if game.tb != null: y0 = tb_rect.position.y - 14.0
	y0 -= rows * (bh + gap) - gap
	var e := 1.0 - pow(1.0 - _age(m), 3.0)
	A = e
	for i in n:
		var row: Dictionary = m.rows[i]
		var r := Rect2(x0 + (i % cols) * (bw + gap), y0 + (i / cols) * (bh + gap) + (1.0 - e) * 14.0, bw, bh)
		var on: bool = i == m.cur and (not touch or down("mb%d" % i) > 0.0)
		var t: String = row.t
		if row.has("price"):
			begin("mb%d" % i, r.get_center())
			np("row_on" if on else "row", r)
			tx("x" + t, Vector2(r.position.x + 16, r.get_center().y + 6), 18)
			coin(row.price, r.end.x - 14, r.get_center().y, 16)
			end()
			add_hot("mb%d" % i, r, pick.bind(m, i))
		else:
			pill("mb%d" % i, "row_on" if on else "row", r, t, row.get("i", ""), 18, pick.bind(m, i))
		hover_pick(m, i, "mb%d" % i)
	A = 1.0


func hover_pick(m: Dictionary, i: int, id: String) -> void:
	if hover_moved and last_over == id and m.cur != i:
		m.cur = i


func coin(v: int, right: float, cy: float, size := 16.0) -> float:
	var t := str(v)
	var w := tw(t, size)
	tx(t, Vector2(right, cy + size * 0.34), size, INK, 2)
	disc("gold", "coin", Vector2(right - w - size * 0.8, cy), size * 0.62)
	return w + size * 1.6


func row_height(row: Dictionary) -> float:
	if row.has("who"): return 62.0
	if row.has("sub"): return 66.0
	return 52.0


func draw_list(m: Dictionary, live: bool) -> void:
	var age := _age(m) if live else 1.0
	var e := 1.0 - pow(1.0 - age, 3.0)
	scrim(0.42 * e)
	A = e
	var pause: bool = m.kind == "pause"
	var w := minf(W - 24.0, 590.0 if m.get("cols", 1) == 3 else 440.0)
	var head := 62.0 if not pause else 128.0
	var total := 0.0
	var cols: int = m.get("cols", 1)
	for i in m.rows.size():
		if i % cols == 0: total += row_height(m.rows[i]) + 7.0
	var room: float = H - top - low - 24.0 - (120.0 if game.tb != null and not wide else 0.0)
	if wide and game.tb != null:   # keep the card clear of the question under it
		room = tb_rect.position.y - top - 28.0 - (62.0 if not live and not game.menus.is_empty() else 0.0)
	var h := minf(head + total + 12.0, room)
	var y := top + 14.0 if wide and game.tb != null else maxf(top + 14.0, (H - h) / 2.0 - (50.0 if game.tb != null else 0.0))
	var r := Rect2((W - w) / 2.0, y + (1.0 - e) * 26.0, w, h)
	if live: add_hot("card", r, func(): pass, {"menu": m})
	np("panel", r)
	fit(m.title, r.position + Vector2(22, 39), 23, w - (170.0 if m.mon else 90.0))
	if m.mon: coin(int(game.G.mon), r.end.x - 60, r.position.y + 32, 17)
	if live:
		if m.cancel:
			round_btn("close", "b_close", Vector2(r.end.x - 24, r.position.y + 22), 19, func(): game.queued["b"] = true)
	if pause: draw_pause_head(Rect2(r.position + Vector2(16, 58), Vector2(w - 32, 60)))
	# rows, fading where they slide under the edges
	var vy := r.position.y + head
	var vh := h - head - 12.0
	var spare := maxf(0.0, total - 7.0 - vh)
	if m.look != m.cur and m.look != -2:   # keep the chosen row in view
		var ry := 0.0
		for i in range(0, m.cur - m.cur % cols, cols): ry += row_height(m.rows[i]) + 7.0
		var rh := row_height(m.rows[m.cur]) if m.rows.size() > m.cur else 0.0
		var want := clampf(m.scroll, ry + rh - vh + 10.0, ry - 10.0) if rh + 20.0 < vh else ry
		m.scroll = lerpf(m.scroll, clampf(want, 0.0, spare), 1.0 - exp(-dt * 18.0))
	if m.look == -2 and (game.pressed.has("up") or game.pressed.has("down")): m.look = -1
	if ptr.is_empty(): m.scroll = lerpf(m.scroll, clampf(m.scroll, 0.0, spare), 1.0 - exp(-dt * 16.0))
	var ry: float = vy - m.scroll
	for i in m.rows.size():
		var row: Dictionary = m.rows[i]
		var rh := row_height(row)
		var see := minf((ry + rh - vy) / rh, (vy + vh - ry) / rh)
		if see > 0.35:
			A = e * clampf((see - 0.45) / 0.4, 0.0, 1.0)
			var cw := (w - 28 - 7.0 * (cols - 1)) / cols
			if pause and cols == 2 and i == m.rows.size() - 1 and i % 2 == 0: cw = w - 28.0
			draw_row(m, i, row, Rect2(r.position.x + 14 + (i % cols) * (cw + 7.0), ry, cw, rh), live)
		if i % cols == cols - 1: ry += rh + 7.0
	A = e
	if spare > 1.0:
		var bh := vh * vh / (vh + spare)
		draw_style(Rect2(r.end.x - 9, vy + (vh - bh) * clampf(m.scroll / spare, 0, 1), 3.5, bh), 2.0, Color(0.55, 0.38, 0.22, 0.45))
	A = 1.0


func draw_row(m: Dictionary, i: int, row: Dictionary, r: Rect2, live: bool) -> void:
	var id := "row%d" % i
	var on: bool = i == m.cur and live and (not touch or down(id) > 0.0)
	begin(id, r.get_center())
	np("row_on" if on else "row", r)
	var base := A
	if row.get("dim", false): A *= 0.55
	var cy := r.get_center().y
	var x := r.position.x + 12.0
	var right := r.end.x - 14.0
	if row.has("who"):
		face(row.who, Vector2(x + 22, cy), 54.0, row.get("dim", false), row.get("form", ""))
		x += 52.0
	elif row.has("face"):
		face(row.face, Vector2(x + 22, cy), 54.0, false, row.get("form", ""))
		x += 52.0
	elif row.has("item"):
		if "+" in row.item: sword(row.item, Vector2(x + 22, cy), 58)
		else: pic("t_" + row.item, Vector2(x + 22, cy), 50)
		x += 52.0
	elif row.has("i"):
		disc(row.get("c", "red"), row.i, Vector2(x + 17, cy), 17)
		x += 46.0
	if row.has("hp"):
		var lw := tx("Lv %d" % row.lv, Vector2(right, cy - 6), 14, SUB, 2)
		if row.has("right"): lw += 8.0 + tx(row.right, Vector2(right - lw - 8.0, cy - 6), 13, RED, 2)
		var nw := fit(row.t, Vector2(x, cy - 5), 17, right - x - lw - 26.0)
		if row.has("ring"): pic("i_" + game.ring_icon(row.ring), Vector2(x + nw + 13, cy - 11), 15, RING[row.ring])
		var v: float = float(row.hp) / maxf(row.max, 1)
		bar(Rect2(x, cy + 5, right - x - 58, 11), v, hp_col(v))
		tx("%d/%d" % [row.hp, row.max], Vector2(right, cy + 15.5), 13, SUB, 2)
	elif row.has("v"):
		tx(row.t, Vector2(x, cy + 6), 17)
		var sr := Rect2(x + 92, cy - 6, right - x - 92, 12)
		bar(sr, row.v / 10.0, Color("#ee8a3c"))
		var kx: float = sr.position.x + 8 + (sr.size.x - 16) * row.v / 10.0
		rnd("knob", Vector2(kx, cy), 11)
		end()
		A = base
		if live:
			add_hot(id, r, pick.bind(m, i), {"menu": m})
			add_hot("slide%d" % i, sr.grow_individual(10, 18, 10, 18), func(v):
				m.set = v
				pick(m, i), {"slide": sr})
			hover_pick(m, i, id)
		return
	else:
		var rw := 0.0
		if row.has("price"): rw = coin(row.price, right, cy - (8.0 if row.has("have") else 0.0), 16)
		if row.has("have"): tx("You have %d" % row.have, Vector2(right, cy + 18), 11.5, SUB, 2)
		if row.get("right", "") != "": rw = maxf(rw, tx(row.right, Vector2(right, cy + 5.5), 15, SUB, 2))
		if row.get("on", false):
			pic("i_check", Vector2(right - 9, cy), 20, Color("#4c9a34"))
			rw = maxf(rw, 24.0)
		if row.has("have"): rw = maxf(rw, 66.0)
		var tw_ := right - x - rw - 10.0
		if row.has("sub"):
			var ls := lines_of(row.sub, 12.5, tw_, bf)
			var y := cy - 4.0 if ls.size() == 1 else cy - 11.0
			var nw := fit(row.t, Vector2(x, y), 16.5, tw_, INK)
			if row.has("rare") and row.rare != "COMMON" and nw + 60 < tw_:
				tx(row.rare.capitalize(), Vector2(x + nw + 8, y), 11.5, RARE[row.rare])
			for k in mini(ls.size(), 2):
				tx(ls[k], Vector2(x, y + 17 + k * 15), 12.5, SUB, 0, bf)
		else:
			fit(row.t, Vector2(x, cy + 6), 17.5, tw_)
	A = base
	end()
	if live:
		add_hot(id, r, pick.bind(m, i), {"menu": m})
		hover_pick(m, i, id)


func draw_pause_head(r: Rect2) -> void:
	var G: Dictionary = game.G
	var x := r.position.x + 4
	var y := r.position.y
	for t in ["tsurugi", "hotaru", "kawase", "fuuga", "tenku"]:
		var c := {"tsurugi": "earth", "hotaru": "fire", "kawase": "water", "fuuga": "wind", "tenku": "sky"}
		var got: bool = G.flags.crests.has(t)
		var base := A
		if not got: A *= 0.25
		disc(c[t], "knot", Vector2(x + 13, y + 16), 13)
		A = base
		x += 31
	tx("Crests", Vector2(r.position.x + 4, y + 47), 12.5, SUB, 0, bf)
	var x2 := r.end.x - 4 - 5 * 27
	var k := 0
	for ring in game.D.rings:
		var base := A
		var got: bool = G.flags.shards.has(ring)
		if not got: A *= 0.25
		pic("t_shard", Vector2(x2 + 13 + k * 27, y + 16), 32, RING[ring].lerp(Color.WHITE, 0.35))
		A = base
		k += 1
	tx("Ring shards", Vector2(r.end.x - 4, y + 47), 12.5, SUB, 2, bf)


# ------------------------------------------------------------------ one spirit up close
const WAY := {"guard": ["shield", "blue", "Guardian"], "strike": ["sword", "red", "Wildfire"], "counter": ["counter", "sky", "Trickster"]}

# Where a spirit's tale stands: its title and the three ways it could grow. Gives back the height it took.
func tale_strip(s: Dictionary, x: float, y: float, w: float, verses := 0) -> float:
	var y0 := y
	var T = game.tales
	var t: Dictionary = T.of(s)
	var way: String = T.lead(t)
	var sum: int = t.c.guard + t.c.strike + t.c.counter
	pic("i_book", Vector2(x + 9, y + 10), 17, RED)
	var head: String = T.title(s) if t.form != "" else ("A tale begins" if t.ch > 0 else "Its tale")
	var pr: Array = T.progress(t)
	var note: String = "" if pr[1] == 0 else ("Chapter %d" % (t.ch + 1))
	var rw := tx(note, Vector2(x + w, y + 15), 12.5, SUB, 2, bf) if note != "" else 0.0
	fit(head, Vector2(x + 23, y + 16), 16, w - 32 - rw, T.COL[t.form] if t.form != "" else INK)
	y += 25.0
	var cw := (w - 16.0) / 3.0
	var top_: float = maxf(pr[1], maxf(t.c[way], 1.0))
	for i in 3:
		var k: String = T.KEYS[i]
		var cx := x + i * (cw + 8.0)
		var on: bool = k == way and sum > 0
		var base := A
		if not on: A *= 0.62
		disc(WAY[k][1], WAY[k][0], Vector2(cx + 9, y + 11), 9.5)
		fit(WAY[k][2], Vector2(cx + 22, y + 9), 12, cw - 22, INK)
		bar(Rect2(cx + 22, y + 13, cw - 22, 7), t.c[k] / top_, T.COL[T.PATH[k]])
		A = base
	y += 25.0
	if verses > 0:
		var vs: Array = t.verses.filter(func(v): return v != "")
		if vs.is_empty(): vs = ["Guard, Strike or Counter beside it, and its tale will begin."]
		for v in vs.slice(-verses):
			for l in lines_of(v, 13.5, w - 4, bf):
				if y - y0 > 160.0: break
				tx(l, Vector2(x + 2, y + 14), 13.5, SUB, 0, bf)
				y += 17.0
			y += 4.0
	return y - y0


# A page of a spirit's tale, shown while the camera is close on it.
func draw_tale() -> void:
	var c: Dictionary = game.tale_card
	var e := 1.0 - pow(1.0 - clampf((game.frame - c.born) / 16.0, 0.0, 1.0), 3.0)
	var tint: Color = game.tales.COL[c.form]
	var w := minf(W - 24.0, 480.0)
	var vl := lines_of(c.verse, 16.5, w - 52.0, bf) if c.verse != "" else []
	var fl := lines_of(c.foot, 14.0, w - 52.0, bf)
	var ways: bool = c.get("ways", false)
	var h := 92.0 + vl.size() * 22.0 + 12.0 + fl.size() * 18.0 + (44.0 if ways else 0.0) + 24.0
	A = e
	var y0: float = H - low - 12.0 - h
	if not wide: y0 = minf(y0, battle_sheet().position.y + maxf(10.0, (H - battle_sheet().position.y - h) / 2.0))
	var r := Rect2((W - w) / 2.0, y0 + (1.0 - e) * 30.0, w, h)
	np("panel", r)
	var m := r.get_center().x
	tx(game.nice(c.head), Vector2(m, r.position.y + 34), 14.5, SUB, 1, bf)
	fit(c.big, Vector2(m, r.position.y + 66), 29, w - 48, tint, 1)
	draw_rect(Rect2(P(Vector2(m - 60, r.position.y + 79)), Vector2(120, 2.5) * S), col(Color(tint, 0.5)))
	var y := r.position.y + 88.0
	for l in vl:
		tx(l, Vector2(m, y + 18), 16.5, INK, 1, bf)
		y += 22.0
	y += 12.0
	if ways:
		var cw := (w - 44.0) / 3.0
		for i in 3:
			var k: String = game.tales.KEYS[i]
			var cx := r.position.x + 22.0 + cw * (i + 0.5)
			var nw := minf(tw(WAY[k][2], 14.5), cw - 30.0)
			disc(WAY[k][1], WAY[k][0], Vector2(cx - nw / 2.0 - 1, y + 17), 12)
			fit(WAY[k][2], Vector2(cx - nw / 2.0 + 15, y + 22), 14.5, cw - 30.0, game.tales.COL[game.tales.PATH[k]])
		y += 44.0
	for l in fl:
		tx(l, Vector2(m, y + 13), 14.0, SUB, 1, bf)
		y += 18.0
	if game.frame - c.born > 24:
		pic("i_down", Vector2(m, r.end.y - 14 + 2.0 * sin(clock * 5.0)), 15, RED)
	A = 1.0
	hot.clear()
	add_hot("tale", Rect2(0, 0, W, H), func(): game.queued["a"] = true)


func draw_summary() -> void:
	var s: Dictionary = game.summary
	var sp: Dictionary = game.SP(s.id)
	scrim(0.5)
	var w := minf(W - 24.0, 700.0 if wide else 440.0)
	var grows: bool = game.tales.can(s)
	var room: float = H - top - low - 10.0
	var full: float = 338.0 if wide else 578.0 - 43.0 * (4 - s.moves.size())
	var pages := 0   # lines of its tale that fit
	if grows:
		pages = 2 if wide else 1
		if wide: full += 46.0 if game.tales.of(s).verses.size() > 1 else 10.0
		else: full += 74.0
		if not wide and room < full - 6.0:
			pages = 0
			full -= 34.0
	var h := minf(room, full)
	var about: bool = wide or room > full - 6.0   # a short screen keeps the facts and drops the prose
	var r := Rect2((W - w) / 2.0, top + (H - top - low - h) / 2.0, w, h)
	np("panel", r)
	var cw := (w - 54.0) / 2.0 if wide else w - 36.0
	var x := r.position.x + 18.0
	var y := r.position.y + 16.0
	draw_style(Rect2(x, y, 124, 124), 22, RING[sp.ring].lerp(Color.WHITE, 0.55))
	face(s.id, Vector2(x + 62, y + 62), 122, false, game.tales.form(s))
	var tx0 := x + 138.0
	fit(game.nice(s.get("nick", sp.name)), Vector2(tx0, y + 26), 24, cw - 170)
	disc(sp.ring, game.ring_icon(sp.ring), Vector2(tx0 + 11, y + 46), 11)
	tx((game.nice(sp.name) + ", " + sp.ring if s.has("nick") else sp.ring.capitalize()) + " spirit", Vector2(tx0 + 28, y + 51), 14, SUB, 0, bf)
	tx("Lv %d" % s.lv, Vector2(tx0, y + 78), 17)
	var a: int = game.exp_for(s.lv)
	var b: int = game.exp_for(s.lv + 1)
	bar(Rect2(tx0 + 52, y + 67, cw - 138 - 52, 11), (s.exp - a) / float(b - a), Color("#58a6e8"))
	tx("%d EXP to go" % maxi(b - s.exp, 0), Vector2(x + cw, y + 93), 11.5, SUB, 2, bf)
	var bl: int = game.bond_level(s)
	pic("i_heart", Vector2(tx0 + 9, y + 109), 18, RED)
	tx("Bond %d" % bl, Vector2(tx0 + 23, y + 115), 15)
	var steps: Array = game.BOND_STEPS
	var lo: int = 0 if bl == 0 else steps[bl - 1]
	var bf_: float = 1.0 if bl >= steps.size() else (int(s.get("bp", 0)) - lo) / float(steps[bl] - lo)
	bar(Rect2(tx0 + 82, y + 104, cw - 138 - 82, 11), bf_, Color("#ee7a4a"))
	y += 138.0
	var v: float = s.hp / float(game.max_hp(s))
	tx("HP", Vector2(x, y + 12), 14, SUB)
	bar(Rect2(x + 66, y + 1, cw - 134, 12), v, hp_col(v))
	tx("%d/%d" % [s.hp, game.max_hp(s)], Vector2(x + cw, y + 12), 14, INK, 2)
	y += 22.0
	for k in [["atk", "Attack", "#e8573a"], ["def", "Defence", "#3f86dc"], ["spd", "Speed", "#38ac8c"]]:
		var n: int = game.stat_of(s, k[0])
		tx(k[1], Vector2(x, y + 12), 14, SUB)
		bar(Rect2(x + 66, y + 1, cw - 134, 12), n / (30.0 + s.lv * 2.6), Color(k[2]))
		tx(str(n), Vector2(x + cw, y + 12), 14, INK, 2)
		y += 21.0
	if about and not (wide and grows):
		for l in lines_of(sp.about, 13.5, cw, bf):
			tx(l, Vector2(x, y + 16), 13.5, INK, 0, bf)
			y += 17.0
	if grows:
		y += 5.0
		y += 8.0 + tale_strip(s, x, y + 7.0, cw, pages)
	if wide:
		x += cw + 18.0
		y = r.position.y + 30.0
	else:
		y += 14.0
	tx("Techniques", Vector2(x, y + 14), 16)
	y += 22.0
	for id in s.moves:
		var mr: Dictionary = game.move_row(id)
		np("row", Rect2(x, y, cw, 38))
		disc(mr.ring, mr.i, Vector2(x + 20, y + 19), 12)
		fit(mr.t, Vector2(x + 40, y + 25), 16, cw - 130)
		tx(mr.right, Vector2(x + cw - 12, y + 24.5), 13, SUB, 2)
		y += 43.0
	var f: Dictionary = game.D.field[sp.ring]
	y += 4.0
	tx("On the road: " + f.about.to_lower().capitalize().to_lower(), Vector2(x, y + 13), 13.5, SUB, 0, bf)
	y += 18.0
	if sp.likes != "":
		pic("t_" + sp.likes, Vector2(x + 13, y + 12), 28)
		tx("Loves " + game.nice(game.D.items[sp.likes].name).to_lower(), Vector2(x + 32, y + 17), 13.5, SUB, 0, bf)
	var mk: String = game.masks.of(s.id)
	if mk != "":
		mask_pic(mk, Vector2(x + cw - 13, y + 11), 30, Color.WHITE if game.masks.has(mk) else Color(1, 1, 1, 0.6))
		tx(game.masks.ALL[mk].name if game.masks.has(mk) else "A gift at bond %d" % game.masks.TRUST, Vector2(x + cw - 33, y + 17), 13.5, SUB, 2, bf)
	hot.clear()
	round_btn("close", "b_close", Vector2(r.end.x - 24, r.position.y + 22), 19, func(): game.queued["b"] = true)


# ------------------------------------------------------------------ out in the world
func _stick_home() -> Vector2:
	return Vector2(75, H - low - 76)


func draw_hud() -> void:
	if game.world.is_empty() or game.night or game.ending != null: return
	var open := world_open()
	bars.hud = lerpf(bars.get("hud", 1.0), 1.0 if (open or game.goal.size() > 0) else 0.0, 1.0 - exp(-dt * 12.0))
	bars.guide = lerpf(bars.get("guide", 0.0), 1.0 if open else 0.0, 1.0 - exp(-dt * 8.0))
	if bars.guide > 0.02:
		A = bars.guide
		draw_guide()
		A = 1.0
	var a: float = bars.hud
	if a > 0.02:
		A = a
		var y := top + (1.0 - a) * -20.0
		var name_: String = game.nice(game.region)
		var ob: String = game.objective()
		var cw := clampf(maxf(tw(name_, 17), tw(ob, 13, bf)) + 76.0, 160.0, W - ((150.0 if not wide else 260.0) + (57.0 if not touch and not game.masks.owned().is_empty() else 0.0)))
		np("panel_s", Rect2(14, y, cw, 62))
		disc("red", "map", Vector2(40, y + 31), 18)
		if not game.calm.on: add_hot("map", Rect2(14, y, cw, 62), func(): if world_open(): game.queued["map"] = true)
		fit(name_, Vector2(66, y + 27), 17, cw - 64)
		fit(ob, Vector2(66, y + 47), 13, cw - 64, SUB, 0, bf)
		if game.G.get("party", []).size() > 0:
			var s: Dictionary = game.G.party[0]
			var r := Rect2(14, y + 74, 132, 38)
			np("panel_s", r)
			pic("i_paw", r.position + Vector2(20, 19), 19, RED)
			var nm: String = game.nice(game.name_of(s))
			fit("%s  Lv %d" % [nm, s.lv], r.position + Vector2(37, 17), 12.5, 88)
			var v: float = s.hp / float(game.max_hp(s))
			bar(Rect2(r.position + Vector2(36, 22), Vector2(84, 9)), glide("pal", v), hp_col(v))
			if not game.world.indoor: hour_dial(Vector2(174, y + 93))
		var bx := W - 38.0
		if not game.calm.on: round_btn("bag", "b_bag", Vector2(bx, y + 28), 23, func(): if world_open(): game.queued["bag"] = true)
		round_btn("menu", "b_menu", Vector2(bx - (0.0 if game.calm.on else 57.0), y + 28), 23, func(): if world_open(): game.queued["start"] = true)
		if not touch and not game.masks.owned().is_empty():
			mask_btn(Vector2(bx - 114, y + 28), 23)
			tx("F", Vector2(bx - 114, y + 66), 12, CREAM, 1, tf, 1.6)
		if not touch:
			if not game.calm.on: tx("B", Vector2(bx, y + 66), 12, CREAM, 1, tf, 1.6)
			tx("Esc", Vector2(bx - (0.0 if game.calm.on else 57.0), y + 66), 12, CREAM, 1, tf, 1.6)
			if not game.calm.on: keycap("M", Vector2(14 + cw - 2, y + 4))
		A = 1.0
	if mark != null:
		mark.t += dt
		if mark.t > 0.45: mark = null
		else:
			var k: float = mark.t / 0.45
			A = 1.0 - k * k
			pic("tap", main.from_stage(game.w3d.ground_screen(mark.cell)) / S, 34.0 + 22.0 * k)
	A = 1.0
	if not open: return
	var act: String = game.action_name()
	if touch:
		var c := _stick_home() if stick == Vector2.ZERO else stick_c
		A = 0.92 if stick != Vector2.ZERO else 0.75
		rnd("stick", c, 55)
		rnd("knob", c + stick * 34.0, 26)
		A = 1.0
		var tc := Vector2(W - 66, H - low - 80)
		round_btn("talk", "b_talk" if act != "" else "b_talk_off", tc, 38, func(): game.queued["a"] = true, act)
		if not game.masks.owned().is_empty(): mask_btn(tc + Vector2(-60, -56), 25)
		if game.G.party.size() > 0:
			round_btn("pal", "b_pal", tc + Vector2(-78, 22), 25, game.call_pal, game.nice(game.name_of(game.G.party[0])))
	elif act != "" and game.goal.is_empty() and not game.player.moving:
		var c: Vector2i = game.facing_cell()
		var at: Vector2 = main.from_stage(game.w3d.cell_screen(c.x, c.y)) / S
		var w := tw(act, 15) + 52.0
		var r := Rect2(clampf(at.x - w / 2.0, 8, W - w - 8), clampf(at.y + (16.0 if game.player.facing == "down" else -74.0), 90, H - 60), w, 32)
		np("panel_s", r)
		keycap("Z", r.position + Vector2(19, 16))
		tx(act, r.position + Vector2(35, 21.5), 15)
		add_hot("talk", r, func(): game.queued["a"] = true)


func on_ground(x: float, z: float, h := 0.03) -> Vector2:
	return main.from_stage(game.w3d.cam.unproject_position(Vector3(x, h, z))) / S


# The names on road signs, once you are near enough to read them.
func draw_guide() -> void:
	var w3 = game.w3d
	if w3.me == null or w3.built_for != game.world: return
	var me: Vector3 = w3.me.position
	var full := A
	for k in game.world.def.get("way", {}):
		var pp: PackedStringArray = k.split(",")
		var c := Vector2(int(pp[0]) + 0.5, int(pp[1]) + 0.5)
		var d := c.distance_to(Vector2(me.x, me.z))
		if d > 7.5 or game.facing_cell() == Vector2i(int(pp[0]), int(pp[1])): continue
		var wy: Array = game.world.def.way[k]
		var at := on_ground(c.x, c.y, 1.15)
		A = full * clampf((7.5 - d) / 1.5, 0.0, 1.0)
		var w := tw(wy[1], 13.5) + 40.0
		var left: bool = wy[0] == "left"
		var r := Rect2(clampf(at.x - w / 2.0, 6, W - w - 6), at.y - 24, w, 25)
		np("panel_s", r)
		pic("i_down", Vector2(r.position.x + 14 if left else r.end.x - 14, r.get_center().y), 13, RED, {"left": PI / 2, "right": -PI / 2, "up": PI, "down": 0.0}[wy[0]])
		tx(wy[1], Vector2(r.position.x + (27.0 if left else 12.0), r.position.y + 17.5), 13.5)
	A = full
	for n in game.world.npcs:      # someone is dreaming
		if not n.get("asleep", false) or n.hidden or n.get("stir", false) or not w3.people.has(n.id): continue
		var ac = w3.people[n.id]
		if absf(n.x + 0.5 - me.x) > 9.0 or absf(n.y + 0.5 - me.z) > 9.0: continue
		var z0 := on_ground(ac.position.x, ac.position.z, ac.tall + 0.05)
		for i in 3:
			var k := fmod(clock * 0.42 + i / 3.0, 1.0)
			A = full * sin(k * PI)
			tx("z", z0 + Vector2(8.0 + 16.0 * k + 3.0 * sin(k * 9.0), -34.0 * k), 13.0 + 9.0 * k, CREAM, 1, tf, 2.0, Color("#5a4a9a"))
	A = full


func keycap(k: String, c: Vector2) -> void:
	var w := maxf(20.0, tw(k, 12) + 12.0)
	np("key", Rect2(c - Vector2(w / 2.0, 10), Vector2(w, 19)))
	tx(k, c + Vector2(0, 4), 12, INK, 1)


# ------------------------------------------------------------------ the map
var maps := {}

# The big card both the map and the book sit on. Returns the space inside.
func _card(m: Dictionary, w: float, h: float) -> Rect2:
	var e := 1.0 - pow(1.0 - _age(m), 3.0)
	scrim(0.5 * e)
	A = e
	var r := Rect2((W - w) / 2.0, top + (H - top - low - h) / 2.0 + (1.0 - e) * 26.0, w, h)
	add_hot("card", r, func(): pass, {"menu": m})
	np("panel", r)
	fit(m.title, r.position + Vector2(22, 38), 23, w - 90.0)
	round_btn("close", "b_close", Vector2(r.end.x - 24, r.position.y + 22), 19, func(): game.queued["b"] = true)
	return Rect2(r.position + Vector2(16, 54), r.size - Vector2(32, 70))


func draw_map(m: Dictionary) -> void:
	var G = game.guide
	var n: int = m.lands.size()
	var id: String = m.lands[m.cur]
	var D_: Dictionary = game.D.areas[id]
	var r := _card(m, minf(W - 24.0, 640.0 if wide else 440.0), H - top - low - 8.0)
	# the list of lands: a column beside the picture, or three across under it
	var lw := 196.0 if wide else r.size.x
	var cols := 1 if wide else 3
	var rh := minf(40.0, (r.size.y - 6.0 * (n - 1)) / n) if wide else 38.0
	var lh := ceilf(n / float(cols)) * (rh + 6.0) - 6.0
	var lx := r.end.x - lw if wide else r.position.x
	var ly := r.position.y if wide else r.end.y - lh
	var qn: Dictionary = G.quest()
	var goal_land: String = qn.get("area", "").trim_suffix("_dojo")
	var known := {goal_land: true}   # road signs name the lands next door
	for a in m.lands:
		if game.been(a):
			for ex in G.exits(a): known[ex[1]] = true
	for i in n:
		var a: String = m.lands[i]
		var cw := (lw - 6.0 * (cols - 1)) / cols
		var b := Rect2(lx + (i % cols) * (cw + 6.0), ly + (i / cols) * (rh + 6.0), cw, rh)
		var been: bool = game.been(a)
		var bid := "land%d" % i
		begin(bid, b.get_center())
		np("row_on" if i == m.cur else "row", b)
		var hollow: bool = a in G.HOLLOWS or a in G.SECRETS
		var ix := b.position.x + (24.0 if hollow and wide else 14.0)
		if wide: pic("i_paw" if hollow else "i_map", Vector2(ix + 3, b.get_center().y), 15, RED if been else SUB)
		var tx_ := ix + 15.0 if wide else b.position.x + 9.0
		var mk := 0.0
		if game.G.flags.crests.has(a):
			pic("i_check", Vector2(b.end.x - 14, b.get_center().y), 14, Color("#4c9a34"))
			mk = 16.0
		elif a == goal_land:
			pic("i_star", Vector2(b.end.x - 14, b.get_center().y), 15, Color("#e08a1c"))
			mk = 16.0
		fit(G.land_name(a) if been or known.has(a) else "Not found yet", Vector2(tx_, b.get_center().y + 5), 14.5 if wide else 13.0, b.end.x - tx_ - 8 - mk, INK if been else SUB)
		end()
		add_hot(bid, b, pick.bind(m, i))
	# the land itself, seen from above
	var pr := Rect2(r.position, Vector2(r.size.x - lw - 14.0, r.size.y)) if wide else Rect2(r.position, Vector2(r.size.x, r.size.y - lh - 12.0))
	draw_style(pr, 14, Color("#d9c49c"))
	if not game.been(id):
		pic("i_map", pr.get_center() - Vector2(0, 14), 60, Color(0.45, 0.3, 0.18, 0.35))
		tx("You haven't been here yet", pr.get_center() + Vector2(0, 38), 15, SUB, 1)
		A = 1.0
		return
	if not maps.has(id): maps[id] = load("res://art/map_%s.webp" % id)
	var t: Texture2D = maps[id]
	if t == null: return
	var ts := t.get_size()
	var k := minf((pr.size.x - 10.0) / ts.x, (pr.size.y - 10.0) / ts.y)
	var box := Rect2(pr.get_center() - ts * k / 2.0, ts * k)
	draw_texture_rect(t, Rect2(box.position * S, box.size * S), false, col(Color.WHITE))
	draw_style(box, 3, Color(0.42, 0.26, 0.14, 0.9), 2.5)
	var gw: float = D_.w
	var gh: float = D_.h
	var spot := func(x: float, y: float) -> Vector2: return box.position + Vector2((x + 0.5) / gw * box.size.x, (y + 0.5) / gh * box.size.y)
	var fs := clampf(box.size.x / 24.0, 9.5, 13.0)
	# named places: roads out, and what each door is
	var done := {}
	for e in G.exits(id):
		var to: String = e[1]
		var nm: String = G.land_name(to)
		if to.ends_with("_dojo"): nm = "Dojo"
		elif to.ends_with("_onsen"): nm = "Onsen"
		elif to.ends_with("_shop"): nm = "Shop"
		elif to.ends_with("_home"): continue
		if done.has(to): continue
		done[to] = true
		_tag(nm, spot.call(e[0].x, e[0].y) + Vector2(0, -fs * 1.3 if game.D.areas[to].indoor else 0.0), fs, box, Color("#7a3b22") if game.D.areas[to].indoor else Color("#2f5fb8"))
	if qn.has("area"):
		var gc: Array = []
		if qn.area == id: gc = qn.cells
		else:   # the way out toward it
			var hop: String = G.toward(id, qn.area)
			for e in G.exits(id):
				if e[1] == hop: gc.append(e[0])
		if not gc.is_empty():
			var c: Vector2i = gc[gc.size() / 2]
			disc("gold", "star", spot.call(c.x, c.y) + Vector2(0, -17.0 - 3.0 * absf(sin(clock * 3.0))), 10)
	if id == game.world.area:
		var c: Vector2 = spot.call(game.player.x + game.player.get("ox", 0) / 16.0, game.player.y + game.player.get("oy", 0) / 16.0)
		draw_style(Rect2(c - Vector2.ONE * 14, Vector2.ONE * 28), 14, Color(1, 1, 1, 0.55 + 0.35 * sin(clock * 5.0)))
		disc("blue", "sword", c, 11)
	A = 1.0


func _tag(t: String, c: Vector2, size: float, box: Rect2, bg: Color) -> void:
	var w := tw(t, size) + 12.0
	var h := size + 7.0
	var r := Rect2(clampf(c.x - w / 2.0, box.position.x + 3, box.end.x - w - 3), clampf(c.y - h / 2.0, box.position.y + 3, box.end.y - h - 3), w, h)
	bg.a = 0.9
	draw_style(r, 6, bg)
	tx(t, Vector2(r.position.x + 6, r.position.y + h / 2.0 + size * 0.35), size, CREAM)


# ------------------------------------------------------------------ the spirit book
func _lived(s: Dictionary) -> int:
	var c: Dictionary = game.tales.of(s).c
	return c.guard + c.strike + c.counter


func draw_book(m: Dictionary) -> void:
	var G = game.guide
	var ids: Array = m.items
	var F: Dictionary = game.G.flags
	var r := _card(m, minf(W - 24.0, 700.0 if wide else 440.0), minf(H - top - low - 8.0, 470.0 if wide else 660.0))
	var hid: int = game.tracks.count()
	var tally: String = "%d of %d befriended" % [F.friends.size(), ids.size()]
	if hid > 0 or F.get("track_tip", false): tally = "%d of %d friends, %d of 7 hidden" % [F.friends.size(), ids.size(), hid]
	tx(tally, Vector2(r.end.x - 30, r.position.y - 17), 13.5 * minf(1.0, (r.size.x - 162.0) / maxf(tw(tally, 13.5, bf), 1.0)), SUB, 2, bf)
	var cols: int = m.cols
	var gw := 292.0 if wide else r.size.x
	var cw := (gw - 7.0 * (cols - 1)) / cols
	var rows := ceilf(ids.size() / float(cols))
	var ch := minf(cw, (r.size.y - 7.0 * (rows - 1)) / rows) if wide else minf(cw, 70.0)
	for i in ids.size():
		var id: String = ids[i]
		var b := Rect2(r.position + Vector2((i % cols) * (cw + 7.0), (i / cols) * (ch + 7.0)), Vector2(cw, ch))
		var bid := "sp%d" % i
		begin(bid, b.get_center())
		var c := b.get_center()
		if F.seen.has(id):
			np("row_on" if i == m.cur else "row", b)
			face(id, c, minf(ch * 1.02, cw), false)
			if F.friends.has(id): pic("i_heart", Vector2(b.end.x - 11, b.position.y + 11), 14, RED)
		else:
			np("row_on" if i == m.cur else "row", b, Color(0.88, 0.84, 0.78))
			tx("?", c + Vector2(0, 11), 30, Color(0.62, 0.5, 0.38), 1)
		end()
		add_hot(bid, b, pick.bind(m, i))
		if hover_moved and last_over == bid: m.cur = i
	var id: String = ids[m.cur]
	var x := r.position.x + (gw + 20.0 if wide else 0.0)
	var y := r.position.y if wide else r.position.y + rows * (ch + 7.0) + 6.0
	var w := r.end.x - x
	if not F.seen.has(id):
		tx("A spirit you haven't met", Vector2(x + 4, y + 26), 18)
		for l in lines_of("Keep exploring. Wild spirits hide in the deep green grass, and stronger ones guard the side trails.", 14.5, w - 8, bf):
			y += 20.0
			tx(l, Vector2(x + 4, y + 30), 14.5, SUB, 0, bf)
		A = 1.0
		return
	var sp: Dictionary = game.SP(id)
	var fd := 104.0
	draw_style(Rect2(x, y, fd, fd), 20, RING[sp.ring].lerp(Color.WHITE, 0.55))
	var shape := ""
	for q in game.G.party + game.G.storage: if q.id == id and shape == "": shape = game.tales.form(q)
	face(id, Vector2(x + fd / 2, y + fd / 2), fd, false, shape)
	fit(game.nice(sp.name), Vector2(x + fd + 14, y + 26), 22, w - fd - 16)
	disc(sp.ring, game.ring_icon(sp.ring), Vector2(x + fd + 25, y + 46), 11)
	tx(sp.ring.capitalize() + " spirit", Vector2(x + fd + 42, y + 51), 14, SUB, 0, bf)
	var strong := []
	var weak := []
	for q in game.D.rings:
		if float(game.D.chart.get(q, {}).get(sp.ring, 1)) > 1.0: weak.append(q)
		if float(game.D.chart.get(sp.ring, {}).get(q, 1)) > 1.0: strong.append(q)
	var yy := y + 74.0
	for pr in [["Strong against", strong], ["Weak to", weak]]:
		var lx: float = x + fd + 14.0 + tx(pr[0], Vector2(x + fd + 14, yy + 5), 13, SUB, 0, bf) + 13.0
		if pr[1].is_empty(): tx("nothing", Vector2(lx - 6, yy + 5), 13, INK, 0, bf)
		for q in pr[1]:
			disc(q, game.ring_icon(q), Vector2(lx, yy), 9.5)
			lx += 6.0 + 9.0 + tx(q.capitalize(), Vector2(lx + 13, yy + 5), 13) + 14.0
		yy += 23.0
	y += fd + 8.0
	for l in lines_of(sp.about, 14.5, w - 4, bf):
		tx(l, Vector2(x + 2, y + 15), 14.5, INK, 0, bf)
		y += 19.0
	y += 7.0
	var fav: String = sp.get("likes", "")
	var facts := [["i_map", "Found in", G.homes(id)]]
	if G.homes(id) == "": facts = [["i_map", "Found in", "The heart of the Blight" if id == "magatsu" else ("It found you" if id == "kohaku" else ("A long night, ended" if id == "naobi" else "Kaito's side"))]]
	if fav != "" and F.friends.has(id): facts.append(["i_heart", "Loves", game.nice(game.D.items[fav].name)])
	if game.day.when(id) != "": facts.append(["hour%d" % game.day.OUT[id].find(game.day.OUT[id].max()), "Comes out", game.day.when(id)])
	facts.append(["i_paw", "On the road", game.D.field[sp.ring].about.to_lower()])
	if game.tracks.hint(id) != "": facts.append(["i_paw", "In hiding" if not game.tracks.found_kind(id) else "Hidden friend", game.tracks.hint(id)])
	var mk: String = game.masks.of(id)
	if mk != "" and F.friends.has(id):
		facts.append(["i_star", "Its gift", game.masks.ALL[mk].name + ("" if game.masks.has(mk) else ", at bond %d" % game.masks.TRUST)])
	for f in facts:
		pic(f[0], Vector2(x + 11, y + 11), 16, RED)
		var lw := tx(f[1], Vector2(x + 25, y + 16), 13.5, SUB, 0, bf)
		fit(f[2], Vector2(x + 33 + lw, y + 16), 14, w - lw - 36)
		y += 23.0
	var best = null   # the one of its kind that has lived the most with you
	for q in game.G.party + game.G.storage:
		if q.id == id and game.tales.can(q) and (best == null or _lived(q) > _lived(best)): best = q
	if best != null and r.end.y - y > 60.0: tale_strip(best, x, y + 6.0, w, 2 if r.end.y - y > 150.0 else (1 if r.end.y - y > 100.0 else 0))
	A = 1.0


# ------------------------------------------------------------------ battle
# You on the left, your spirit on the right, the fight open between you.
const SUBS := ["Hit the foe", "Halve the next hit", "When it eyes you"]

func col_w() -> float:
	return clampf(W * 0.25, 186.0, 238.0) if wide else (W - 36.0) / 2.0


func row_h() -> float:
	return 44.0 if wide else 50.0


# Slots in the taller column: your three stances or your spirit's techniques.
func slots() -> int:
	return maxi(3, game.B.party[game.B.me].moves.size() if game.B != null else 3)


# On a tall screen the choices sit on a sheet, and battle3d frames the fight above it.
# On a wide one this is just the open space at the bottom, between the two columns.
func battle_sheet() -> Rect2:
	if wide:
		return Rect2(24.0 + col_w(), H - 130.0 - low, W - 48.0 - col_w() * 2.0, 130.0 + low)
	var h := 42.0 + slots() * (row_h() + 6.0) + 58.0 + low
	return Rect2(0, H - h, W, h + 14.0)


func hp_card(r: Rect2, icon: String, icol: Color, n: String, hp: float, mx: int, key: String) -> void:
	np("panel_s", r)
	disc("blue" if icon == "sword" else "red", icon, r.position + Vector2(24, r.size.y / 2.0), 15)
	var v := hp / maxf(mx, 1.0)
	var hs := "%d/%d" % [ceili(hp), mx]
	var hw := tx(hs, Vector2(r.end.x - 12, r.position.y + 19.5), 12, SUB, 2)
	fit(n, r.position + Vector2(46, 20.5), 15.5, r.size.x - 62 - hw)
	bar(Rect2(r.position + Vector2(45, 27), Vector2(r.size.x - 57, 11)), v, hp_col(v))
	if game.B.get(key + "_blink", false) and int(game.frame / 3) % 2 == 0:
		draw_style(r, 9, Color(1, 0.4, 0.3, 0.35))


# One choice in a column: a coloured badge, its name, and what it does.
func choice(id: String, r: Rect2, dcol: String, icon: String, t: String, sub: String, on: bool, key: String, tag := 0, sky := 0) -> void:
	begin(id, r.get_center())
	np("row_on" if on or down(id) > 0.0 else "row", r)
	var cy := r.get_center().y
	disc(dcol, icon, Vector2(r.position.x + 22, cy), 14.5)
	var sc := SUB
	if sky != 0:   # the weather lifts it, or holds it down
		pic("hour5" if sky_last == "mist" else "hour4", Vector2(r.position.x + 32, cy + 11), 18)
		sc = Color("#3b7fb8") if sky > 0 else Color("#a5442f")
	var x := r.position.x + 43.0
	var right := r.end.x - 10.0
	if key != "" and not touch and wide:
		tx(key, Vector2(right, cy + 4.5), 12, SUB, 2)
		right -= 14.0
	fit(t, Vector2(x, cy - 1.5), 15.5, right - x)
	if tag == 0:
		fit(sub, Vector2(x, cy + 14), 11.5, right - x, sc, 0, bf)
	else:   # strong or weak against this foe
		var word := "Strong" if tag > 0 else "Weak"
		var w := tw(word, 11) + 23.0
		var c := Color("#4c9a34") if tag > 0 else Color("#a5442f")
		draw_style(Rect2(x - 1, cy + 3, w, 15.5), 7, c)
		pic("i_down", Vector2(x + 9, cy + 10.7), 9.5, CREAM, PI if tag > 0 else 0.0)
		tx(word, Vector2(x + 16.5, cy + 14.7), 11, CREAM)
		fit(sub, Vector2(x + w + 6, cy + 14), 11.5, right - x - w - 6, sc, 0, bf)
	end()


func draw_battle() -> void:
	var B = game.B
	if B == null: return
	var sh := battle_sheet()
	var intro := glide("bsheet", 1.0 if B.show_sam else 0.0, 9.0)
	var off := (1.0 - intro) * (sh.size.y + 60.0)
	if not wide:
		sh.position.y += off
		np("sheet", sh)
	var m = game.menus[-1] if not game.menus.is_empty() and game.menus[-1].kind == "battle" else null
	var me: Dictionary = B.party[B.me]
	var cw := col_w()
	var rh := row_h()
	# the foe
	var fo := glide("bfoe", 1.0 if B.hud_foe else 0.0, 11.0)
	if fo > 0.02:
		A = fo
		var fw := minf(300.0, W - 28.0)
		var fr := Rect2(14.0 if wide else (W - fw) / 2.0, top - (1.0 - fo) * 50.0, fw, 58)
		var sp: Dictionary = game.SP(B.enemy.id)
		np("panel_s", fr)
		disc(sp.ring, game.ring_icon(sp.ring), fr.position + Vector2(29, 29), 18)
		var lw := tx("Lv %d" % B.enemy.lv, Vector2(fr.end.x - 14, fr.position.y + 23.5), 13, SUB, 2)
		var nm: String = game.nice(sp.name)
		if B.blighted and not B.calm and not B.enemy.id in ["kurohebi", "magatsu"]: nm = "Blighted " + nm
		fit(nm, fr.position + Vector2(55, 25), 17.5, fw - 78 - lw)
		var v: float = B.foe_hp / float(game.max_hp(B.enemy))
		bar(Rect2(fr.position + Vector2(54, 33), Vector2(fw - 68, 13)), v, Color("#a05ad8") if B.blighted and not B.calm else hp_col(v))
		stages(B.foe_stage, fr.position + Vector2(6, 73))
		sky_mark(fr.end - Vector2(2, 2), 32.0, B.area)
		if B.team.size() > 1:
			for i in B.team.size():
				pic("i_paw", fr.position + Vector2(fw - 14 - (B.team.size() - 1 - i) * 17, 70), 14, CREAM if i >= B.foe_i else Color(0.3, 0.2, 0.15, 0.6))
		A = 1.0
	if intro < 0.02: return
	# you and your spirit: on a wide screen in the bottom corners, on a tall one over the sheet's edge
	var ar: Array
	if wide:
		ar = [Rect2(14, H - low - 48 + off, cw, 48), Rect2(W - 14 - cw, H - low - 48 + off, cw, 48)]
	else:
		ar = [Rect2(14, sh.position.y - 16, cw, 48), Rect2(22 + cw, sh.position.y - 16, cw, 48)]
	var show := glide("bcols", 1.0 if m != null else 0.0, 14.0)
	var n: int = me.moves.size()
	if m != null or show > 0.02:   # the two columns
		A = show
		var push := (1.0 - show) * 24.0
		var y0: float
		var hs := rh   # stances
		var hm := rh   # techniques
		var gap := 6.0
		if wide: y0 = ar[0].position.y - 8.0
		else:
			y0 = ar[0].end.y + 8.0
			var full_h := slots() * (rh + gap) - gap
			hs = minf((full_h - gap * 2.0) / 3.0, 64.0)
			hm = minf((full_h - gap * (n - 1)) / n, 64.0)
		var cur: int = m.cur if m != null else -1
		var row: int = m.row if m != null else -1
		var stance: int = m.stance if m != null else B.last_stance
		for i in 3:
			var id := "st%d" % i
			var r := Rect2(ar[0].position.x - (push if wide else 0.0), y0 - (3 - i) * (hs + gap) + gap if wide else y0 + i * (hs + gap), cw, hs)
			var sel: bool = stance == i
			choice(id, r, ["red", "blue", "gold"][i], ST[i][1], ST[i][2], SUBS[i], sel, "", 1 if i == 0 and game.blades.strong(B.enemy.id) else 0)
			if sel: pic("i_check", Vector2(r.end.x - 15, r.get_center().y), 15, Color("#c8761c"))
			if row == 0 and cur == i and not touch: focus_ring(r, 11)
			if m != null: add_hot(id, r.grow(gap / 2.0), func(): m.tap = ["stance", i])
		for i in n:
			var mid: String = me.moves[i]
			var d: Dictionary = game.move_row(mid)
			var id := "mv%d" % i
			if m != null and last_over == id and hover_moved and not (m.row == 1 and m.cur == i):
				m.row = 1
				m.cur = i
			var r := Rect2(ar[1].position.x + (push if wide else 0.0), y0 - (n - i) * (hm + gap) + gap if wide else y0 + i * (hm + gap), cw, hm)
			var tag := 0
			if int(game.D.moves[mid].power) > 0: tag = game.versus(d.ring, B.enemy.id)
			var sky := 0
			if int(game.D.moves[mid].power) > 0:
				var f: float = game.weather.force(d.ring, B.area)
				sky = 1 if f > 1.0 else (-1 if f < 1.0 else 0)
				if sky != 0: d.right = "Power %d" % roundi(int(game.D.moves[mid].power) * f)
			choice(id, r, d.ring, d.i, d.t, d.right, row == 1 and cur == i and not touch, str(i + 1), tag, sky)
			if row == 1 and cur == i and not touch: focus_ring(r, 11)
			if m != null: add_hot(id, r.grow(gap / 2.0), func(): m.tap = ["move", i])
		A = 1.0
	var near := glide("bnear", 1.0 if B.focus > 0.0 else 0.0, 12.0)   # the bars step aside for a tale
	A = 1.0 - near
	if near < 0.98: hp_card(ar[0], "sword", Color("#2f5fb8"), "You", B.sam_hp, game.sam_max(), "sam")
	var mo := glide("bme", 1.0 if B.hud_me else 0.0, 14.0)
	A = mo
	if mo > 0.02:
		hp_card(ar[1], "paw", RED, game.nice(game.name_of(me)), B.me_hp, game.max_hp(me), "me")
		if m == null or not wide: stages(B.me_stage, ar[1].position + Vector2(6, -6))
		else: stages(B.me_stage, ar[1].position + Vector2(-88, 30))
	A = 1.0
	if B.show_aim and m != null:
		var t: Rect2 = ar[0] if B.aim == "you" else ar[1]
		draw_style(t.grow(1.5), 11, Color(0.93, 0.26, 0.16, 0.6 + 0.3 * sin(clock * 7.0)), 2.2)
		disc("red", "excl", Vector2(t.end.x - 8, t.position.y + 2.0 * sin(clock * 7.0)), 11)
	if game.tb != null and m == null and wide: return
	A = 1.0 - near
	if near < 0.98: draw_bond(sh, B, m)
	A = 1.0
	if m == null: return
	# team, bag and run
	var sm := [["team", "b_team", "Team"], ["bag", "b_bag", "Bag"], ["run", "b_run", "Run"]]
	for i in 3:
		var c := Vector2(W - 36 - (2 - i) * 52, top + 86) if not wide else Vector2(W - 152 + i * 57, top + 24)
		if m.row == 3 and m.cur == i and not touch: focus_ring(Rect2(c - Vector2.ONE * 26, Vector2.ONE * 52), 26)
		round_btn("b3" + sm[i][0], sm[i][1], c, 21, func(): m.tap = [sm[i][0]], "", 4.0)
		if wide: tx(sm[i][2], c + Vector2(0, 37), 12, CREAM, 1, tf, 1.6)
	if m.note != "":
		var w := tw(m.note, 14.5) + 30.0
		var c := Vector2(14.0 + w / 2.0, top + (78.0 if wide else 86.0))
		draw_style(Rect2(c.x - w / 2.0, c.y - 13, w, 26), 13, Color(0.23, 0.13, 0.08, 0.78))
		tx(m.note, c + Vector2(0, 5), 14.5, CREAM, 1)


# The bond fills this bar. When it is full, the bar becomes the Kizuna Strike button.
func draw_bond(sh: Rect2, B, m) -> void:
	var w := minf(sh.size.x - 20.0, 340.0) if wide else W - 28.0
	var r := Rect2(W / 2.0 - w / 2.0, H - low - 44.0, w, 44.0)
	if not wide: r.position.y += sh.position.y - battle_sheet().position.y
	if B.bond >= 100 and m != null:
		if last_over == "kz" and hover_moved: m.row = 2; m.cur = 0
		var word: String = game.blades.strike_name()
		var own: bool = game.blades.mate() != ""
		pill("kz", "gold" if own else "red", r, word, "", 21, func(): m.tap = ["kizuna"], true)
		var hw := tw(word, 21) / 2.0
		for sx in [-1, 1]: pic("i_knot", r.get_center() + Vector2(sx * (hw + 26), 0), 24, CREAM if own else GOLD, clock * 0.8 * sx)
		return
	var b := Rect2(r.position + Vector2(0, 7), Vector2(w, 30))
	np("panel_s", b)
	pic("i_knot", b.position + Vector2(20, 15), 18, RED)
	var tl := tx("Bond", b.position + Vector2(34, 20.5), 15, RED)
	bar(Rect2(b.position + Vector2(44 + tl, 9), Vector2(w - 58 - tl, 12)), B.bond_show / 100.0, Color("#f08040") if B.bond_show < 100 else Color("#ffb84a"))


# Little words that float up over whoever they happened to.
func draw_pops() -> void:
	var B = game.B
	if B == null or not B.has("pops"): return
	var ar = main.arena
	var n := 0
	for p in B.pops:
		var t: float = (game.frame - p.start) / 60.0
		if t > 1.3: continue
		var who = {"foe": ar.foe, "me": ar.pal, "sam": ar.sam}.get(p.at, ar.sam)
		if who == null: continue
		var c: Vector2 = main.from_stage(ar.cam.unproject_position(who.position + Vector3(0, who.tall + 0.12, 0))) / S
		c.y -= 14.0 + 34.0 * (1.0 - pow(1.0 - t / 1.3, 2.0)) + 20.0 * (n % 3)
		n += 1
		A = clampf(t * 8.0, 0.0, 1.0) * clampf((1.3 - t) * 3.0, 0.0, 1.0)
		tx(p.t, Vector2(clampf(c.x, 60, W - 60), maxf(c.y, top + 100.0)), 19, p.c, 1, tf, 2.4)
	A = 1.0


# The name of a legend's own strike, across the screen
func draw_legend() -> void:
	var B = game.B
	if B == null or B.get("legend") == null or B.fx == null: return
	var t: float = (game.frame - B.fx.start) / 60.0
	A = clampf(t * 5.0, 0.0, 1.0) * clampf((1.5 - t) * 3.0, 0.0, 1.0)
	if A > 0.0:
		var y := H * (0.24 if wide else 0.22)
		var sz := 44.0 if wide else 33.0
		var w := minf(tw(B.legend.name, sz), W - 40.0)
		draw_style(Rect2(W / 2.0 - w / 2.0 - 40, y - sz * 0.92, w + 80, sz * 1.36), 14, Color(0.10, 0.05, 0.09, 0.55))
		fit(B.legend.name, Vector2(W / 2.0 + (1.0 - clampf(t * 3.0, 0.0, 1.0)) * 60.0, y), sz, W - 40.0, Color("#fff2c8"), 1, tf, 3.0)
	A = 1.0


# ------------------------------------------------------------------ paired blades
# How close you and a spirit are: hearts filled up to its bond, a mark where a blade needs it
func hearts(at: Vector2, have: int, need: int, size := 11.0) -> float:
	var n := maxi(5, need)
	for i in n: pic("i_heart", at + Vector2(i * (size + 2.0), 0), size, RED if i < have else (Color("#c9ae88") if i < need else Color(0.8, 0.7, 0.55, 0.45)))
	return n * (size + 2.0)


func draw_pair(m: Dictionary) -> void:
	var B = game.blades
	var r := _card(m, minf(W - 24.0, 720.0 if wide else 440.0), minf(H - top - low - 8.0, 470.0 if wide else 440.0 + 77.0 * ceilf(m.items.size() / float(m.cols))))
	coin(int(game.G.mon), r.end.x - 34, r.position.y - 22, 16)
	var ids: Array = m.items
	var cols: int = m.cols
	var gw := 316.0 if wide else r.size.x
	var cw := (gw - 7.0 * (cols - 1)) / cols
	var rows := ceilf(ids.size() / float(cols))
	var ch := minf(cw, (r.size.y - 7.0 * (rows - 1)) / rows) if wide else minf(cw, 70.0)
	for i in ids.size():
		var id: String = ids[i]
		var b := Rect2(r.position + Vector2((i % cols) * (cw + 7.0), (i / cols) * (ch + 7.0)), Vector2(cw, ch))
		var bid := "pr%d" % i
		var on: bool = id in m.sel
		begin(bid, b.get_center())
		np("row_on" if on else "row", b)
		var s = B.best(id)
		face(id, b.get_center() + Vector2(0, -3), minf(ch, cw) * 0.94, false, game.tales.form(s))
		var lv: int = B.bond(id)
		draw_style(Rect2(b.position.x + 4, b.end.y - 21, 23.0 + 7.5 * str(lv).length(), 17), 8.5, Color(1, 0.97, 0.9, 0.9))
		pic("i_heart", Vector2(b.position.x + 13, b.end.y - 12), 13, RED if lv > 0 else Color("#c9ae88"))
		tx(str(lv), Vector2(b.position.x + 21, b.end.y - 7.5), 12.5, INK)
		if on: disc("gold", "check", Vector2(b.end.x - 10, b.position.y + 10), 10)
		elif m.sel.size() > 0 and B.real(B.key(id, m.sel[0])):   # already made with the one you picked
			var k: String = B.key(id, m.sel[0])
			if B.forged(k): pic("i_sword", Vector2(b.end.x - 12, b.position.y + 12), 14, Color("#a03fa0"))
			elif B.legend(k) and B.missing(k).is_empty(): pic("i_star", Vector2(b.end.x - 12, b.position.y + 12), 15 + 1.5 * sin(clock * 4.0), Color("#e09020"))
		end()
		if m.row == 0 and m.cur == i and not touch: focus_ring(b, 12)
		add_hot(bid, b, pick.bind(m, i))
		if hover_moved and last_over == bid:
			m.cur = i
			m.row = 0
	var x := r.position.x + (gw + 22.0 if wide else 0.0)
	var y := r.position.y if wide else r.position.y + rows * (ch + 7.0) + 8.0
	var w := r.end.x - x
	var full: bool = m.sel.size() == 2
	var id: String = B.key(m.sel[0], m.sel[1]) if full else ""
	var real: bool = full and B.real(id)
	var known: bool = real and B.forged(id)
	var leg: bool = real and B.legend(id)
	# what comes out of the fire
	var sh := 132.0 if wide else 118.0
	var box := Rect2(x, y, w, sh)
	var g: Color = B.glow(id) if real else Color("#e8d6b4")
	draw_style(box, 18, Color("#3a2430").lerp(g, 0.16) if real else Color("#ead9b8"))
	if real:
		var cc := box.get_center() - Vector2(0, 4)
		for i in 3: draw_circle(P(cc), (62.0 - i * 16.0 + 3.0 * sin(clock * 2.0 + i)) * S, col(Color(g, 0.10 if known else 0.07)))
		sword(id, cc + Vector2(0, 2.0 * sin(clock * 1.6)), sh * 1.12, not known)
		if known: tx(B.name_of(id), Vector2(box.get_center().x, box.end.y - 10), 17, CREAM, 1, tf, 1.8)
		else: tx("A legend is waiting" if leg else "Nobody has seen this one", Vector2(box.get_center().x, box.end.y - 10), 14, Color(g).lerp(CREAM, 0.6), 1, bf)
	else:
		var word := "Pick two spirits" if m.sel.is_empty() else ("Now pick another" if m.sel.size() == 1 else "These two can't be forged")
		tx(word, box.get_center() + Vector2(0, 6), 17, SUB, 1)
	for i in 2:
		var fc := Vector2(box.position.x + 34 if i == 0 else box.end.x - 34, box.position.y + 36)
		if i < m.sel.size(): face(m.sel[i], fc, 54.0, false, game.tales.form(B.best(m.sel[i])))
		else: draw_style(Rect2(fc - Vector2(20, 20), Vector2(40, 40)), 20, Color(1, 1, 1, 0.35))
	y += sh + 10.0
	if m.sel.is_empty():
		for l in lines_of("Any two spirits who trust you make a sword that only they can make. It cuts with both their rings.", 14.5, w - 6, bf):
			tx(l, Vector2(x + 3, y + 13), 14.5, SUB, 0, bf)
			y += 19.5
	else:
		for sp in m.sel:
			var t: Array = B.TRAIT[sp]
			var ring: String = game.SP(sp).ring
			disc(ring, game.ring_icon(ring), Vector2(x + 11, y + 13), 10.5)
			fit(t[0], Vector2(x + 29, y + 11), 15, w - 100)
			hearts(Vector2(r.end.x - 60, y + 6), B.bond(sp), B.BOND_LEGEND if leg else B.BOND, 10.0)
			fit(t[1], Vector2(x + 29, y + 27), 13, w - 30, SUB, 0, bf)
			y += 36.0
	if leg and not known:
		for l in lines_of(B.LEGENDS[id].riddle, 14, w - 6, bf):
			tx(l, Vector2(x + 3, y + 13), 14, Color("#b0611a"), 0, bf)
			y += 18.0
		y += 3.0
	if not full:
		A = 1.0
		return
	var miss: Array = B.missing(id)
	var cost: int = B.price(id) if real else 0
	if real and miss.is_empty() and int(game.G.mon) < cost: miss = ["You need %d mon" % cost]
	var bh := 48.0
	var br := Rect2(x, r.end.y - bh, w, bh)
	var jolt: float = 5.0 * sin(clock * 50.0) if game.frame - m.nope < 16 else 0.0
	for q in miss.slice(0, 3):
		if y > br.position.y - 14.0: break
		pic("i_x", Vector2(x + 10 + jolt, y + 9), 12, RED)
		fit(q, Vector2(x + 24 + jolt, y + 14), 14, w - 26, Color("#a5442f"), 0, bf)
		y += 19.0
	if real:
		var ready: bool = miss.is_empty()
		if known:
			hearts_stars(Vector2(x + w - 62, y + 9), B.stars(id))
			tx("Temper", Vector2(x + 3, y + 14), 14, SUB, 0, bf)
		pill("forge", "red" if ready else "dim", br, ("Temper again   " if known else "Forge   ") + str(cost), "flame", 20, func(): m.go = "forge", ready)
		if m.row == 1 and not touch: focus_ring(br.grow(2), 20)
		if hover_moved and last_over == "forge": m.row = 1
	A = 1.0


# How well a blade was made: three blows, three stars
func hearts_stars(at: Vector2, n: int, size := 17.0, off := Color(0.75, 0.62, 0.45, 0.5)) -> void:
	for i in 3: pic("i_star", at + Vector2(i * (size + 4.0), 0), size, Color("#eda234") if i < n else off)


func draw_rack(m: Dictionary) -> void:
	var B = game.blades
	var r := _card(m, minf(W - 24.0, 720.0 if wide else 440.0), minf(H - top - low - 8.0, 470.0 if wide else 430.0 + 77.0 * minf(4.0, ceilf(m.items.size() / float(m.cols)))))
	tx("%d of %d forged" % [B.made().size(), B.PAIRS.size() + B.LEGENDS.size()], Vector2(r.end.x - 30, r.position.y - 17), 13.5, SUB, 2, bf)
	var ids: Array = m.items
	var cols: int = m.cols
	var gw := 316.0 if wide else r.size.x
	var cw := (gw - 7.0 * (cols - 1)) / cols
	var ch := minf(cw, 74.0)
	var see: float = r.size.y if wide else minf(4.0, ceilf(ids.size() / float(cols))) * (ch + 7.0) - 7.0
	var rows := int(ceilf(ids.size() / float(cols)))
	var spare := maxf(0.0, rows * (ch + 7.0) - 7.0 - see)
	if m.look != m.cur and m.look != -2:
		m.scroll = clampf(m.scroll, (m.cur / cols + 1) * (ch + 7.0) - 7.0 - see, (m.cur / cols) * (ch + 7.0))
	if m.look == -2 and not (game.held.values().filter(func(v): return v).is_empty()): m.look = -1
	if ptr.is_empty(): m.scroll = clampf(m.scroll, 0.0, spare)
	for i in ids.size():
		var id: String = ids[i]
		var by: float = r.position.y + (i / cols) * (ch + 7.0) - m.scroll
		if by < r.position.y - ch * 0.4 or by > r.position.y + see - ch * 0.6: continue
		var b := Rect2(Vector2(r.position.x + (i % cols) * (cw + 7.0), by), Vector2(cw, ch))
		var bid := "bl%d" % i
		begin(bid, b.get_center())
		np("row_on" if i == m.cur else "row", b, Color.WHITE if B.forged(id) else Color(0.90, 0.86, 0.80))
		sword(id, b.get_center(), ch * 1.12, not B.forged(id))
		if B.legend(id): pic("i_star", Vector2(b.end.x - 11, b.position.y + 11), 13, Color("#e09020"))
		if B.worn() == id: pic("i_check", Vector2(b.position.x + 12, b.position.y + 12), 14, Color("#4c9a34"))
		end()
		add_hot(bid, b, pick.bind(m, i), {"menu": m})
		if hover_moved and last_over == bid:
			m.cur = i
			m.look = i
	var id: String = ids[m.cur]
	var known: bool = B.forged(id)
	var leg: bool = B.legend(id)
	var x := r.position.x + (gw + 22.0 if wide else 0.0)
	var y := r.position.y if wide else r.position.y + see + 10.0
	var w := r.end.x - x
	var g: Color = B.glow(id)
	var sh := 128.0
	var box := Rect2(x, y, w, sh)
	draw_style(box, 18, Color("#3a2430").lerp(g, 0.16))
	for i in 3: draw_circle(P(box.get_center()), (64.0 - i * 16.0 + 3.0 * sin(clock * 2.0 + i)) * S, col(Color(g, 0.10)))
	sword(id, box.get_center() + Vector2(0, 2.0 * sin(clock * 1.6)), sh * 1.18, not known)
	if known: hearts_stars(Vector2(box.end.x - 62, box.position.y + 18), B.stars(id), 17.0, Color(1, 1, 1, 0.25))
	y += sh + 24.0
	fit(B.name_of(id) if known else "An unforged legend", Vector2(x + 2, y), 21, w - 4, INK)
	if known or not leg:
		for l in lines_of(B.verse(id), 14.5, w - 4, bf):
			y += 19.0
			tx(l, Vector2(x + 2, y), 14.5, SUB, 0, bf)
	else:
		for l in lines_of(B.LEGENDS[id].riddle, 14.5, w - 4, bf):
			y += 19.0
			tx(l, Vector2(x + 2, y), 14.5, Color("#b0611a"), 0, bf)
		y += 22.0
		tx("Work out which two spirits it means.", Vector2(x + 2, y), 13.5, SUB, 0, bf)
	if known:
		y += 14.0
		for sp in B.two(id):
			var t: Array = B.TRAIT[sp]
			face(sp, Vector2(x + 14, y + 14), 32)
			fit(t[0], Vector2(x + 36, y + 11), 15, w - 38)
			fit(t[1], Vector2(x + 36, y + 27), 13, w - 38, SUB, 0, bf)
			y += 36.0
		if leg:
			disc("gold", "sword", Vector2(x + 14, y + 14), 12)
			fit(B.LEGENDS[id].strike, Vector2(x + 36, y + 11), 15, w - 38, Color("#b0611a"))
			fit(B.LEGENDS[id].does, Vector2(x + 36, y + 27), 13, w - 38, SUB, 0, bf)
			y += 36.0
		tx("Strike x%.1f" % B.strike(id), Vector2(x + 2, y + 16), 15, INK)
	A = 1.0


# The ring that closes on the steel, and the new blade's name.
func draw_forge() -> void:
	var F = game.forge
	var ar = main.arena
	if F == null or not ar.fg.has("sword"): return
	var B = game.blades
	var g: Color = B.glow(F.id)
	var at: Vector2 = main.from_stage(ar.cam.unproject_position(Vector3(0.04, 0.68 + ar.fg.lift, 0.05))) / S
	var t: float = game.frame - F.start
	if F.phase in ["beat", "ring", "pour"]:   # three marks for three blows
		for i in 3:
			var c := Vector2(W / 2.0 + (i - 1) * 40.0, top + 30.0)
			disc("dim" if reg.has("d_dim") else "earth", "sword", c, 14)
			if i < F.grades.size(): disc(["earth", "wind", "gold"][F.grades[i]], ["x", "check", "star"][F.grades[i]], c, 15)
	if F.phase == "beat":
		var u: float = (game.frame - F.beat) / 64.0
		var big := 34.0
		var rad := big + maxf(0.0, 1.0 - u) * (170.0 if wide else 140.0)
		var near: float = absf(1.0 - u) * 64.0
		var c := GOLD if near <= 6.0 else (Color("#fff3d0") if near <= 13.0 else Color(1, 1, 1, 0.85))
		draw_arc(P(at), big * S, 0, TAU, 48, Color(0.15, 0.06, 0.04, 0.45), 9.0 * S, true)
		draw_arc(P(at), big * S, 0, TAU, 48, Color(1, 0.96, 0.84, 0.95), 4.0 * S, true)
		if u < 1.1:
			draw_arc(P(at), rad * S, 0, TAU, 64, Color(0.15, 0.06, 0.04, 0.4), 8.0 * S, true)
			draw_arc(P(at), rad * S, 0, TAU, 64, c, 4.6 * S, true)
		if touch: tx("Tap!", at + Vector2(0, 84), 21, CREAM, 1, tf, 2.4)
		else:
			keycap("Z", at + Vector2(0, 74))
			tx("or click", at + Vector2(0, 100), 13.5, CREAM, 1, tf, 1.8)
	elif F.phase == "ring":
		var q: int = F.grades[-1]
		A = clampf(t * 0.2, 0, 1) * clampf((48.0 - t) / 12.0, 0, 1)
		var pop := 1.0 + 0.5 * maxf(0.0, 1.0 - t / 8.0)
		tx(["Clang", "Good", "Perfect!"][q], at + Vector2(0, -58 - t * 0.3), 34.0 * pop, [Color("#e8d8c0"), Color("#c8f0a8"), Color("#ffe08a")][q], 1, tf, 3.0)
		if q > 0: draw_arc(P(at), (34.0 + t * 3.4) * S, 0, TAU, 64, col(Color(1.0, 0.9, 0.6, 0.7)), 4.0 * S, true)
		A = 1.0
	elif F.phase == "show":
		var e := smoothstep(0.0, 1.0, clampf((t - 22.0) / 16.0, 0.0, 1.0))
		var leg: bool = B.legend(F.id)
		var w := minf(W * 0.46, 430.0) if wide else W - 28.0
		var cx := W * 0.97 - w / 2.0 if wide else W / 2.0
		var words := even(B.verse(F.id), 17, w - 48, bf)
		var does := even(B.LEGENDS[F.id].strike + ": " + B.LEGENDS[F.id].does, 14.5, w - 48, bf) if leg else []
		var h := 176.0 + words.size() * 22.0 + does.size() * 20.0 + (8.0 if leg else 0.0)
		var y := (H - h) / 2.0 if wide else H - low - 46.0 - h
		y += (1.0 - e) * 26.0
		A = e
		np("panel", Rect2(cx - w / 2.0, y, w, h))
		if leg:
			var lw := tw("Legendary pair", 15) + 54.0
			pill("", "gold", Rect2(cx - lw / 2.0, y - 17, lw, 32), "Legendary pair", "star", 15)
		y += 50.0
		fit(B.name_of(F.id), Vector2(cx, y), 30, w - 44, INK, 1, tf)
		y += 8.0
		for l in words:
			y += 22.0
			tx(l, Vector2(cx, y), 17, Color("#8a5a3c"), 1, bf)
		y += 24.0
		var got := clampf((t - 40.0) / 12.0, 0.0, 1.0)
		hearts_stars(Vector2(cx - 27, y), F.grades.count(2) if got > 0.0 else 0, 23.0)
		y += 34.0
		for sp in B.two(F.id):
			var tr: Array = B.TRAIT[sp]
			var ring: String = game.SP(sp).ring
			var full: String = tr[0] + ": " + tr[1]
			disc(ring, game.ring_icon(ring), Vector2(cx - w / 2.0 + 34, y - 5), 10.5)
			fit(full, Vector2(cx - w / 2.0 + 52, y), 15.5, w - 76.0, INK, 0, bf)
			y += 26.0
		y += 4.0
		for l in does:
			tx(l, Vector2(cx, y), 14.5, Color("#c0452c"), 1, bf)
			y += 20.0
		A = clampf((t - 80.0) / 18.0, 0.0, 1.0) * (0.75 + 0.25 * sin(clock * 4.0))
		tx("Tap to go on" if touch else "Press Z to go on", Vector2(cx, (y + 32.0) if wide else (H - low - 16.0)), 14, CREAM, 1, tf, 1.8)
		A = 1.0


func focus_ring(r: Rect2, rad: float) -> void:
	draw_style(r, rad, Color(1.0, 0.72, 0.25), 2.6)


func stages(st: Dictionary, at: Vector2) -> void:
	var x := at.x
	for k in [["atk", "sword"], ["def", "shield"]]:
		var n: int = st[k[0]]
		if n == 0: continue
		draw_style(Rect2(x, at.y - 9, 38, 17), 8, Color("#d8562e") if n > 0 else Color("#4a6fb0"))
		pic("i_" + k[1], Vector2(x + 11, at.y - 0.5), 12)
		tx("%+d" % n, Vector2(x + 20, at.y + 4), 12, CREAM)
		x += 43


# ------------------------------------------------------------------ title, place names, endings
func draw_title() -> void:
	var lw := minf(W * 0.84, 430.0) if not wide else minf(W * 0.42, H * 0.80)
	var lh := lw * 560.0 / 1300.0
	var ly := top + (H * 0.085 if not wide else 14.0)
	var lx := (W - lw) / 2.0 if not wide else W * 0.06
	var bob := sin(clock * 1.2) * 2.0
	draw_texture_rect(logo, Rect2(Vector2(lx, ly + bob) * S, Vector2(lw, lh) * S), false, col(Color.WHITE))
	tx("Spirits of Komori", Vector2(lx + lw / 2.0, ly + bob + lh * 1.07), lw * 0.083, CREAM, 1, tf, lw * 0.0125)
	if game.menus.is_empty() and game.TITLE.items.is_empty():
		var t := "Tap to start" if touch else "Press any key or click"
		var w := tw(t, 21) + 70.0
		var c := Vector2(W / 2.0, H - low - 64.0) if not wide else Vector2(lx + lw / 2.0, H - 84.0)
		var k := 1.0 + 0.018 * sin(clock * 3.2)
		zc = c
		zs = k
		pill("", "red", Rect2(c.x - w / 2.0, c.y - 26, w, 52), t, "", 21)
		zs = 1.0
	tx("(c) 2026 Prisinisim", Vector2(W - 10, H - 8), 10.5, Color(1, 1, 1, 0.8), 2, bf, 1.0)


func draw_title_menu(m: Dictionary) -> void:
	var n: int = m.rows.size()
	var bw := minf(W - 80.0, 300.0)
	var cx := W / 2.0 if not wide else W * 0.06 + minf(W * 0.42, H * 0.80) / 2.0
	var e := 1.0 - pow(1.0 - _age(m), 3.0)
	A = e
	for i in n:
		var row: Dictionary = m.rows[i]
		var r := Rect2(cx - bw / 2.0, H - low - 30 - (n - i) * 60 + (1.0 - e) * (20 + 8 * i), bw, 50)
		var style: String = {"red": "red", "gold": "gold", "blue": "blue"}[row.c]
		if n == 2 and i == 0: style = "red"
		pill("mb%d" % i, style, r, row.t, row.i, 20, pick.bind(m, i), i == m.cur and not touch)
		hover_pick(m, i, "mb%d" % i)
	if game.TITLE.get("home", false) and touch:
		var hw := 196.0
		pill("home", "panel_s", Rect2(W / 2.0 - hw / 2.0 if not wide else W - hw - 14.0, top + 8.0, hw, 38), "Add to home screen", "star", 15, game.add_home)
	A = 1.0


var last_card := ""


# The practice bout: a ring closes on a circle between the two of you.
func draw_spar() -> void:
	var s = game.calm.spar
	if s == null: return
	var c: Vector2 = on_ground(game.calm.RING.x - 0.94, game.calm.RING.y, 0.62)
	var r0 := 40.0 if wide else 34.0
	for i in game.calm.SWINGS:
		var q := Vector2(c.x + (i - 2) * 21.0, c.y - r0 * 3.35)
		draw_circle(q * S, 7.0 * S, col(DARK))
		draw_circle(q * S, 5.0 * S, col(RED if i < s.n or (i == s.n and not s.get("open", false)) else CREAM))
	if s.get("open", false):
		var k := clampf(1.0 - s.t / float(s.long), 0.0, 1.0)
		var near: bool = absi(s.t - s.long) <= 13
		var inn := Color("#ffd257") if near else CREAM
		draw_arc(c * S, r0 * S, 0, TAU, 56, col(DARK), 10.0 * S, true)
		draw_arc(c * S, r0 * S, 0, TAU, 56, col(inn), 5.5 * S, true)
		var r := r0 * (1.0 + 2.1 * k)
		A = clampf(s.t / 10.0, 0.0, 1.0)
		draw_arc(c * S, r * S, 0, TAU, 72, col(DARK), 8.0 * S, true)
		draw_arc(c * S, r * S, 0, TAU, 72, col(RED), 4.5 * S, true)
		A = 1.0
		if near: tx("Now!", c + Vector2(0, 7), 21, CREAM, 1, tf, 3.0)
	elif game.frame - s.at < 44:
		var a: float = (game.frame - s.at) / 44.0
		A = 1.0 - a * a * a
		tx(s.word, c - Vector2(0, 26.0 + 26.0 * a), 31.0, Color("#ffd257") if s.good else CREAM, 1, tf, 3.4)
	A = 1.0


func draw_popup() -> void:
	var since: int = game.frame - game.kept
	if since < 90 and game.mode == "world" and game.menus.is_empty() and game.tb == null:   # your place was kept
		A = clampf(since / 12.0, 0, 1) * clampf((90 - since) / 24.0, 0, 1)
		var sw := tw("Saved", 13.0) + 40.0
		var sr := Rect2((W - sw) / 2.0, top + (118.0 if H > W else 10.0), sw, 27)
		np("panel_s", sr)
		pic("i_check", Vector2(sr.position.x + 16, sr.get_center().y), 14, Color("#4c9a34"))
		tx("Saved", Vector2(sr.position.x + 27, sr.get_center().y + 4.5), 13.0, INK)
		A = 1.0
	var p = game.popup
	if p == null: return
	if game.frame > p.until or game.mode != "world":
		game.popup = null
		return
	var a := clampf((game.frame - p.start) / 18.0, 0, 1) * clampf((p.until - game.frame) / 24.0, 0, 1)
	A = a
	var y := H * 0.27 - (1.0 - a) * 8.0
	var t: String = game.nice(p.text)
	if p.get("plain", false):
		var pw := minf(tw(t, 16.0) + 34.0, W - 24.0)
		var pr := Rect2((W - pw) / 2.0, top + (124.0 if not wide else 78.0) - (1.0 - a) * 8.0, pw, 38)
		np("panel_s", pr)
		fit(t, Vector2(W / 2.0, pr.position.y + 25), 16.0, pw - 26.0, INK, 1)
		A = 1.0
		return
	var sz := minf(34.0, 34.0 * (W - 60) / maxf(tw(t, 34), 1.0))
	tx(t, Vector2(W / 2.0, y), sz, CREAM, 1, tf, 3.2)
	var hw := tw(t, sz) / 2.0
	for sx in [-1, 1]:
		if hw + 40 < W / 2.0: pic("i_knot", Vector2(W / 2.0 + sx * (hw + 22), y - sz * 0.32), 24, RED)
	A = 1.0


func draw_ending() -> void:
	if game.ending == null: return
	var a := glide("ending", 1.0, 4.0)
	A = a
	scrim(0.62)
	var c := Vector2(W / 2.0, H * 0.5)
	if game.ending == "credits":
		tx("The End", c + Vector2(0, -150), 46, GOLD, 1, tf, 3.5)
		var i := 0
		for r in game.D.rings:
			var pc := c + Vector2((i - 2) * 48, -105 + 5 * sin(clock * 2.0 + i))
			disc(r, game.ring_icon(r), pc, 19)
			i += 1
		tx("The five rings shine again", c + Vector2(0, -52), 19, CREAM, 1, tf, 2.0)
		var y := 0.0
		for l in ["Kizuna: Spirits of Komori", "A game by Prisinisim", "Story, art, music and code", "Prisinisim"]:
			tx(l, c + Vector2(0, y), 17 if y > 0 else 21, GOLD if y == 0 else CREAM, 1, tf, 1.8)
			y += 30.0
		tx("Thank you for playing", c + Vector2(0, 160), 20, GOLD, 1, tf, 2.0)
	else:
		pic("t_shard", c + Vector2(0, -96 + 5 * sin(clock * 2.0)), 130, Color(0.7, 0.88, 1.0))
		tx("Water Ring Shard", c + Vector2(0, 0), 27, Color("#bfe4ff"), 1, tf, 2.6)
		tx("1 of 5 found", c + Vector2(0, 28), 16, CREAM, 1, tf, 1.6)
		tx("Chapter 1 complete", c + Vector2(0, 92), 31, GOLD, 1, tf, 3.0)
		tx("The east road is open", c + Vector2(0, 122), 17, CREAM, 1, tf, 1.8)
	A = 1.0


# Bands of colour sweep across, then away.
func draw_wipe() -> void:
	var v: float = game.wipe
	if v <= 0.0: return
	var n := 7
	var bh := H / n
	var out: bool = game.mode == "battle"
	for i in n:
		var k := clampf(v * 1.6 - 0.6 * i / (n - 1), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		var w := (W + 60.0) * k
		var x := -30.0 if (i % 2 == 0) != out else W + 30.0 - w
		draw_rect(Rect2(Vector2(x, i * bh - 1) * S, Vector2(w, bh + 2) * S), RED if i % 2 == 0 else DARK)


# The card that stands in while the next place is being built.
func draw_veil() -> void:
	var v: float = main.veil
	if v <= 0.0: return
	A = v
	if game.wipe < 0.9: draw_rect(Rect2(Vector2.ZERO, Vector2(W, H) * S), Color(0.10, 0.06, 0.05, v))
	var c := Vector2(W / 2.0, H * 0.45)
	var name: String = main.veil_name if main.veil_name != "" else "Get ready!"
	tx(name.capitalize() if name == name.to_upper() else name, c, 30, CREAM, 1, tf, 3.0)
	tx(main.veil_note if main.veil_note != "" else "Loading...", c + Vector2(0, 34), 17, GOLD, 1, tf, 1.8)
	if not OS.has_feature("web"):
		for i in 8: draw_circle((c + Vector2(0, 86) + Vector2.from_angle(i * TAU / 8.0) * 20.0) * S, 4.0 * S, Color(CREAM, v * (0.2 + 0.8 * fposmod(i / 8.0 - clock, 1.0))))
	A = 1.0


# ------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	if game == null: return
	dt = minf(delta, 0.05)
	clock += dt
	layout()
	var held_now := {}
	for i in ptr:
		if ptr[i].kind == "btn" and not (ptr[i].o.has("menu") and ptr[i].moved): held_now[ptr[i].id] = true
	for id in held_now: press[id] = minf(1.0, press.get(id, 0.0) + dt * 14.0)
	for id in press.keys():
		if not held_now.has(id):
			press[id] -= dt * 8.0
			if press[id] <= 0.0: press.erase(id)
	if game.mode != "battle":
		bars.erase("bsheet"); bars.erase("bfoe"); bars.erase("bme")
	elif not bars.has("bsheet"):
		bars.bsheet = 0.0; bars.bfoe = 0.0; bars.bme = 0.0
	if game.ending == null: bars.ending = 0.0
	queue_redraw()


func _draw() -> void:
	if game == null: return
	last_over = hot_at(hover).get("id", "") if not touch else ""
	if last_over.begins_with("card"): last_over = ""
	hot = []
	A = 1.0
	zs = 1.0
	match game.mode:
		"world": draw_hud()
		"battle":
			draw_battle()
			draw_pops()
			draw_legend()
		"title": draw_title()
		"forge": draw_forge()
	draw_spar()
	draw_popup()
	if game.menus.is_empty() or game.menus[-1].kind != "buttons":
		draw_menus()
		draw_text_box()
	else:
		draw_text_box()
		draw_menus()
		if game.card != null: draw_text_box()
	if game.show_mon and game.mode == "world" and (game.menus.is_empty() or game.menus[-1].kind == "buttons") and game.card == null:
		var t := str(int(game.G.mon))
		var w := tw(t, 17) + 54
		np("panel_s", Rect2(W - 14 - w, top, w, 38))
		coin(int(game.G.mon), W - 28, top + 19, 17)
	if game.summary != null: draw_summary()
	if game.tale_card != null: draw_tale()
	if game.masks.card != null: draw_mask()
	draw_ending()
	if game.flash > 0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(W, H) * S), Color(1, 0.98, 0.92, minf(0.10 * game.flash, 0.6)))
	draw_wipe()
	if game.fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(W, H) * S), Color(0.10, 0.06, 0.05, game.fade))
	if game.calm.card_a > 0.0 and game.calm.card != "" or game.calm.card_a > 0.0 and last_card != "":
		if game.calm.card != "": last_card = game.calm.card
		A = game.calm.card_a
		var cs := minf(36.0, 36.0 * (W - 60) / maxf(tw(last_card, 36), 1.0))
		tx(last_card, Vector2(W / 2.0, H * 0.48), cs, CREAM, 1)
		pic("i_knot", Vector2(W / 2.0, H * 0.48 + 30.0), 26, RED)
		A = 1.0
	draw_veil()
	hover_moved = false
