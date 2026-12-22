# Kizuna - Spirit Samurai. (c) 2026 Prisinisim. All rights reserved.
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
const RARE := {"COMMON": Color("#8a6845"), "RARE": Color("#2f6fd0"), "LEGEND": Color("#d8782a")}
const ST := [["strike", "sword", "Strike"], ["guard", "shield", "Guard"], ["counter", "counter", "Counter"]]
const FACES := 256.0

var game = null
var main = null
var sheet: Texture2D
var logo: Texture2D
var faces: Texture2D
var face_at := {}
var reg := {}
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
func pic(n: String, c: Vector2, d: float, tint := Color.WHITE, spin := 0.0) -> void:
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
	rnd("d_" + (cname if reg.has("d_" + cname) else "red"), c, r)
	pic("i_" + icon, c, r * 1.25)


func face(id: String, c: Vector2, d: float, dim := false) -> void:
	if faces == null or not face_at.has(id):
		disc("blue" if id == "player" else "red", "sword" if id == "player" else "paw", c, d * 0.44)
		return
	var p: Array = face_at[id]
	var o := P(c)
	var s := d * S * zs
	draw_texture_rect_region(faces, Rect2(o - Vector2(s, s) / 2.0, Vector2(s, s)), Rect2(p[0] * FACES, p[1] * FACES, FACES, FACES),
		col(Color(0.55, 0.5, 0.5, 0.75) if dim else Color.WHITE))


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
	elif reading() or game.ending != null or (game.mode == "title" and game.menus.is_empty()):
		game.queued["a"] = true
	elif not game.menus.is_empty():
		var m: Dictionary = game.menus[-1]
		if m.cancel and m.kind in ["list", "pause", "options"]: game.queued["b"] = true
	elif world_open():
		var c: Vector2i = game.w3d.screen_cell(main.to_stage(px))
		if game.walk_to(c.x, c.y):
			main.tap_mark(c, px)
			game.sfx("blip")


func wheel(d: float) -> void:
	if not game.menus.is_empty():
		var m: Dictionary = game.menus[-1]
		if m.has("scroll"):
			m.scroll += d * 46.0
			m.look = -2


func _steer() -> void:
	var on := ""
	if stick.length() > 0.28:
		if absf(stick.x) > absf(stick.y) * (0.85 if game.held.get("left", false) or game.held.get("right", false) else 1.15):
			on = "right" if stick.x > 0 else "left"
		else:
			on = "down" if stick.y > 0 else "up"
	for d in ["up", "down", "left", "right"]:
		game.set_held(d, d == on)
	game.running = stick.length() > 0.86


func let_go() -> void:
	ptr.clear()
	stick = Vector2.ZERO
	for k in game.held: game.held[k] = false
	game.running = false


func reading() -> bool:
	return game.tb != null and not game.tb.ask


# True while you can walk around.
func world_open() -> bool:
	return game.mode == "world" and game.tb == null and game.menus.is_empty() and not game.busy and game.ending == null \
		and game.summary == null and game.fade <= 0.3 and not game.night and not game.world.is_empty() and game.wipe <= 0.0


# ------------------------------------------------------------------ the text box
func tb_width() -> float:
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
			r = Rect2(b.position.x + (b.size.x - w) / 2.0, b.position.y + (b.size.y - low - h) / 2.0 + 4.0, w, h)
		else:
			r = Rect2(12, b.position.y + 44.0, W - 24.0, h)
		if not game.menus.is_empty() or (game.card != null and game.mode == "battle"):
			r.position.y = H - low - h
	tb_rect = r
	if not fight or not game.menus.is_empty() or game.card != null: np("panel", r)
	elif not wide: np("panel_s", r)
	else: np("panel_s", r)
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


