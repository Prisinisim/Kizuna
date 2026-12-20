# Kizuna - Spirit Samurai. (c) 2026 Prisinisim. All rights reserved.
# The handheld: draws the device around the game screen and turns
# touches, clicks and keys into button presses.
extends Node2D

const GameScript = preload("res://game.gd")
const World3DScript = preload("res://world3d.gd")
const VIEW3D_SCALE := 2
const FONT = preload("res://assets/font.png")
const FONT_ORDER = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?'-:/()+%>vx "

const SHELL = Color8(236, 226, 206)
const SHELL_DARK = Color8(196, 182, 160)
const SHELL_LIGHT = Color8(250, 244, 230)
const BEZEL = Color8(40, 40, 58)
const BEZEL_LINE = Color8(222, 74, 60)
const DPAD = Color8(52, 48, 60)
const DPAD_HI = Color8(86, 82, 98)
const BTN = Color8(214, 70, 60)
const BTN_DARK = Color8(150, 40, 48)
const BTN_HI = Color8(250, 140, 112)
const PILL = Color8(120, 112, 128)
const INK = Color8(38, 26, 36)
const GOLD = Color8(238, 176, 56)
const BG_TOP = Color8(34, 30, 44)
const BG_BOT = Color8(20, 18, 26)

var viewport: SubViewport
var game: Node2D
var viewport3d: SubViewport
var world3d: Node3D
var L := {}                 # layout, rebuilt on resize
var touches := {}           # touch index -> button
var mouse_btn := ""
var keys := {}              # button -> held by keyboard
var shown := {}             # button -> drawn as pressed

const KEYMAP = {
	KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right",
	KEY_W: "up", KEY_S: "down", KEY_A: "left", KEY_D: "right",
	KEY_Z: "a", KEY_SPACE: "a", KEY_J: "a",
	KEY_X: "b", KEY_BACKSPACE: "b", KEY_K: "b",
	KEY_ENTER: "start", KEY_KP_ENTER: "start", KEY_ESCAPE: "start",
	KEY_SHIFT: "select", KEY_TAB: "select",
}


func _ready() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(160, 144)
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.snap_2d_transforms_to_pixel = true
	viewport.snap_2d_vertices_to_pixel = true
	add_child(viewport)
	game = GameScript.new()
	viewport.add_child(game)
	# the 3D overworld renders at twice the screen's size, under the 2D layer
	viewport3d = SubViewport.new()
	viewport3d.size = Vector2i(160 * VIEW3D_SCALE, 144 * VIEW3D_SCALE)
	viewport3d.own_world_3d = true
	viewport3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport3d)
	world3d = World3DScript.new()
	world3d.game = game
	viewport3d.add_child(world3d)
	game.w3d = world3d
	game.w3d_scale = VIEW3D_SCALE
	get_viewport().size_changed.connect(_relayout)
	_relayout()


func _process(_delta: float) -> void:
	queue_redraw()


# ------------------------------------------------------------------ layout
func _relayout() -> void:
	var size := get_viewport_rect().size
	var w := size.x
	var h := size.y
	L = {}
	if w > h * 1.05:
		_layout_wide(w, h)
	else:
		_layout_tall(w, h)
	queue_redraw()


func _fit_scale(max_w: float, max_h: float) -> float:
	var s := floorf(minf(max_w / 160.0, max_h / 144.0))
	if s < 1.0:
		s = maxf(0.25, minf(max_w / 160.0, max_h / 144.0))
	return s


