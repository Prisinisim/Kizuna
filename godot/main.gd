# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Puts the picture together: the 3D stage fills the window, the cards and buttons lie
# over it, and keys, mouse and fingers are passed on. Works tall on a phone and wide on a desk.
extends Node2D

const GameScript = preload("res://game.gd")
const WorldScript = preload("res://world3d.gd")
const ArenaScript = preload("res://battle3d.gd")
const UiScript = preload("res://ui.gd")
const KEYMAP = {
	KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right",
	KEY_W: "up", KEY_S: "down", KEY_A: "left", KEY_D: "right",
	KEY_Z: "a", KEY_SPACE: "a", KEY_J: "a",
	KEY_X: "b", KEY_BACKSPACE: "b", KEY_K: "b",
	KEY_ENTER: "start", KEY_KP_ENTER: "start", KEY_ESCAPE: "start",
	KEY_Q: "turnl", KEY_E: "turnr",
	KEY_TAB: "select", KEY_B: "bag", KEY_I: "bag", KEY_M: "map", KEY_F: "mask", KEY_T: "rest", KEY_P: "photo",
	KEY_1: "k1", KEY_2: "k2", KEY_3: "k3", KEY_4: "k4", KEY_5: "k5", KEY_6: "k6",
}
const PIXELS := [650000.0, 1500000.0, 2800000.0]   # the most 3D dots drawn at each picture setting

var game: Node
var start_is := {}
var ui: Node2D
var stage: SubViewport
var view: TextureRect
var w3d: Node3D
var arena: Node3D
var showing := ""
var soft := []            # two small copies of the picture, for glow and soft edges
var post: ShaderMaterial
var post_light: ShaderMaterial   # colors only, for the Smooth picture
var toned := ""
var crop := 1.0
var scale3 := 1.0         # 3D dots per window dot
var ease_off := 1.0       # drops when the device can't keep up
var slow := 0.0
var count := 0
var fair := 0             # the last looks at the speed that were too slow, one after another
var tried: Array[float] = []   # how long a frame took before each time the picture was made smaller
var no_help := 0.0        # a smaller picture didn't help: the device itself holds the speed here
var fingers := {}         # the number a phone gives a finger -> 0, 1, 2
var last_touch := -99999
var mirror               # takes pictures of you: see mirror.gd
var still := false       # the world waits while it does
var settle := 60          # frames to ignore after something was built
const LAWN := Color(0.20, 0.34, 0.14)
var env: Environment
var sharp := false        # for the moment a photo is taken, draw every dot
var lite := false         # the page asked for the light setting, after a load that failed
# The loading card, shown while the next place is built.
var veil := 0.0
var veil_n := 0           # frames since the card went up, 0 when there is none
var veil_since := 0
var veil_name := ""
var veil_note := ""       # instead of "Loading..."
var heavy := true         # building takes long enough here to need the card
var built_at := 0
var drawn := 0


func _ready() -> void:
	stage = SubViewport.new()
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.positional_shadow_atlas_size = 0
	add_child(stage)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = LAWN
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	view = TextureRect.new()
	view.texture = stage.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	_soften()
	game = GameScript.new()
	ui = UiScript.new()
	game.ui = ui
	ui.game = game
	ui.main = self
	w3d = WorldScript.new()
	w3d.game = game
	arena = ArenaScript.new()
	arena.game = game
	arena.ui = ui
	game.w3d = w3d
	stage.add_child(w3d)
	stage.add_child(arena)
	mirror = load("res://mirror.gd").new()
	mirror.main = self
	add_child(mirror)
	add_child(ui)
	add_child(game)
	lite = "--lite" in OS.get_cmdline_user_args()
	ui.quality = game.picture if game.picture >= 0 else (1 if ui.touch else 2)
	if lite: ui.quality = 0
	apply_quality()
	_insets()
	_warm_up()
	get_viewport().size_changed.connect(_insets)