func draw_menus() -> void:
	if game.menus.is_empty():
		if game.card != null: draw_list(game.card, false)
		return
	var m: Dictionary = game.menus[-1]
	match m.kind:
		"battle": pass
		"title": draw_title_menu(m)
		"buttons":
			if game.card != null: draw_list(game.card, false)
			draw_buttons(m)
		_: draw_list(m, true)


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
	var w := minf(W - 24.0, 440.0)
	var head := 62.0 if not pause else 128.0
	var total := 0.0
	for row in m.rows: total += row_height(row) + 7.0
	var room := H - top - low - 24.0 - (120.0 if game.tb != null and not wide else 0.0)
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
		for i in m.cur: ry += row_height(m.rows[i]) + 7.0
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
			draw_row(m, i, row, Rect2(r.position.x + 14, ry, w - 28, rh), live)
		ry += rh + 7.0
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
		face(row.who, Vector2(x + 22, cy), 54.0, row.get("dim", false))
		x += 52.0
	elif row.has("item"):
		pic("t_" + row.item, Vector2(x + 22, cy), 50)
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
func draw_summary() -> void:
	var s: Dictionary = game.summary
	var sp: Dictionary = game.SP(s.id)
	scrim(0.5)
	var w := minf(W - 24.0, 700.0 if wide else 440.0)
	var h := minf(H - top - low - 10.0, 338.0 if wide else 578.0 - 43.0 * (4 - s.moves.size()))
	var r := Rect2((W - w) / 2.0, top + (H - top - low - h) / 2.0, w, h)
	np("panel", r)
	var cw := (w - 54.0) / 2.0 if wide else w - 36.0
	var x := r.position.x + 18.0
	var y := r.position.y + 16.0
	draw_style(Rect2(x, y, 124, 124), 22, RING[sp.ring].lerp(Color.WHITE, 0.55))
	face(s.id, Vector2(x + 62, y + 62), 122)
	var tx0 := x + 138.0
	fit(game.nice(sp.name), Vector2(tx0, y + 26), 24, cw - 170)
	disc(sp.ring, game.ring_icon(sp.ring), Vector2(tx0 + 11, y + 46), 11)
	tx(sp.ring.capitalize() + " spirit", Vector2(tx0 + 28, y + 51), 14, SUB, 0, bf)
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
	for l in lines_of(sp.about, 13.5, cw, bf):
		tx(l, Vector2(x, y + 16), 13.5, INK, 0, bf)
		y += 17.0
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
	hot.clear()
	round_btn("close", "b_close", Vector2(r.end.x - 24, r.position.y + 22), 19, func(): game.queued["b"] = true)


# ------------------------------------------------------------------ out in the world
func _stick_home() -> Vector2:
	return Vector2(75, H - low - 76)


func draw_hud() -> void:
	if game.world.is_empty() or game.night or game.ending != null: return
	var open := world_open()
	bars.hud = lerpf(bars.get("hud", 1.0), 1.0 if (open or (game.goal.size() > 0)) else 0.0, 1.0 - exp(-dt * 12.0))
	var a: float = bars.hud
	if a > 0.02:
		A = a
		var y := top + (1.0 - a) * -20.0
		var name_: String = game.nice(game.region)
		var ob: String = game.objective()
		var cw := clampf(maxf(tw(name_, 17), tw(ob, 13, bf)) + 76.0, 160.0, W - (150.0 if not wide else 260.0))
		np("panel_s", Rect2(14, y, cw, 62))
		disc("red", "map", Vector2(40, y + 31), 18)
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
		var bx := W - 38.0
		round_btn("bag", "b_bag", Vector2(bx, y + 28), 23, func(): if world_open(): game.queued["bag"] = true)
		round_btn("menu", "b_menu", Vector2(bx - 57, y + 28), 23, func(): if world_open(): game.queued["start"] = true)
		if not touch:
			tx("B", Vector2(bx, y + 66), 12, CREAM, 1, tf, 1.6)
			tx("Esc", Vector2(bx - 57, y + 66), 12, CREAM, 1, tf, 1.6)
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
		if game.G.party.size() > 0:
			round_btn("pal", "b_pal", tc + Vector2(-78, 22), 25, game.call_pal, game.nice(game.name_of(game.G.party[0])))
	elif act != "" and game.goal.is_empty() and not game.player.moving:
		var d: Vector2i = game.DIRS[game.player.facing]
		var at: Vector2 = main.from_stage(game.w3d.cell_screen(game.player.x + d.x, game.player.y + d.y)) / S
		var w := tw(act, 15) + 52.0
		var r := Rect2(clampf(at.x - w / 2.0, 8, W - w - 8), clampf(at.y - 74.0, 90, H - 60), w, 32)
		np("panel_s", r)
		keycap("Z", r.position + Vector2(19, 16))
		tx(act, r.position + Vector2(35, 21.5), 15)
		add_hot("talk", r, func(): game.queued["a"] = true)