func _layout_tall(w: float, h: float) -> void:
	var dw := minf(w, h * 0.66)
	var dx := (w - dw) / 2.0
	var body := Rect2(dx, 0, dw, h)
	var pad := dw * 0.075
	var s := _fit_scale(dw - pad * 4.0, h * 0.5)
	var sw := 160.0 * s
	var sh := 144.0 * s
	var bez_pad := maxf(pad * 0.8, s * 6.0)
	var bez := Rect2(dx + (dw - sw) / 2.0 - bez_pad, pad, sw + bez_pad * 2.0, sh + bez_pad * 2.0 + s * 10.0)
	var screen := Rect2(bez.position.x + bez_pad, bez.position.y + bez_pad, sw, sh)
	var below := bez.end.y
	var left := h - below
	var r := minf(dw * 0.15, left * 0.26)
	var cy := below + left * 0.38
	L.body = body
	L.bezel = bez
	L.screen = screen
	L.scale = s
	L.label_y = screen.end.y + s * 3.0
	L.dpad = Vector2(dx + dw * 0.26, cy)
	L.dpad_r = r
	L.b = Vector2(dx + dw * 0.64, cy + r * 0.35)
	L.a = Vector2(dx + dw * 0.83, cy - r * 0.25)
	L.ab_r = r * 0.44
	var py := cy + r * 1.75
	var pw := r * 0.95
	var ph := r * 0.32
	L.select = Rect2(dx + dw * 0.5 - pw * 1.25, py, pw, ph)
	L.start = Rect2(dx + dw * 0.5 + pw * 0.25, py, pw, ph)
	L.speaker = Vector2(dx + dw * 0.8, minf(h - r * 0.7, py + r * 1.0))
	L.rounded = dw * 0.05


func _layout_wide(w: float, h: float) -> void:
	var dw := minf(w, h * 1.9)
	var dx := (w - dw) / 2.0
	var body := Rect2(dx, 0, dw, h)
	var s := _fit_scale(dw * 0.58, h * 0.8)
	var sw := 160.0 * s
	var sh := 144.0 * s
	var bez_pad := maxf(h * 0.03, s * 5.0)
	var bez_h := sh + bez_pad * 2.0 + s * 10.0
	var bez := Rect2(dx + (dw - sw) / 2.0 - bez_pad, (h - bez_h) / 2.0, sw + bez_pad * 2.0, bez_h)
	var screen := Rect2(bez.position.x + bez_pad, bez.position.y + bez_pad, sw, sh)
	var side := bez.position.x - dx
	var r := minf(side * 0.3, h * 0.16)
	var cy := h * 0.48
	L.body = body
	L.bezel = bez
	L.screen = screen
	L.scale = s
	L.label_y = screen.end.y + s * 3.0
	L.dpad = Vector2(dx + side * 0.5, cy)
	L.dpad_r = r
	var rx := bez.end.x
	L.b = Vector2(rx + side * 0.36, cy + r * 0.4)
	L.a = Vector2(rx + side * 0.68, cy - r * 0.3)
	L.ab_r = r * 0.46
	var pw := r * 0.9
	var ph := r * 0.3
	var py := cy + r * 2.0
	L.select = Rect2(dx + side * 0.5 - pw / 2.0, py, pw, ph)
	L.start = Rect2(rx + side * 0.5 - pw / 2.0, py, pw, ph)
	L.speaker = Vector2(rx + side * 0.5, h * 0.14)
	L.rounded = h * 0.05


# ------------------------------------------------------------------ input
func _button_at(p: Vector2) -> String:
	if L.is_empty():
		return ""
	var d: Vector2 = p - L.dpad
	var r: float = L.dpad_r
	if d.length() <= r * 1.45 and d.length() >= r * 0.12:
		if absf(d.x) > absf(d.y):
			return "right" if d.x > 0 else "left"
		return "down" if d.y > 0 else "up"
	if p.distance_to(L.a) <= L.ab_r * 1.35:
		return "a"
	if p.distance_to(L.b) <= L.ab_r * 1.35:
		return "b"
	var grow: float = L.select.size.y * 0.9
	if L.select.grow(grow).has_point(p):
		return "select"
	if L.start.grow(grow).has_point(p):
		return "start"
	return ""