# Two shrinking copies of the 3D picture, and the shader that lays them over it.
func _soften() -> void:
	var from: Texture2D = stage.get_texture()
	for i in 2:
		var v := SubViewport.new()
		v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		v.size = Vector2i(64, 64)
		var t := TextureRect.new()
		t.texture = from
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/soft.gdshader")
		m.set_shader_parameter("step2", float(i))
		t.material = m
		v.add_child(t)
		add_child(v)
		soft.append({"v": v, "t": t, "m": m})
		from = v.get_texture()
	post = ShaderMaterial.new()
	post.shader = load("res://shaders/post.gdshader")
	post_light = ShaderMaterial.new()
	post_light.shader = load("res://shaders/post_light.gdshader")
	post.set_shader_parameter("near_t", soft[0].v.get_texture())
	post.set_shader_parameter("wide_t", soft[1].v.get_texture())


# Each time of day has its own colours in the light and in the shade.
const TONES := {
	"day": {"rich": 1.20, "cool": Vector3(0.95, 1.0, 1.07), "warm": Vector3(1.03, 1.01, 0.97), "glow": 0.50, "rays": 0.030},
	"golden": {"rich": 1.10, "cool": Vector3(0.97, 0.97, 1.09), "warm": Vector3(1.06, 1.0, 0.90), "glow": 0.65, "rays": 0.055},
	"dusk": {"rich": 1.12, "cool": Vector3(0.95, 0.97, 1.10), "warm": Vector3(1.05, 0.99, 0.98), "glow": 0.75, "rays": 0.0},
	"night": {"rich": 1.12, "cool": Vector3(0.92, 0.98, 1.12), "warm": Vector3(1.05, 1.0, 0.94), "glow": 0.90, "rays": 0.0},
	"moon": {"rich": 1.12, "cool": Vector3(0.92, 0.99, 1.10), "warm": Vector3(1.02, 1.0, 0.98), "glow": 0.90, "rays": 0.030},
	"rain": {"rich": 1.04, "cool": Vector3(0.93, 1.0, 1.07), "warm": Vector3(1.03, 1.0, 0.98), "glow": 0.62, "rays": 0.0},
	"mist": {"rich": 1.02, "cool": Vector3(0.97, 1.0, 1.04), "warm": Vector3(1.02, 1.0, 0.98), "glow": 0.70, "rays": 0.0},
	"room": {"rich": 1.04, "cool": Vector3(0.98, 0.99, 1.04), "warm": Vector3(1.04, 1.0, 0.94), "glow": 0.55, "rays": 0.0},
}
func _tone(size: Vector2i) -> void:
	var on: bool = ui.quality > 0 and not lite
	var now: ShaderMaterial = post if on else post_light
	if view.material != now:
		view.material = now
		toned = ""
	for k in soft: k.v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	var a := Vector2i(maxi(size.x / 4, 2), maxi(size.y / 4, 2))
	if on and soft[0].v.size != a:
		var b := Vector2i(maxi(size.x / 10, 2), maxi(size.y / 10, 2))
		soft[0].v.size = a
		soft[1].v.size = b
		soft[0].m.set_shader_parameter("px", Vector2.ONE / Vector2(size))
		soft[1].m.set_shader_parameter("px", Vector2.ONE / Vector2(b))
	var key := "%s %s %.2f %s %s %.2f" % [Look.tones[0], Look.tones[1], Look.tones[2], showing, Look.tones[3], Look.tones[4]]
	key += " film%d" % (game.photo.idx("film") if game.photo.on else -1)
	if key != toned:
		toned = key
		var t: Dictionary = TONES.get(Look.tones[0], TONES.day).duplicate()
		var t2: Dictionary = TONES.get(Look.tones[1], TONES.day)
		for n in t: t[n] = lerp(lerp(t[n], t2[n], Look.tones[2]), TONES[Look.tones[3]][n], Look.tones[4] * 0.8)
		for n in t: now.set_shader_parameter(n, t[n])
		now.set_shader_parameter("focus", Vector2(0.17, 0.13) if showing == "world" and Look.now != "room" else Vector2(0.10, 0.10))
		if showing != "world":
			now.set_shader_parameter("rays", 0.0)
			now.set_shader_parameter("glow", t.glow * 0.40)
		now.set_shader_parameter("punch", (0.12 if Look.now == "room" else 0.30) if showing == "world" else 0.30)
		now.set_shader_parameter("corner", 0.13)
		if game.photo.on:
			var ph: float = 0.30 if Look.now != "room" else 0.12
			match game.photo.word("film"):
				"Dreamy":
					now.set_shader_parameter("focus", Vector2(0.40, 0.24))
					now.set_shader_parameter("glow", t.glow + 0.55)
					now.set_shader_parameter("punch", 0.06)
				"Golden":
					now.set_shader_parameter("warm", t.warm * Vector3(1.10, 1.01, 0.80))
					now.set_shader_parameter("cool", t.cool * Vector3(1.06, 0.98, 0.92))
					now.set_shader_parameter("punch", ph * 0.7)
					now.set_shader_parameter("corner", 0.26)
				"Ink":
					now.set_shader_parameter("rich", 0.0)
					now.set_shader_parameter("warm", Vector3(1.05, 1.0, 0.90))
					now.set_shader_parameter("cool", Vector3(1.0, 0.98, 0.95))
					now.set_shader_parameter("punch", 0.75)
					now.set_shader_parameter("corner", 0.30)
	if on and showing == "world": post.set_shader_parameter("drift", Vector2(w3d.cam.position.x * 0.7, 0.0))