func keycap(k: String, c: Vector2) -> void:
	var w := maxf(20.0, tw(k, 12) + 12.0)
	np("key", Rect2(c - Vector2(w / 2.0, 10), Vector2(w, 19)))
	tx(k, c + Vector2(0, 4), 12, INK, 1)


# ------------------------------------------------------------------ battle
func move_cols() -> int:
	return 2 if wide or (game.B != null and game.B.party[game.B.me].moves.size() == 4) else 3


# The part of the screen the battle controls sit on. battle3d frames the fight above it.
func battle_sheet() -> Rect2:
	if wide:
		var w := minf(W - 32.0, 900.0)
		return Rect2((W - w) / 2.0, H - 146.0 - low, w, 160.0 + low)
	var four: bool = game.B != null and game.B.party[game.B.me].moves.size() == 4
	var h := (306.0 if four else 262.0) + low
	return Rect2(0, H - h, W, h + 14.0)


func hp_card(r: Rect2, icon: String, icol: Color, n: String, hp: float, mx: int, key: String) -> void:
	np("panel_s", r)
	pic("i_" + icon, r.position + Vector2(22, r.size.y / 2.0), 23, icol)
	var v := hp / maxf(mx, 1.0)
	var hs := "%d/%d" % [ceili(hp), mx]
	var hw := tx(hs, Vector2(r.end.x - 11, r.position.y + 19.5), 12, SUB, 2)
	fit(n, r.position + Vector2(42, 20.5), 15, r.size.x - 56 - hw)
	bar(Rect2(r.position + Vector2(41, 26), Vector2(r.size.x - 53, 11)), v, hp_col(v))
	if game.B.get(key + "_blink", false) and int(game.frame / 3) % 2 == 0:
		draw_style(r, 9, Color(1, 0.4, 0.3, 0.35))


