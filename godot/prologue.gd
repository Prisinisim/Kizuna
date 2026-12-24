# Kizuna - Spirit Samurai. (c) 2026 Prisinisim. All rights reserved.
# The last calm day: a few minutes with Kaito before the night of the Blight. You race to the
# field, share rice balls, spar with wooden swords, light the lanterns and sit by the water.
# Nothing is saved until the night is over, so an older journey stays safe while this plays.
extends RefCounted

const LANTERNS := [Vector2i(7, 49), Vector2i(16, 49), Vector2i(9, 53), Vector2i(14, 53)]
const HOME := Vector2i(19, 47)
const RING := Vector2(12.5, 35.5)      # where Kaito stands to spar
const SHORE := Vector2(10.6, 55.45)
const SWINGS := 5
const WORDS := {
	"elder": ["ELDER SORA: Look at that sky. A fine day to do nothing at all."],
	"villager": ["HANA: You two again? And here I was, enjoying the quiet.", "HANA: Share those rice balls with someone small!"],
	"guard_east": ["GUARD: No trouble today. No trouble all year, come to think of it."],
	"fisher": ["OLD JUN: Shh! The fish are listening.", "OLD JUN: I haven't caught a thing. Best day all week."]}
const EVENING := {
	"elder": ["ELDER SORA: Light the lanterns, you two, and I'll tell you a story."],
	"villager": ["HANA: Back before dark? Who are you, and what have you done with KAITO?"],
	"guard_east": ["GUARD: All quiet. Look, the first fireflies."],
	"fisher": ["OLD JUN: Mind the step on your way home."]}
const CHAT := {
	"race": ["KAITO: Less talking, more running!"],
	"share": ["KAITO: Look in the tall grass. They like it there.", "KAITO: Go slowly. They can tell when you're nervous."],
	"walk": ["KAITO: I could eat Hana's whole kitchen."],
	"lanterns": ["KAITO: Two by the road, two by the shrine."],
	"elder": ["KAITO: I love this one. Don't tell the elder I said so."],
	"shore": ["KAITO: Come on, before the frogs take our spot."],
	"home": ["KAITO: Up at sunrise. No sleeping in this time!"]}
const NUDGE := {
	"race": "KAITO: North, up the road!", "share": "KAITO: Try the tall grass!", "ring": "KAITO: Over here!", "walk": "KAITO: Home is south!",
	"lanterns": "KAITO: By the road and the shrine!", "elder": "KAITO: The elder is by the shrine!", "shore": "KAITO: Down by the water!", "home": "KAITO: Your door is up the road!"}

var g
var on := false
var skip := false
var part := ""
var text := ""             # the line under the place's name
var hour_to := 14.2
var card := ""             # words on the dark screen
var card_a := 0.0
var eye = null             # a spot for the picture to rest on instead of you
var eye_k := 0.0
var close := 0.0           # how far the picture leans in
var close_to := 0.0
var spar = null
var things := {}           # small things lying about: name -> {n, p, s, yaw}
var my_pose := ""
var my_yaw = null
var away := false          # you are indoors, asleep
var kaito := {}
var lamp := {}
var fed := 0
var lit := {}
var heard := {}
var steps: Array = []      # where you have walked, for the ones who follow you
var idle := 0
var said := -999
var race := 0              # 1 while running, then who came first: 2 you, 3 Kaito


var first := 0             # only the test tool starts later in the day


func _init(game) -> void: g = game


# ------------------------------------------------------------------ the day, start to end
func play() -> void:
	_begin()
	var parts := [_race, _share, _swords, _walk, _light_up, _story, _shore, _home, _alone]
	for i in range(first, parts.size()):
		if not skip: await parts[i].call()
	if skip: await _dark(16)
	card = "That night..."
	await g.wait(130)
	card = ""
	await g.wait(30)
	_end()