# Room for a phone's notch and home bar.
func _insets() -> void:
	var v := [0.0, 0.0, 0.0, 0.0]
	if OS.has_feature("web"):
		var js = JavaScriptBridge.eval("(function(){try{var m=document.querySelector('meta[name=viewport]');if(m&&m.content.indexOf('viewport-fit')<0){m.content+=', viewport-fit=cover';}var d=document.createElement('div');d.style.cssText='position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.appendChild(d);var c=getComputedStyle(d),k=window.devicePixelRatio||1;var o=[c.paddingTop,c.paddingRight,c.paddingBottom,c.paddingLeft].map(function(x){return (parseFloat(x)||0)*k;}).join(',');d.remove();return o;}catch(e){return '0,0,0,0';}})()", true)
		if js is String:
			var p: PackedStringArray = js.split(",")
			for i in mini(4, p.size()): v[i] = float(p[i])
	elif OS.has_feature("mobile"):
		var r := DisplayServer.get_display_safe_area()
		var s := DisplayServer.screen_get_size()
		v = [float(r.position.y), float(s.x - r.end.x), float(s.y - r.end.y), float(r.position.x)]
	ui.inset = v


func apply_quality() -> void:
	var q: int = ui.quality
	Look.g("fine", float(q))
	ease_off = 1.0
	tried.clear()
	no_help = 0.0
	fair = 0
	settle = 60
	stage.msaa_3d = Viewport.MSAA_2X if q == 0 else Viewport.MSAA_4X
	if w3d.quality != q:
		w3d.quality = q
		w3d.built_for = null
	arena.quality = q
	arena.set_name_ = ""


func to_stage(px: Vector2) -> Vector2:
	return px * scale3


func from_stage(p: Vector2) -> Vector2:
	return p / scale3


func tap_mark(c: Vector2i, _px: Vector2) -> void:
	ui.mark = {"cell": c, "t": 0.0}