func draw_battle() -> void:
	var B = game.B
	if B == null: return
	var sh := battle_sheet()
	var intro := glide("bsheet", 1.0 if B.show_sam else 0.0, 9.0)
	var off := (1.0 - intro) * (sh.size.y + 30.0)
	sh.position.y += off
	np("sheet", sh)
	var m = game.menus[-1] if not game.menus.is_empty() and game.menus[-1].kind == "battle" else null
	var me: Dictionary = B.party[B.me]
	# the foe
	var fo := glide("bfoe", 1.0 if B.hud_foe else 0.0, 11.0)
	if fo > 0.02:
		A = fo
		var fw := minf(263.0, W - 90.0)
		var fr := Rect2(14 - (1.0 - fo) * 60.0, top, fw, 60)
		var sp: Dictionary = game.SP(B.enemy.id)
		np("panel_s", fr)
		disc(sp.ring, game.ring_icon(sp.ring), fr.position + Vector2(28, 30), 18)
		var lw := tx("Lv %d" % B.enemy.lv, Vector2(fr.end.x - 13, fr.position.y + 24), 13, SUB, 2)
		var nm: String = game.nice(sp.name)
		if B.blighted and not B.calm and not B.enemy.id in ["kurohebi", "magatsu"]: nm = "Blighted " + nm
		fit(nm, fr.position + Vector2(54, 26), 18, fw - 76 - lw)
		var v: float = B.foe_hp / float(game.max_hp(B.enemy))
		bar(Rect2(fr.position + Vector2(53, 34), Vector2(fw - 66, 14)), v, Color("#a05ad8") if B.blighted and not B.calm else hp_col(v))
		stages(B.foe_stage, fr.position + Vector2(56, 74))
		if B.team.size() > 1:
			for i in B.team.size():
				pic("i_paw", fr.position + Vector2(fw - 14 - (B.team.size() - 1 - i) * 17, 73), 14, CREAM if i >= B.foe_i else Color(0.3, 0.2, 0.15, 0.6))
		A = 1.0
	if intro < 0.02: return
	# you and your spirit
	var cy := sh.position.y
	var ar: Array
	if wide: ar = [Rect2(sh.position.x + 16, cy + 16, 190, 46), Rect2(sh.position.x + 16, cy + 70, 190, 46)]
	else: ar = [Rect2(14, cy - 20, (W - 38) / 2.0, 46), Rect2(24 + (W - 38) / 2.0, cy - 20, (W - 38) / 2.0, 46)]
	hp_card(ar[0], "sword", Color("#2f5fb8"), "You", B.sam_hp, game.sam_max(), "sam")
	var mo := glide("bme", 1.0 if B.hud_me else 0.0, 14.0)
	A = mo
	if mo > 0.02:
		hp_card(ar[1], "paw", RED, game.nice(game.name_of(me)), B.me_hp, game.max_hp(me), "me")
		stages(B.me_stage, ar[1].position + Vector2(48, 56 if not wide else -5))
	A = 1.0
	if B.show_aim and m != null:
		var t: Rect2 = ar[0] if B.aim == "you" else ar[1]
		var bob := 2.0 * sin(clock * 7.0)
		draw_style(t.grow(1.5), 11, Color(0.93, 0.26, 0.16, 0.6 + 0.3 * sin(clock * 7.0)), 2.2)
		disc("red", "excl", Vector2(t.end.x - 8, t.position.y + bob), 11)
	if game.tb != null and m == null: return
	if m == null and game.menus.is_empty() and game.card == null:
		draw_bond(sh, B)
		return
	if m == null: return
	draw_bond(sh, B)
	var mv: Array = m.moves
	var sc: Array
	var ly: float
	var mr: Array = []
	var sr := 33.0
	if wide:
		var x0 := sh.position.x + 226.0
		sr = 31.0
		sc = [Vector2(x0 + 38, cy + 56), Vector2(x0 + 116, cy + 56), Vector2(x0 + 194, cy + 56)]
		var x1 := x0 + 246.0
		var cw := (sh.end.x - 16.0 - x1 - 8.0) / 2.0
		for i in mv.size(): mr.append(Rect2(x1 + (i % 2) * (cw + 8), cy + 14 + (i / 2) * 42, cw, 35))
		mr.append(Rect2(x1, cy + 14 + 84, cw * 2 + 8, 36))
	else:
		for i in 3: sc = sc + [Vector2(W * (0.17 + 0.33 * i), cy + 99)]
		var four := mv.size() == 4
		var n := 2 if four else 3
		var cw := (W - 28.0 - 6.0 * (n - 1)) / n
		for i in mv.size(): mr.append(Rect2(14 + (i % n) * (cw + 6), cy + 158 + (i / n) * 43, cw, 36))
		mr.append(Rect2(14, cy + 158 + (86 if four else 43), W - 28, 40))
	for i in 3:
		var id := "st%d" % i
		var sel: bool = m.stance == i
		begin(id, sc[i])
		var rr := sr * (1.0 if sel else 0.86)
		if sel:
			draw_circle(P(sc[i]), (rr + 5.0 + sin(clock * 5.0)) * S * zs, col(Color(1, 0.85, 0.42, 0.95)))
			draw_circle(P(sc[i]), (rr + 2.4) * S * zs, col(CREAM))
		rnd("b_" + ST[i][0], sc[i], rr, Color.WHITE if sel else Color(0.86, 0.82, 0.78))
		end()
		tx(ST[i][2], sc[i] + Vector2(0, sr + 17), 15, CREAM if sel else Color("#f2e2c4"), 1, tf, 2.0)
		if m.row == 0 and m.cur == i and not touch: focus_ring(Rect2(sc[i] - Vector2.ONE * (sr + 6), Vector2.ONE * (sr + 6) * 2.0), sr + 6)
		add_hot(id, Rect2(sc[i] - Vector2(sr + 12, sr + 6), Vector2(sr + 12, sr + 14) * 2.0), func(): m.tap = ["stance", i])
	for i in mv.size():
		var d: Dictionary = game.move_row(mv[i])
		var r: Rect2 = mr[i]
		var id := "mv%d" % i
		if last_over == id and hover_moved and not (m.row == 1 and m.cur == i):
			m.row = 1
			m.cur = i
		var on: bool = m.row == 1 and m.cur == i and not touch
		begin(id, r.get_center())
		np("row_on" if on or down(id) > 0.0 else "row", r)
		pic("i_" + d.i, r.position + Vector2(19, r.size.y / 2.0), 20, RING[d.ring])
		fit(d.t, r.position + Vector2(33, r.size.y / 2.0 + 5.2), 15, r.size.x - (41 if touch or not wide else 60))
		if not touch and wide: tx(str(i + 1), Vector2(r.end.x - 10, r.position.y + 22), 12, SUB, 2)
		end()
		add_hot(id, r, func(): m.tap = ["move", i])
	var kr: Rect2 = mr[-1]
	var kid := "kz"
	if m.full:
		if last_over == kid and hover_moved: m.row = 2; m.cur = 0
		pill(kid, "red", kr, "Kizuna Strike", "", 21, func(): m.tap = ["kizuna"], true)
		var hw := tw("Kizuna Strike", 21) / 2.0
		for sx in [-1, 1]: pic("i_knot", kr.get_center() + Vector2(sx * (hw + 26), 0), 24, GOLD, clock * 0.8 * sx)
	else:
		A = 0.8
		pill(kid, "dim", kr, "Kizuna Strike", "knot", 17)
		A = 1.0
	# team, bag and run
	var sm := [["team", "b_team", "Team"], ["bag", "b_bag", "Bag"], ["run", "b_run", "Run"]]
	for i in 3:
		var c := Vector2(W - 36, top + 24 + i * 54) if not wide else Vector2(W - 150 + i * 57, top + 26)
		if m.row == 3 and m.cur == i and not touch: focus_ring(Rect2(c - Vector2.ONE * 26, Vector2.ONE * 52), 26)
		round_btn("b3" + sm[i][0], sm[i][1], c, 21, func(): m.tap = [sm[i][0]], "", 4.0)
		if wide: tx(sm[i][2], c + Vector2(0, 37), 12, CREAM, 1, tf, 1.6)
	if m.note != "":
		var w := tw(m.note, 14.5) + 30.0
		var c := Vector2(W / 2.0, top + 26.0) if wide else Vector2(14.0 + w / 2.0, top + 98.0)
		draw_style(Rect2(c.x - w / 2.0, c.y - 13, w, 26), 13, Color(0.23, 0.13, 0.08, 0.78))
		tx(m.note, c + Vector2(0, 5), 14.5, CREAM, 1)