func _begin() -> void:
	on = true
	skip = false
	g.mode = "world"
	g.busy = true
	g.G.hour = 14.2
	hour_to = 14.6
	g.day.last = g.day.phase(14.2)
	part = "race"
	text = ""
	eye = null
	eye_k = 0.0
	close = 0.0
	close_to = 0.0
	spar = null
	things = {}
	my_pose = ""
	my_yaw = null
	away = false
	fed = 0
	lit = {}
	heard = {}
	steps = []
	race = 0
	g.setup_world()
	var T: Dictionary = g.TID
	for y in g.world.h:      # nothing has gone wrong here yet
		for x in g.world.w:
			if g.world.map[y][x] in [T.bramble, T.boulder, T.mist]: g.world.map[y][x] = g._under(x, y)
	for n in g.world.npcs:
		n.texts = []
		n.text = WORDS.get(n.id, n.get("text", []))
		if n.get("asleep", false):
			n.asleep = false
			n.hidden = true
	kaito = g.npc("rival")
	kaito.sprite = "kaito"
	kaito.soft = true
	kaito.facing = ""
	put(kaito, Vector2(17.35, 48.45))
	turn(kaito, HOME)
	lamp = g.npc("blight")
	lamp.erase("blighted")
	lamp.name = "LANTERN SPIRIT"
	lamp.soft = true
	lamp.hidden = true
	lamp.facing = ""
	lamp.yaw = 0.0
	for s in [["calm_kite", "takosuzume", 5, 37, "down"], ["calm_earth", "tsuchimaru", 3, 38, "right"], ["calm_cat", "hinoko", 18, 38, "left"]]:
		g.world.npcs.append({"id": s[0], "name": s[1].to_upper(), "spirit": s[1], "snack": true, "x": s[2], "y": s[3], "ox": 0, "oy": 0, "facing": s[4], "hidden": false, "bubble": false, "text": [], "texts": []})
	if not g.tick.is_connected(_step): g.tick.connect(_step)


func _end() -> void:
	on = false
	card = ""
	eye = null
	close = 0.0
	g.busy = false
	g.popup = null
	g.tick.disconnect(_step)


# A. up at last, and off to the field
func _race() -> void:
	card = "One warm afternoon"
	await g.wait(100)
	card = ""
	await g.wait(24)
	await _dawn(36)
	await g.wait(20)
	kaito.act = "cheer"
	await g.say(["KAITO: There you are! You slept through the whole morning.", "KAITO: The spirits are out in the north field. I heard them singing."])
	kaito.pose = "wave"
	await g.say("KAITO: Last one there carries the rice balls!")
	kaito.pose = ""
	text = "Race Kaito to the north field"
	race = 1
	kaito.path = [cell(14.0, 48.0), cell(12.0, 47.0), cell(12.0, 42.0), cell(11.6, 38.6), cell(9.4, 37.6)]
	g.sfx("whoosh")
	tip("Push the stick all the way to run" if g.ui.touch else "Hold Shift to run")
	await roam(func(): return g.player.y <= 38)
	if skip: return
	g.busy = true
	await g.settle()
	var won := race != 3
	race = 0
	for i in 300:
		if kaito.path.is_empty(): break
		await g.tick
	turn(kaito, null)
	hour_to = 15.3
	if won:
		cheer_me()
		await g.wait(40)
		await g.say(["KAITO: How are you so fast when you just woke up?"])
	else:
		kaito.act = "cheer"
		await g.wait(40)
		await g.say(["KAITO: I win! You run like you're still asleep."])
	await g.say(["KAITO: Hana made us rice balls. Let's share them.", "KAITO: Hold one out, and see who's hungry."])
	g.busy = false


# B. rice balls for the shy ones
func _share() -> void:
	part = "share"
	_count()
	kaito.follow = 21.0
	await roam(func(): return fed >= 3)
	if skip: return
	g.busy = true
	await g.wait(14)
	# he tries it himself, with the last one
	var last: Dictionary = kaito.near
	kaito.follow = 0.0
	var at: Vector2 = g.at_px(last)
	var me: Vector2 = g.at_px(g.player)
	var side := (at - me).normalized()
	var spot := at + Vector2(-side.y, side.x) * 17.0
	var b := at + Vector2(side.y, -side.x) * 17.0
	if _free(b) and (not _free(spot) or b.distance_to(g.at_px(kaito)) < spot.distance_to(g.at_px(kaito))): spot = b
	kaito.path = [spot]
	kaito.speed = 1.3
	await arrive(kaito)
	turn(kaito, last)
	things.rice = {"n": "onigiri", "p": lift(spot.lerp(at, 0.42), 0.40), "s": 1.35}
	await g.wait(16)
	await g.say("KAITO: Here, little one. This one's from me.")
	last.act = "hurt"
	g.sfx("bump")
	last.erase("facing")
	last.facing = ""
	last.soft = true
	last.path = [me + Vector2(side.y, -side.x) * 15.0 * (1.0 if spot != b else -1.0), me - side * 13.0]
	last.speed = 1.9
	await arrive(last)
	turn(last, kaito)
	await g.wait(24)
	await g.say("KAITO: ...Why do they always pick you?")
	var c: int = await g.choose(["Give it time.", "You're too loud!"], {"cancel": false, "cols": 1})
	if c == 1:
		await g.say(["KAITO: I'm not loud!", "OLD JUN: SHHH!"])
		kaito.act = "cheer"
		await g.say("KAITO: ...Fine. Maybe a little.")
	else:
		await g.say("KAITO: Time. Right. I'm very good at waiting. Ask anyone.")
	things.erase("rice")
	await g.say("KAITO: More rice for me, then. Now come on, I brought something!")
	g.busy = false