func _sync() -> void:
	var now := {}
	for t in touches.values():
		if t != "":
			now[t] = true
	if mouse_btn != "":
		now[mouse_btn] = true
	for k in keys:
		if keys[k]:
			now[k] = true
	for b in ["up", "down", "left", "right", "a", "b", "start", "select"]:
		var on: bool = now.has(b)
		if on and not shown.get(b, false) and (touches.values().has(b) or mouse_btn == b):
			Input.vibrate_handheld(12)
		game.set_held(b, on)
		shown[b] = on


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = _button_at(event.position)
		else:
			touches.erase(event.index)
		_sync()
	elif event is InputEventScreenDrag:
		touches[event.index] = _button_at(event.position)
		_sync()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_btn = _button_at(event.position) if event.pressed else ""
		_sync()
	elif event is InputEventMouseMotion and mouse_btn != "":
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			mouse_btn = _button_at(event.position)
			_sync()
	elif event is InputEventKey and not event.echo:
		var b: String = KEYMAP.get(event.physical_keycode, KEYMAP.get(event.keycode, ""))
		if b != "":
			keys[b] = event.pressed
			_sync()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		touches.clear()
		keys.clear()
		mouse_btn = ""
		if game:
			_sync()


# ------------------------------------------------------------------ drawing
func _round_rect(r: Rect2, radius: float, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	draw_style_box(sb, r)


func _pixel_text(s: String, pos: Vector2, scale: float, col: Color) -> void:
	for i in s.length():
		var gi := FONT_ORDER.find(s[i])
		if gi < 0:
			continue
		draw_texture_rect_region(FONT, Rect2(pos.x + i * 6 * scale, pos.y, 6 * scale, 8 * scale),
			Rect2(gi * 6, 0, 6, 8), col)


func _draw() -> void:
	if L.is_empty():
		return
	var size := get_viewport_rect().size
	# backdrop
	draw_rect(Rect2(Vector2.ZERO, size), BG_BOT)
	draw_rect(Rect2(0, 0, size.x, size.y * 0.5), BG_TOP)
	var body: Rect2 = L.body
	var rad: float = L.rounded
	# shell with a soft bevel
	_round_rect(body.grow(-2), rad, SHELL_DARK)
	_round_rect(Rect2(body.position + Vector2(2, 2), body.size - Vector2(8, 10)), rad, SHELL_LIGHT)
	_round_rect(Rect2(body.position + Vector2(5, 5), body.size - Vector2(12, 14)), rad, SHELL)
	# bezel around the screen
	var bez: Rect2 = L.bezel
	var s: float = L.scale
	_round_rect(bez.grow(maxf(2.0, s)), rad * 0.6, SHELL_DARK)
	_round_rect(bez, rad * 0.5, BEZEL)
	var line_y := bez.position.y + maxf(3.0, s * 2.0)
	draw_rect(Rect2(bez.position.x + rad * 0.5, line_y, bez.size.x - rad, maxf(1.0, s * 0.5)), BEZEL_LINE)
	# power light
	var led := Vector2(bez.position.x + (L.screen.position.x - bez.position.x) * 0.5, L.screen.position.y + L.screen.size.y * 0.35)
	draw_circle(led, maxf(2.0, s * 1.2), Color8(255, 90, 70))
	draw_circle(led + Vector2(-0.3, -0.3) * s, maxf(1.0, s * 0.5), Color8(255, 200, 170))
	# the game screen itself
	var screen: Rect2 = L.screen
	draw_rect(screen.grow(maxf(1.0, s * 0.5)), INK)
	if game.mode == "world" and game.use_3d():
		draw_texture_rect(viewport3d.get_texture(), screen, false)
	draw_texture_rect(viewport.get_texture(), screen, false)
	# labels under the screen
	var ts := maxf(1.0, floorf(s * 0.75))
	var title := "KIZUNA"
	_pixel_text(title, Vector2(screen.position.x, L.label_y), ts, GOLD)
	var maker := "PRISINISIM"
	_pixel_text(maker, Vector2(screen.end.x - maker.length() * 6 * maxf(1.0, floorf(ts * 0.75)), L.label_y + ts * 1.5),
		maxf(1.0, floorf(ts * 0.75)), Color8(200, 196, 214))
	# d-pad on a round base
	var c: Vector2 = L.dpad
	var r: float = L.dpad_r
	draw_circle(c + Vector2(0, r * 0.06), r * 1.2, SHELL_DARK)
	draw_circle(c, r * 1.18, Color8(224, 212, 190))
	var arm := r * 0.36
	var col_v := DPAD
	draw_rect(Rect2(c.x - arm, c.y - r, arm * 2, r * 2), col_v)
	draw_rect(Rect2(c.x - r, c.y - arm, r * 2, arm * 2), col_v)
	var hi := r * 0.08
	draw_rect(Rect2(c.x - arm + hi, c.y - r + hi, arm * 2 - hi * 2, hi), DPAD_HI)
	draw_rect(Rect2(c.x - r + hi, c.y - arm + hi, hi, arm * 2 - hi * 2), DPAD_HI)
	var press_col := Color(0, 0, 0, 0.35)
	if shown.get("up", false):
		draw_rect(Rect2(c.x - arm, c.y - r, arm * 2, r - arm), press_col)
	if shown.get("down", false):
		draw_rect(Rect2(c.x - arm, c.y + arm, arm * 2, r - arm), press_col)
	if shown.get("left", false):
		draw_rect(Rect2(c.x - r, c.y - arm, r - arm, arm * 2), press_col)
	if shown.get("right", false):
		draw_rect(Rect2(c.x + arm, c.y - arm, r - arm, arm * 2), press_col)
	draw_circle(c, arm * 0.55, Color8(40, 36, 48))
	# arrows on the d-pad
	var tri := arm * 0.45
	var ac := Color8(110, 104, 122)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.85), c + Vector2(-tri, -r * 0.85 + tri), c + Vector2(tri, -r * 0.85 + tri)]), ac)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.85), c + Vector2(-tri, r * 0.85 - tri), c + Vector2(tri, r * 0.85 - tri)]), ac)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.85, 0), c + Vector2(-r * 0.85 + tri, -tri), c + Vector2(-r * 0.85 + tri, tri)]), ac)
	draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.85, 0), c + Vector2(r * 0.85 - tri, -tri), c + Vector2(r * 0.85 - tri, tri)]), ac)
	# A and B
	for nm in ["b", "a"]:
		var p: Vector2 = L[nm]
		var br: float = L.ab_r
		var down: bool = shown.get(nm, false)
		draw_circle(p + Vector2(0, br * 0.14), br * 1.08, SHELL_DARK)
		draw_circle(p + (Vector2(0, br * 0.08) if down else Vector2.ZERO), br, BTN_DARK if down else BTN)
		if not down:
			draw_circle(p + Vector2(-br * 0.3, -br * 0.32), br * 0.28, BTN_HI)
		var ls := maxf(1.0, floorf(br / 9.0))
		_pixel_text(nm.to_upper(), p + Vector2(br * 0.75, br * 0.7), ls, Color8(150, 132, 120))
	# select and start
	for nm in ["select", "start"]:
		var rr: Rect2 = L[nm]
		var down: bool = shown.get(nm, false)
		_round_rect(rr.grow(1.5), rr.size.y, SHELL_DARK)
		_round_rect(rr, rr.size.y * 0.5, PILL.darkened(0.3) if down else PILL)
		var ls := maxf(1.0, floorf(rr.size.y / 9.0))
		var lbl: String = nm.to_upper()
		_pixel_text(lbl, Vector2(rr.get_center().x - lbl.length() * 3 * ls, rr.end.y + rr.size.y * 0.5), ls, Color8(150, 132, 120))
	# speaker slots
	var sp: Vector2 = L.speaker
	var sl: float = L.dpad_r * 0.7
	for i in 5:
		var off: float = (i - 2) * sl * 0.28
		draw_line(sp + Vector2(off - sl * 0.25, -sl * 0.5), sp + Vector2(off + sl * 0.25, sl * 0.5), SHELL_DARK, maxf(2.0, sl * 0.09), true)