func draw_bond(sh: Rect2, B) -> void:
	var r: Rect2
	if wide:
		r = Rect2(sh.position.x + 62, sh.position.y + 125, 144, 12)
		tx("Bond", Vector2(sh.position.x + 19, r.position.y + 11), 14.5, RED)
	else:
		r = Rect2(62, sh.position.y + 42, W - 76, 13)
		tx("Bond", Vector2(18, r.position.y + 12), 15.5, RED)
	bar(r, B.bond_show / 100.0, Color("#f08040") if B.bond_show < 100 else Color("#ff9a3c").lerp(Color("#ffe27a"), 0.5 + 0.5 * sin(clock * 6.0)))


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
	A = 1.0


func draw_popup() -> void:
	var p = game.popup
	if p == null: return
	if game.frame > p.until or game.mode != "world":
		game.popup = null
		return
	var a := clampf((game.frame - p.start) / 18.0, 0, 1) * clampf((p.until - game.frame) / 24.0, 0, 1)
	A = a
	var y := H * 0.27 - (1.0 - a) * 8.0
	var t: String = game.nice(p.text)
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
		for l in ["Kizuna: Spirit Samurai", "A game by Prisinisim", "Story, art, music and code", "Prisinisim"]:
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
	tx("Loading...", c + Vector2(0, 34), 17, GOLD, 1, tf, 1.8)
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
		"battle": draw_battle()
		"title": draw_title()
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
	draw_ending()
	if game.flash > 0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(W, H) * S), Color(1, 0.98, 0.92, minf(0.10 * game.flash, 0.6)))
	draw_wipe()
	if game.fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(W, H) * S), Color(0.10, 0.06, 0.05, game.fade))
	draw_veil()
	hover_moved = false