# C. wooden swords
func _swords() -> void:
	part = "ring"
	text = "Meet Kaito in the open grass"
	hour_to = 16.0
	kaito.path = _way(kaito, RING)
	kaito.speed = 1.9
	await roam(func(): return kaito.path.is_empty() and g.at_px(g.player).distance_to(RING * 16.0) < 40.0)
	if skip: return
	g.busy = true
	var mine := RING * 16.0 + Vector2(-30.0, 0.0)
	await stroll(mine)
	face_me(kaito)
	turn(kaito, null)
	close_to = 1.0
	eye = Vector3(RING.x - 0.94, 0.5, RING.y + 0.1)
	carry("bokken", kaito)
	await g.wait(20)
	await g.say(["KAITO: Look! I borrowed your father's practice sword.", "KAITO: I'll hang it back by your door. Promise."])
	carry("bokken", null)
	g.sfx("select")
	await g.say("KAITO: %s when the ring closes on the circle. Ready?" % ("Tap" if g.ui.touch else "Press Z or click"))
	text = "Spar with Kaito"
	var hits := 0
	spar = {"n": 0, "t": 0, "long": 84, "tap": false, "word": "", "at": -999}
	for i in SWINGS:
		spar.n = i
		spar.long = [84, 76, 68, 74, 58][i]
		spar.t = 0
		spar.tap = false
		spar.open = true
		var off := 999
		while spar.t < spar.long + 16:
			await g.tick
			spar.t += 1
			if g.any_pressed(["a", "b"]) and spar.t > 12:
				off = spar.t - spar.long
				break
		spar.open = false
		var good := absi(off) <= 13
		spar.word = "Perfect!" if absi(off) <= 5 else ("Clack!" if good else ("Too soon!" if off < 0 else "Bonk!"))
		spar.good = good
		spar.at = g.frame
		kaito.act = "strike"
		if off < 999: g.w3d.me.play("strike")
		await g.wait(8)
		if good:
			hits += 1
			g.sfx("hit")
			g.w3d.fx.burst(Vector3(RING.x - 0.94, 0.62, RING.y + 0.12), Color(1.0, 0.86, 0.45), 12, 1.9)
		else:
			g.sfx("bump")
			g.w3d.me.play("hurt")
			g.w3d.fx.dust(Vector3(RING.x - 1.9, 0.0, RING.y), 3)
		await g.wait(40)
	await g.wait(16)
	spar = null
	if hits >= 4:
		kaito.act = "hurt"
		await g.say(["KAITO: Ow, ow, I give up! When did you get so good?"])
	elif hits >= 2:
		await g.say(["KAITO: Ha! That was close. We're getting good at this."])
	else:
		await g.say(["KAITO: Are you all right? Sorry. You had a leaf on your head."])
	cheer_me()
	kaito.act = "cheer"
	await g.wait(50)
	await g.say(["KAITO: One day I'll be as strong as you. You'll see."])
	carry("", kaito)
	carry("", null)
	close_to = 0.0
	eye = null
	hour_to = 16.9
	await g.wait(20)
	g.busy = false