# ------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var win := get_viewport_rect().size
	if win.x < 2.0 or win.y < 2.0: return
	if drawn < 6:
		drawn += 1
		if drawn == 6: _page("kzReady")
	if still: return
	if _veiled(dt): return
	var want := showing
	if game.mode == "battle" and game.B != null: want = "arena"
	elif game.mode in ["title", "boot", "maker"] or (game.mode == "forge" and game.forge != null): want = "arena"
	elif game.mode == "world" and not game.world.is_empty(): want = "world"
	if want != showing:
		showing = want
		settle = 40
		w3d.visible = want == "world"
		arena.visible = want == "arena"
		(w3d.cam if want == "world" else arena.cam).current = true
		(w3d if want == "world" else arena).relight()
	# in a tall fight the bottom of the window is all cards, so don't draw the stage there
	crop = 1.0
	if showing == "arena" and game.B != null and not ui.wide and ui.bars.get("bsheet", 0.0) > 0.995:
		crop = clampf((ui.battle_sheet().position.y + 34.0) / ui.H, 0.3, 1.0)
	var most: float = PIXELS[ui.quality] * ease_off * (0.6 if lite else 1.0)
	if game.maker.on and ui.quality > 0: most = maxf(most, 2.6e6 * ease_off)   # one face, close up, and little else to draw
	if sharp: most = maxf(most, 4.4e6)
	scale3 = minf(1.0, sqrt(most / (win.x * win.y)))
	var size := Vector2i(maxi(int(win.x * scale3), 2), maxi(int(win.y * scale3 * crop), 2))
	if stage.size != size: stage.size = size
	view.size = Vector2(win.x, win.y * crop)
	_tone(size)
	if showing == "world":
		var before = w3d.built_for
		var t0 := Time.get_ticks_msec()
		w3d.update_view(dt)
		if not is_same(before, w3d.built_for): _built(t0)
	elif showing == "arena":
		arena.crop = crop
		var was: String = arena.set_name_
		var t0 := Time.get_ticks_msec()
		arena.update_view(dt)
		if was != arena.set_name_: _built(t0)
	_keep_up(delta)


# ------------------------------------------------------------------ the loading card
# True while the card is going up and nothing else may move yet. The place is built behind
# the card and drawn a few times there, so the first slow frames are never seen.
func _veiled(dt: float) -> bool:
	if veil_n == 0:
		if drawn >= 6 and heavy and _must_build():
			veil_n = 1
			veil = 1.0
			veil_since = Time.get_ticks_msec()
			veil_name = game.region if game.mode == "world" else ""
			game.hold = true
			_page("kzSpin", "1")
			return true
		return false
	veil_n += 1
	if veil_n < 4: return true
	if game.hold and (veil_n < 9 or _must_build()): return false
	if game.hold:
		game.hold = false
		_page("kzSpin", "0")
	veil -= dt * 5.0
	if veil <= 0.0:
		veil = 0.0
		veil_n = 0
	return false


# Time from the start of a build until a few frames of it have been drawn.
func _built(t0: int) -> void:
	settle = 40
	if drawn < 6: return
	for i in 3: await get_tree().process_frame
	built_at = Time.get_ticks_msec() - t0
	heavy = built_at > 260
	if "--times" in OS.get_cmdline_user_args(): print("built %s in %d ms" % [game.region if showing == "world" else arena.set_name_, built_at])


func _must_build() -> bool:
	if game.mode == "maker" or (game.mode == "battle" and game.B != null) or (game.mode == "forge" and game.forge != null): return arena.wanted() != arena.set_name_
	if game.mode == "world" and not game.world.is_empty(): return not is_same(w3d.built_for, game.world)
	return false


# Draw one of everything once behind the page's own loading screen, so that it is ready later.
func _warm_up() -> void:
	var n := Node3D.new()
	n.position = Vector3(0, -40, 0)
	stage.add_child(n)
	for f in ["mist", "room", "fx", "ground", "grass", "leaf", "model", "fur", "shadow"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % f)
		for multi in 2:
			var qm := QuadMesh.new()
			var g: GeometryInstance3D
			if multi == 1:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = qm
				mm.instance_count = 1
				mm.set_instance_transform(0, Transform3D())
				mm.set_instance_color(0, Color.WHITE)
				g = MultiMeshInstance3D.new()
				g.multimesh = mm
			else:
				g = MeshInstance3D.new()
				g.mesh = qm
			g.material_override = m
			g.extra_cull_margin = 16000.0
			n.add_child(g)
	for i in 4: await get_tree().process_frame
	n.queue_free()