# D. home, with the sun low
func _walk() -> void:
	part = "walk"
	text = "Walk home with Kaito"
	g.busy = true
	await g.say(["KAITO: The sun's going down already.", "KAITO: Let's go home and light the lanterns!"])
	g.busy = false
	hour_to = 17.8
	kaito.follow = 21.0
	await roam(func(): return g.player.y >= 44)
	if skip: return
	g.busy = true
	await g.settle()
	var p: Vector2 = g.at_px(g.player)
	put(lamp, p + Vector2(36, 22))
	lamp.hidden = false
	turn(lamp, g.player)
	g.w3d.fx.sparkle(lift(g.at_px(lamp), 0.4), Color(1.0, 0.80, 0.42), 14, 0.5)
	g.sfx("blip")
	await g.wait(34)
	lamp.path = [g.at_px(kaito) + (g.at_px(lamp) - g.at_px(kaito)).normalized() * 10.0]
	lamp.speed = 1.5
	await arrive(lamp)
	lamp.act = "strike"
	kaito.act = "hurt"
	g.sfx("bump")
	await g.wait(30)
	await g.say(["The little lantern spirit bumps KAITO on the nose.", "KAITO: Hey! Every evening, the same joke!"])
	lamp.act = "cheer"
	hearts(lamp)
	await g.say("KAITO: It wants to help. Show it the lanterns.")
	g.busy = false


# E. four small lights
func _light_up() -> void:
	part = "lanterns"
	for n in g.world.npcs: n.text = EVENING.get(n.id, n.text)
	_count()
	lamp.follow = 20.0
	kaito.follow = 36.0
	hour_to = 18.2
	await roam(func(): return lit.size() >= LANTERNS.size())


func light(c: Vector2i) -> void:
	g.busy = true
	var to := Vector2(c.x * 16 + 8, c.y * 16 + 8)
	lamp.follow = 0.0
	var from: Vector2 = g.at_px(lamp)
	var d := from - to
	lamp.path = [to + (d.normalized() if d.length() > 1.0 else Vector2(0, 1)) * 14.0]
	lamp.speed = 2.0
	await arrive(lamp)
	turn(lamp, to)
	lamp.act = "cheer"
	await g.wait(16)
	lit[c] = true
	g.w3d.kindle(c)
	g.sfx("heal")
	hour_to = 18.2 + 0.42 * lit.size()
	_count()
	await g.wait(34)
	match lit.size():
		1: await g.say("KAITO: One! Look at it glow.")
		3: await g.say("KAITO: My grandmother says the lights are so the spirits can find their way back to us.")
		4:
			kaito.act = "cheer"
			await g.say(["KAITO: That's all of them!", "ELDER SORA: Well done, you two. Come here and rest your feet."])
	lamp.follow = 20.0
	g.busy = false


# F. five rings
func _story() -> void:
	part = "elder"
	text = "Listen to Elder Sora by the shrine"
	hour_to = 20.0
	await roam(func(): return heard.has("story"))


func tell_story() -> void:
	var e: Dictionary = g.npc("elder")
	kaito.follow = 0.0
	var side: float = -1.0 if g.player.x <= e.x else 1.0
	var p: Vector2 = g.at_px(g.player)
	var spot := p + Vector2(15.0 * side, 5.0)
	if not _free(spot): spot = p + Vector2(4.0, 16.0)
	kaito.path = [spot]
	kaito.speed = 1.6
	await arrive(kaito)
	turn(kaito, e)
	await g.say(["ELDER SORA: Five rings sleep in this shrine. Fire, water, wind, earth and sky.",
		"ELDER SORA: As long as they rest here together, spirits and people stay friends."])
	await g.say("KAITO: What if one person held all five? They'd be the strongest in the world!")
	await g.say("ELDER SORA: And the loneliest, KAITO. Now off you go. The water is lovely tonight.")
	heard.story = true


# G. two halves of a cord
func _shore() -> void:
	part = "shore"
	text = "Sit with Kaito by the water"
	hour_to = 20.9
	kaito.speed = 1.75
	kaito.path = _way(kaito, SHORE)
	await roam(func(): return kaito.path.is_empty() and kaito_sits() and g.at_px(g.player).distance_to(SHORE * 16.0) < 30.0)
	if skip: return
	g.busy = true
	lamp.follow = 0.0
	await stroll(SHORE * 16.0 + Vector2(17.0, 0.0))
	my_yaw = -0.42
	my_pose = "sit"
	lamp.path = [SHORE * 16.0 + Vector2(-17.0, -4.0)]
	eye = Vector3(SHORE.x + 0.5, 0.35, SHORE.y - 0.1)
	close_to = 1.35
	g.bgm("")
	await arrive(lamp)
	lamp.yaw = 0.0
	await g.wait(110)
	await g.say("KAITO: Remember when you fell in, right here?")
	var c: int = await g.choose(["You pushed me!", "You jumped in after me."], {"cancel": false, "cols": 1})
	if c == 0: await g.say("KAITO: I slipped! And then you pulled me in too, so we're even.")
	else: await g.say("KAITO: Of course I did. I couldn't swim either, but still.")
	await g.wait(40)
	await g.say(["KAITO: Tomorrow, let's go. North through the bamboo, then all five towns.", "KAITO: Give me your hand."])
	my_pose = "sit"
	g.w3d.me.tie(true)
	g.w3d.people.rival.tie(true)
	var h := Vector3(SHORE.x + 0.53, 0.55, SHORE.y + 0.25)
	g.w3d.fx.sparkle(h, Color(1.0, 0.45, 0.36), 16, 0.45)
	g.sfx("chest")
	await g.wait(50)
	await g.say(["He ties half of a red cord around your wrist. The other half is on his.", "KAITO: Grandmother calls it a kizuna. It means neither of us can get lost."])
	c = await g.choose(["I promise.", "Only if you carry the rice."], {"cancel": false, "cols": 1})
	hearts(kaito)
	if c == 0: await g.say("KAITO: Promise.")
	else: await g.say("KAITO: I'll carry the rice. You carry me.")
	await g.wait(90)
	await g.say("KAITO: ...It's late. I'll walk you home.")
	my_pose = ""
	my_yaw = null
	kaito.pose = ""
	eye = null
	close_to = 0.0
	g.bgm("village")
	await g.wait(24)
	g.busy = false


func kaito_sits() -> bool:
	if kaito.get("pose", "") != "sit":
		kaito.pose = "sit"
		kaito.yaw = 0.42
	return true


# H. good night
func _home() -> void:
	part = "home"
	text = "Walk home"
	hour_to = 21.4
	kaito.follow = 21.0
	lamp.follow = 36.0
	await roam(func(): return absi(g.player.x - HOME.x) <= 1 and g.player.y <= 48)
	if skip: return
	g.busy = true
	kaito.follow = 0.0
	lamp.follow = 0.0
	await stroll(Vector2(HOME) * 16.0 + Vector2(8, 8))
	var me: Vector2 = g.at_px(g.player)
	kaito.path = [me + Vector2(-20, 10)]
	kaito.speed = 1.3
	lamp.path = [me + Vector2(6, 26)]
	await arrive(kaito)
	await arrive(lamp)
	turn(kaito, null)
	turn(lamp, g.player)
	face_me(kaito)
	await g.say(["KAITO: Good night! Up at sunrise, and no sleeping in."])
	kaito.pose = "wave"
	lamp.act = "cheer"
	hearts(lamp)
	await g.say("The lantern spirit dims its light so you can sleep.")


# The last thing you don't see.
func _alone() -> void:
	await _dark(30)
	away = true
	kaito.pose = ""
	kaito.path = []
	put(kaito, Vector2(11.5, 55.1))
	kaito.yaw = PI
	lamp.hidden = true
	for id in ["elder", "villager"]: g.npc(id).hidden = true
	eye = Vector3(11.5, 0.6, 54.2)
	eye_k = 1.0
	close = 1.1
	close_to = 1.35
	g.G.hour = 22.6
	hour_to = 22.6
	g.bgm("")
	g.w3d.snap_cam = true
	await g.wait(20)
	await _dawn(50)
	await g.wait(50)
	kaito.path = [Vector2(11.5, 54.65) * 16.0]
	kaito.speed = 0.5
	await arrive(kaito)
	await g.wait(40)
	await g.say(["KAITO: Not even one of them came to me.", "KAITO: ...Just one ring. Then I'd be strong enough to look after everyone."])
	kaito.pose = "draw"
	await g.wait(46)
	g.sfx("encounter")
	g.w3d.fx.burst(Vector3(11.5, 0.7, 53.9), Color(0.72, 0.32, 1.0), 22, 2.2)
	g.flash = 8
	await g.wait(26)
	await _dark(26)