func _page(f: String, a := "") -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("window.%s&&window.%s(%s)" % [f, f, a], true)


# If frames come too slowly, draw the 3D picture a little coarser, unless you chose a setting yourself.
func _keep_up(delta: float) -> void:
	if settle > 0:
		settle -= 1
		slow = 0.0
		count = 0
		return
	slow += minf(delta, 0.07)   # one long hitch says nothing about the picture
	count += 1
	if count < 45: return
	var avg := slow / count
	slow = 0.0
	count = 0
	if avg < 1.0 / 44.0:
		fair = 0
		return
	# some phones hold every page to 30 pictures a second to save the battery. a smaller, blurrier picture
	# doesn't make those any faster, so if two steps down bring nothing, give the sharp one back
	if no_help > 0.0:
		if avg < no_help * 1.2: return
		no_help = 0.0
	fair += 1
	if fair < 2: return
	fair = 0
	if tried.size() >= 2 and avg > tried[0] * 0.92:
		no_help = avg
		ease_off = 1.0
		tried.clear()
		settle = 20
	elif ease_off > 0.42:
		tried.append(avg)
		ease_off *= 0.8 if avg < 1.0 / 28.0 else 0.62
		settle = 20
	elif game.picture == -1 and ui.quality > 0:
		ui.quality -= 1
		apply_quality()


# ------------------------------------------------------------------ keys, mouse and fingers
# iPhones number each finger with any whole number they like, below zero too, and never use one again.
# The rest of the game wants 0, 1, 2 (and keeps -1 for the mouse), so each finger gets the first free number
# when it lands. Gives -1 for a finger that was never seen to land.
func finger(raw: int, lands: bool) -> int:
	if fingers.has(raw): return fingers[raw]
	if not lands: return -1
	var n := 0
	while n in fingers.values(): n += 1
	fingers[raw] = n
	return n


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		ui.touch = true
		last_touch = Time.get_ticks_msec()
		var f := finger(e.index, e.pressed)
		if e.pressed:
			ui.point_down(f, e.position)
			if ui.ptr.get(f, {}).get("kind", "") == "btn": Input.vibrate_handheld(10)
		elif f >= 0:
			ui.point_up(f, e.position)
			fingers.erase(e.index)
	elif e is InputEventScreenDrag:
		last_touch = Time.get_ticks_msec()
		var f := finger(e.index, false)
		if f >= 0: ui.point_move(f, e.position)
	elif e is InputEventMouse and (e.device == -1 or Time.get_ticks_msec() - last_touch < 900):
		pass   # a phone sends a make-believe mouse after a tap. it isn't one
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			ui.touch = false
			ui.point_move(-1, e.position)
			if e.pressed: ui.point_down(-1, e.position)
			else: ui.point_up(-1, e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed: game.queued["b"] = true
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: ui.wheel(-1.0)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: ui.wheel(1.0)
	elif e is InputEventMouseMotion:
		if e.relative.length() > 0.0: ui.touch = ui.touch and DisplayServer.is_touchscreen_available()
		ui.point_move(-1, e.position)
	elif e is InputEventKey and not e.echo:
		if e.keycode == KEY_SHIFT:
			game.running = e.pressed
			return
		var b: String = KEYMAP.get(e.physical_keycode, KEYMAP.get(e.keycode, ""))
		if b == "start":   # Enter chooses and Escape goes back, unless you are walking around
			if e.pressed: start_is[e.physical_keycode] = "start" if ui.world_open() else ("b" if KEY_ESCAPE in [e.physical_keycode, e.keycode] else "a")
			b = start_is.get(e.physical_keycode, "start")
		if b != "":
			ui.touch = false
			game.set_held(b, e.pressed)
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and ui and game:
		ui.let_go()
		fingers.clear()