# ------------------------------------------------------------------ walking about
func roam(done: Callable) -> void:
	idle = 0
	g.busy = false
	while not skip and not done.call():
		await g.tick
		if g.is_pressed("start"):
			await menu()
			continue
		if g.is_pressed("a"):
			g.goal = []
			g.goal_act = ""
			g.goal_push = ""
			g.player.moving = false
			g.player.vel = Vector2.ZERO
			if g._worth(g.facing_cell(), g.DIRS[g.player.facing]) > 0.0: await g.interact()
			elif by_you(): await chat()
			continue
		await g.move_you()
		_edge()
		idle += 1
		if idle % 1500 == 0 and NUDGE.has(part): tip(NUDGE[part])
	g.goal = []
	g.goal_act = ""
	g.goal_push = ""
	g.player.moving = false


func menu() -> void:
	g.goal = []
	g.busy = true
	while true:
		await g.say("Take your time. The story goes on when you do.", true)
		var c: int = await g.choose(["Keep playing", "Options", "Skip to the night"], {"rows": [{"t": "Keep playing", "i": "check"}, {"t": "Options", "i": "cog"}, {"t": "Skip to the night", "i": "moon"}], "cols": 1})
		g.tb = null
		if c == 1:
			await g.options_menu()
			continue
		if c == 2: skip = true
		break
	g.busy = false


# Where you may go today.
func inside(x: int, y: int) -> bool: return x >= 2 and x <= 21 and y >= 30


func _edge() -> void:
	var w: Vector2 = g.wish()
	if w == Vector2.ZERO or g.frame - said < 240: return
	var c := Vector2i(g.player.x + int(round(w.x)), g.player.y + int(round(w.y)))
	if inside(c.x, c.y) or g.tile_at(c.x, c.y) in g.D.solid: return
	tip("KAITO: Not that way today!")


func tip(t: String) -> void:
	said = g.frame
	g.popup = {"text": t, "start": g.frame, "until": g.frame + 190, "plain": true}


# What the button does here; "" for nothing, null to leave it to the usual rules.
func verb(at: Vector2i):
	var n = g.npc_at(at.x, at.y)
	if n != null: return "Share" if n.get("snack", false) and part == "share" else ("Pet" if n.has("spirit") else "Talk")
	if g.tile_at(at.x, at.y) == g.TID.lantern: return "Light" if part == "lanterns" and wick(at) and not lit.has(at) else "Look"
	if g._worth(at, g.DIRS[g.player.facing]) <= 0.0 and by_you(): return "Talk"
	return null


func wick(at: Vector2i) -> bool: return at in LANTERNS


func by_you() -> bool:
	if race > 0 or part == "" or kaito.is_empty(): return false
	var d: Vector2 = g.at_px(kaito) - g.at_px(g.player)
	return d.length() < 28.0 and d.normalized().dot(Vector2(g.DIRS[g.player.facing])) > 0.5


func chat() -> void:
	g.busy = true
	turn(kaito, null)
	face_me(kaito)
	var l: Array = CHAT.get(part, ["KAITO: Isn't this the best day?"])
	var i: int = heard.get("chat_" + part, 0)
	heard["chat_" + part] = i + 1
	await g.say(l[i % l.size()])
	g.busy = false


# You used something. True when the day had its own answer for it.
func use(at: Vector2i) -> bool:
	idle = 0
	var n = g.npc_at(at.x, at.y)
	if n != null:
		g.busy = true
		if n.has("spirit"): await feed(n)
		elif part == "elder" and n.id == "elder": await tell_story()
		else:
			var was: String = n.facing
			n.facing = g.OPPOSITE[g.player.facing]
			var l: Array = n.text
			var i: int = heard.get(n.id + part, 0)
			heard[n.id + part] = i + 1
			await g.say(l[i % l.size()])
			n.facing = was
		g.busy = false
		return true
	var t: int = g.tile_at(at.x, at.y)
	if t == g.TID.lantern:
		if part == "lanterns" and wick(at) and not lit.has(at): await light(at)
		else: await g.say("A paper lantern. The small flame dances." if lit.has(at) else "A paper lantern. It sleeps until evening.")
		return true
	if t == g.TID.shrine:
		await g.say("The five rings hum softly inside, each with a light of its own.")
		return true
	if t == g.TID.chest:
		await g.say("KAITO: Let's leave some treasure for tomorrow!")
		return true
	if at == Vector2i(4, 46):
		await g.say("HANA's house. Something sweet is baking inside.")
		return true
	if at == Vector2i(19, 46):
		await g.say("KAITO: No going back to bed!")
		return true
	return false


func feed(n: Dictionary) -> void:
	var me: Vector2 = g.at_px(g.player)
	var at: Vector2 = g.at_px(n)
	if n.get("facing", "") != "": n.facing = g.OPPOSITE[g.player.facing]
	if not n.get("snack", false) or part != "share":
		n.act = "cheer"
		g.sfx("blip")
		hearts(n)
		await g.wait(44)
		return
	n.snack = false
	fed += 1
	kaito.near = n
	things.rice = {"n": "onigiri", "p": lift(me.lerp(at, 0.5), 0.38), "s": 1.35}
	g.sfx("select")
	await g.wait(34)
	n.act = "cheer"
	g.sfx("heal")
	await g.wait(18)
	things.erase("rice")
	g.w3d.fx.sparkle(lift(me.lerp(at, 0.6), 0.4), Color(1.0, 0.97, 0.88), 8, 0.3)
	hearts(n)
	_count()
	await g.wait(30)
	await g.say({"takosuzume": "The little kite spirit gulps it down and does a happy loop.", "tsuchimaru": "The earth spirit nibbles all the way around, and saves the middle for last.",
		"hinoko": "The hearth cat purrs. The candles on its two tails glow a little brighter."}[n.spirit])
	if fed == 1: await g.say("KAITO: It likes you!")
	elif fed == 2: await g.say("KAITO: They never come that close to me.")


func _count() -> void:
	if part == "share": text = "Share rice balls with the spirits (%d of 3)" % fed
	elif part == "lanterns": text = "Light the lanterns (%d of 4)" % lit.size()


# ------------------------------------------------------------------ small helpers
func cell(x: float, y: float) -> Vector2: return Vector2(x * 16.0 + 8.0, y * 16.0 + 8.0)


func lift(p: Vector2, h: float) -> Vector3: return Vector3(p.x / 16.0, h, p.y / 16.0)


func _free(p: Vector2) -> bool: return g.walkable(int(floor(p.x / 16.0)), int(floor(p.y / 16.0)))


# Puts someone down, in squares.
func put(n: Dictionary, p: Vector2) -> void:
	if p.x < 60.0 and p.y < 60.0: p *= 16.0
	n.x = int(floor(p.x / 16.0))
	n.y = int(floor(p.y / 16.0))
	n.ox = p.x - n.x * 16 - 8
	n.oy = p.y - n.y * 16 - 8


# Look at someone or something; null is you.
func turn(n: Dictionary, to) -> void:
	var p: Vector2 = g.at_px(g.player)
	if to is Vector2i: p = Vector2(to) * 16.0 + Vector2(8, 8)
	elif to is Vector2: p = to
	elif to is Dictionary: p = g.at_px(to)
	var d: Vector2 = p - g.at_px(n)
	if d.length() > 0.5: n.yaw = atan2(d.x, d.y)


func face_me(n: Dictionary) -> void:
	var d: Vector2 = g.at_px(n) - g.at_px(g.player)
	if d.length() > 0.5: g.look_to(d.normalized())


func cheer_me() -> void: g.w3d.me.play("cheer")


func carry(what: String, n) -> void:
	var a = g.w3d.me if n == null else g.w3d.people.get(n.id)
	if a: a.carry(what)


func hearts(n: Dictionary) -> void:
	var a = g.w3d.people.get(n.id)
	if a == null: return
	for i in 3: g.w3d.fx.add({"p": a.position + Vector3((i - 1) * 0.22, a.tall, 0.1), "v": Vector3((i - 1) * 0.2, 0.9, 0), "wait": i * 0.12, "life": 0.9, "s": 0.26, "c": Color(1.0, 0.45, 0.42), "k": Fx.HEART, "out": 0.5})


func arrive(n: Dictionary) -> void:
	for i in 600:
		if n.get("path", []).is_empty(): return
		await g.tick


# You, walking to a spot by yourself.
func stroll(to: Vector2) -> void:
	g.goal = []
	g.player.vel = Vector2.ZERO
	for i in 200:
		var p: Vector2 = g.at_px(g.player)
		if p.distance_to(to) < 0.05: break
		g.look_to((to - p).normalized())
		g.player.moving = true
		g.put_px(p.move_toward(to, g.WALK))
		await g.tick
	g.player.moving = false


# A way over open ground for the ones who walk by themselves.
func _way(n: Dictionary, to: Vector2) -> Array:
	var a := Vector2i(n.x, n.y)
	var b := Vector2i(int(to.x), int(to.y))
	var from := {a: a}
	var q := [a]
	while not q.is_empty() and not from.has(b):
		var c: Vector2i = q.pop_front()
		for d in g.DIRS.values():
			var e: Vector2i = c + d
			if not from.has(e) and g.walkable(e.x, e.y):
				from[e] = c
				q.append(e)
	var out := [to * 16.0]
	if not from.has(b): return out
	var c: Vector2i = from[b]
	while c != a:
		out.push_front(cell(c.x, c.y))
		c = from[c]
	return out


func _dawn(n: int) -> void:
	for i in n:
		g.fade = 1.0 - (i + 1) / float(n)
		await g.tick
	g.fade = 0.0


func _dark(n: int) -> void:
	for i in n:
		g.fade = maxf(g.fade, (i + 1) / float(n))
		await g.tick


# ------------------------------------------------------------------ sixty times a second
func _step() -> void:
	if not on or g.world.is_empty(): return
	card_a = move_toward(card_a, 1.0 if card != "" else 0.0, 0.05)
	g.G.hour = move_toward(float(g.G.hour), hour_to, 0.0042)
	g.day.last = g.day.phase()
	close = lerpf(close, close_to, 0.05)
	eye_k = move_toward(eye_k, 0.0 if eye == null else 1.0, 0.025)
	var p: Vector2 = g.at_px(g.player)
	if steps.is_empty() or steps[-1].distance_to(p) > 1.0:
		steps.append(p)
		if steps.size() > 90: steps.pop_front()
	if race == 1: _pace(p)
	for n in [kaito, lamp] + g.world.npcs.filter(func(m): return m.get("snack") != null): _move(n, p)


# He is always just ahead, but never too far to catch.
func _pace(p: Vector2) -> void:
	var lead: float = p.y - g.at_px(kaito).y if g.player.y < 47 else (p.x - g.at_px(kaito).x)
	kaito.speed = clampf(2.0 - lead * 0.008, 1.45, 1.95)
	if g.player.y >= 47 and kaito.y < 47: lead = 60.0 + p.x - 190.0
	if lead > 112.0:       # too far: he turns and waves
		kaito.speed = 0.0
		if kaito.get("pose", "") != "wave":
			kaito.pose = "wave"
			turn(kaito, null)
	elif kaito.get("pose", "") == "wave" and lead < 84.0: kaito.pose = ""
	elif kaito.get("pose", "") == "wave": kaito.speed = 0.0
	if kaito.path.is_empty() and g.player.y > 38: race = 3


func _move(n: Dictionary, p: Vector2) -> void:
	var at: Vector2 = g.at_px(n)
	var path: Array = n.get("path", [])
	var to := at
	if not path.is_empty():
		var left: float = n.get("speed", 1.25)
		while left > 0.0 and not path.is_empty():
			var d: float = to.distance_to(path[0])
			to = to.move_toward(path[0], left)
			if d <= left + 0.001: path.pop_front()
			left -= d
	elif n.get("follow", 0.0) > 0.0 and steps.size() > 1:
		var left: float = n.follow
		var want: Vector2 = steps[0]
		for i in range(steps.size() - 1, 0, -1):
			var d: float = steps[i].distance_to(steps[i - 1])
			if d >= left:
				want = steps[i].lerp(steps[i - 1], left / d)
				break
			left -= d
		var off := want - p
		if off.length() < 13.0:       # never stand inside you
			var side := Vector2(-off.y, off.x) if off.length() > 1.0 else Vector2(12, 2)
			want = p + (off + side.normalized() * 9.0).normalized() * 14.0
		for m in g.world.npcs:
			if m == n or m.hidden or m == lamp or m == kaito: continue
			var gap: Vector2 = want - g.at_px(m)
			if gap.length() < 15.0: want = g.at_px(m) + (gap if gap.length() > 1.0 else Vector2(1, 0.4)).normalized() * 15.0
		if at.distance_to(want) > 140.0: to = at.move_toward(want, 2.4)
		else: to = at.lerp(want, 0.17)
		if at.distance_to(to) < 0.06: to = at
	var v := to - at
	if v.length() > 0.0: put(n, to) if to.x >= 60.0 or to.y >= 60.0 else null
	if v.length() > 0.28: n.yaw = atan2(v.x, v.y)
	elif n.get("follow", 0.0) > 0.0 and v.length() < 0.05 and not g.busy and g.frame % 30 == 0: turn(n, null)
