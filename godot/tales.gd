# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Living tales: each spirit grows from how you fight beside it. Guard and it becomes a guardian,
# strike and it becomes a wildfire, counter and it becomes a trickster.
extends RefCounted

const KEYS := ["guard", "strike", "counter"]
const PATH := {"guard": "guardian", "strike": "wildfire", "counter": "trickster"}
const KEY := {"guardian": "guard", "wildfire": "strike", "trickster": "counter"}
const STEPS := [5, 14, 36]        # the tale begins, takes shape, earns its title
const TURN := 10                  # how far another way must lead before the tale may change
const BOOST := {"guardian": {"def": 1.15}, "wildfire": {"atk": 1.12}, "trickster": {"spd": 1.12}}
const COL := {"guardian": Color("#3a66d0"), "wildfire": Color("#e2502c"), "trickster": Color("#7a3fc0"), "": Color("#b57a2c")}
const GIFT := {"guardian": "Harder to hurt. Sometimes it leaps in front of you.",
	"wildfire": "Hits harder. Sometimes it strikes again beside your blade.",
	"trickster": "Quicker. Sometimes it lures a blow onto your counter."}
const TITLES := {
	"kohaku": {"guardian": "Keeper of the Red Gate", "wildfire": "Comet of the Autumn Hill", "trickster": "Thief of Nine Moons"},
	"hinoko": {"guardian": "The Hearth That Stays Lit", "wildfire": "Little Blue Inferno", "trickster": "Candle in the Keyhole"},
	"kappachi": {"guardian": "Stone in the Rapids", "wildfire": "The Boiling River", "trickster": "Grin Under the Bridge"},
	"tsuchimaru": {"guardian": "Wall of Old Moss", "wildfire": "The Burning Boulder", "trickster": "The Rolling Rascal"},
	"takosuzume": {"guardian": "Shade Over the Road", "wildfire": "Ember on the Wind", "trickster": "The String Nobody Holds"},
	"chochinbo": {"guardian": "Light at the Last Gate", "wildfire": "The Festival Blaze", "trickster": "The Wandering Light"},
	"ishikoma": {"guardian": "Paw on the Threshold", "wildfire": "Roar of the Kiln", "trickster": "The Statue That Winks"},
	"toribi": {"guardian": "Wings Over the Nest", "wildfire": "Dawn on Fire", "trickster": "The Laughing Spark"},
	"namazubo": {"guardian": "The Sleeping Shore", "wildfire": "Thunder in the Mud", "trickster": "Ripple Without a Stone"},
	"kamaita": {"guardian": "The Blade at Your Back", "wildfire": "The Red Whirlwind", "trickster": "The Cut Nobody Saw"},
	"tsukiusa": {"guardian": "Shield of the Full Moon", "wildfire": "Fire on the Moon", "trickster": "Shadow of the New Moon"},
}
var g


# Every spirit has a tale, even one from an old save.
func of(s: Dictionary) -> Dictionary:
	if not s.has("tale"):
		s.tale = {}
	var t: Dictionary = s.tale
	if not t.has("c"): t.c = {"guard": 0, "strike": 0, "counter": 0}
	for k in [["form", ""], ["ch", 0], ["verses", []], ["mem", {}], ["asked", 0], ["sig", 0]]:
		if not t.has(k[0]): t[k[0]] = k[1].duplicate() if k[1] is Array or k[1] is Dictionary else k[1]
	return t


func fix(s: Dictionary) -> void:   # numbers come back from a save as fractions
	var t := of(s)
	for k in KEYS: t.c[k] = int(t.c.get(k, 0))
	for k in ["ch", "asked", "sig"]: t[k] = int(t[k])
	if not t.form in KEY: t.form = ""


func can(s: Dictionary) -> bool:
	return TITLES.has(s.id)


func form(s: Dictionary) -> String:
	return s.tale.form if s.has("tale") and s.tale.has("form") else ""


func boost(s: Dictionary, k: String) -> float:
	var f := form(s)
	return BOOST[f].get(k, 1.0) if f != "" else 1.0


func lead(t: Dictionary) -> String:
	var best: String = KEY.get(t.form, "")
	for k in KEYS:
		if best == "" or t.c[k] > t.c[best]: best = k
	return best


func chapters(n: int) -> int:
	var c := 0
	for q in STEPS: if n >= q: c += 1
	return c


# How far along its road a tale is: [points, points where the next chapter starts or 0]
func progress(t: Dictionary) -> Array:
	var n: int = t.c[KEY[t.form]] if t.form != "" else t.c[lead(t)]
	return [n, STEPS[t.ch] if t.ch < 3 else 0]


func title(s: Dictionary) -> String:
	var t := of(s)
	if t.form == "": return ""
	return TITLES[s.id][t.form] if t.ch >= 3 else "The " + t.form.capitalize()


func sig(s: Dictionary, f := "") -> String:
	return "%s_%s" % [f if f != "" else form(s), g.SP(s.id).ring]


# ------------------------------------------------------------------ in a fight
func place() -> String:
	if g.B.kind == "intro": return "On the night of the Blight"
	if g.B.kind == "boss": return "Before the dark shrine"
	var n: String = g.guide.land_name(str(g.world.get("area", "")))
	return ("On " if n.ends_with("Peak") else "In ") + n


func foe() -> String:
	var n: String = g.name_of(g.B.enemy)
	if g.B.kind == "boss": return n
	if g.B.kind == "duel" and g.B.name != "": return g.B.name + "'s " + n
	return ("a Blighted " if g.B.blighted else "a wild ") + n


func _add(s: Dictionary, k: String, n: int, what: String) -> void:
	if not can(s): return
	var t := of(s)
	t.c[k] += n
	if what != "" or not t.mem.has(k):
		t.mem[k] = g.nice(place() + ", " + (what if what != "" else "you faced " + foe() + " together") + ".")


func chose(stance: String) -> void:
	if stance in KEYS: _add(g.B.party[g.B.me], stance, 1, "")


func shielded() -> void:
	var s: Dictionary = g.B.party[g.B.me]
	_add(s, "guard", 1, "you stood between " + g.name_of(s) + " and " + foe())


func finished() -> void:
	var s: Dictionary = g.B.party[g.B.me]
	_add(s, "strike", 1, "you and " + g.name_of(s) + " brought down " + foe() + " side by side")


func countered(lured := false) -> void:
	var s: Dictionary = g.B.party[g.B.me]
	_add(s, "counter", 1 if lured or of(s).form == "trickster" else 0, (g.name_of(s) + " tricked " + foe() + " into your blade") if lured else ("you turned a blow from " + foe() + " right back while " + g.name_of(s) + " grinned"))


# ------------------------------------------------------------------ after a fight
func after_battle() -> void:
	for i in g.B.party.size():
		var s: Dictionary = g.B.party[i]
		if s.hp <= 0 or not can(s) or not s.has("tale"): continue
		var t := of(s)
		var L := lead(t)
		if t.form != "" and PATH[L] != t.form and t.c[L] >= t.c[KEY[t.form]] + TURN and t.c[L] >= STEPS[1] and t.c[L] >= t.asked:
			await _look(i)
			if await g.yes_no(g.name_of(s) + " is turning into a " + PATH[L].to_upper() + ". Let its tale change?", "Let it change", "Stay a " + t.form):
				await turn(i, PATH[L], maxi(2, chapters(t.c[L])), true)
			else:
				t.asked = t.c[L] + 8
				await _back()
			continue
		var n: int = t.c[KEY[t.form]] if t.form != "" else t.c[L]
		if t.ch < chapters(n):
			match t.ch:
				0: await begin(i, L)
				1: await turn(i, PATH[L], 2, false)
				2: await crown(i)
		elif t.ch >= 3 and not sig(s) in s.moves and n >= t.sig:   # you turned the technique down: it asks again later
			await teach(s)


func _look(i: int) -> void:   # the camera comes close and your spirit turns to you
	var B: Dictionary = g.B
	B.me = i
	B.me_sink = 0
	B.me_x = 40.0
	B.show_me = true
	B.hud_me = false
	B.hud_foe = false
	B.show_aim = false
	if B.focus < 1.0:
		for k in 34:
			B.focus = (k + 1) / 34.0
			await g.tick


func _back() -> void:
	for k in 20:
		g.B.focus = 1.0 - (k + 1) / 20.0
		await g.tick


func _card(s: Dictionary, o: Dictionary) -> void:
	o.merge({"s": s, "born": g.frame, "form": form(s)})
	g.tale_card = o
	for k in 24: await g.tick
	await g.wait_press(["a", "b", "start"])
	g.sfx("blip")
	g.tale_card = null


func begin(i: int, L: String) -> void:
	var s: Dictionary = g.B.party[i]
	var t := of(s)
	t.ch = 1
	t.verses = [t.mem.get(L, "")]
	await _look(i)
	g.B.me_act = "cheer"
	g.sfx("heal")
	var first: bool = not g.G.flags.get("tale_tip", false)
	g.G.flags.tale_tip = true
	await _card(s, {"head": g.name_of(s) + "'s tale", "big": "A tale begins", "verse": t.verses[0], "ways": first,
		"foot": "Guard, Strike or Counter: how you fight shapes what it becomes." if first else "It is leaning toward the " + PATH[L] + "."})
	await _back()


func turn(i: int, f: String, ch: int, again: bool) -> void:
	var s: Dictionary = g.B.party[i]
	var t := of(s)
	var old := sig(s) if t.form != "" else ""
	await _look(i)
	await g.say(g.name_of(s) + ("'s tale is turning..." if again else " is changing..."))
	g.B.tale_col = COL[f]
	for k in 72:
		g.B.glow = pow((k + 1) / 72.0, 1.6)
		if k % 18 == 0: g.sfx("select")
		await g.tick
	g.flash = 10
	var hp: int = g.max_hp(s)
	t.form = f
	t.ch = ch
	t.asked = 0
	s.hp = clampi(s.hp + g.max_hp(s) - hp, 1, g.max_hp(s))
	t.verses.append(t.mem.get(KEY[f], ""))
	g.sfx("catch")
	g.B.burst = true
	g.B.me_act = "cheer"
	for k in 26:
		g.B.glow = 1.0 - (k + 1) / 26.0
		await g.tick
	await _card(s, {"head": g.name_of(s) + "'s tale", "big": title(s), "verse": t.verses[-1], "foot": GIFT[f]})
	if old in s.moves:
		if ch >= 3:
			s.moves[s.moves.find(old)] = sig(s)
			await g.say(g.D.moves[old].name + " became " + g.D.moves[sig(s)].name + "!")
		else:
			s.moves.erase(old)
			await g.say(g.name_of(s) + " let go of " + g.D.moves[old].name + ".")
			if s.moves.is_empty(): s.moves.append("headbutt")
	elif ch >= 3: await teach(s)
	g.B.tale_col = null
	await _back()


func crown(i: int) -> void:
	var s: Dictionary = g.B.party[i]
	var t := of(s)
	t.ch = 3
	t.verses.append(t.mem.get(KEY[t.form], ""))
	await _look(i)
	g.B.tale_col = COL[t.form]
	g.B.burst = true
	g.B.me_act = "cheer"
	g.flash = 6
	g.sfx("catch")
	await _card(s, {"head": g.name_of(s) + " has earned a title", "big": title(s), "verse": t.verses[-1], "foot": "Its tale is known across the lands, and it has a technique of its own."})
	await teach(s)
	g.B.tale_col = null
	await _back()


func teach(s: Dictionary) -> void:
	var t := of(s)
	t.sig = t.c[KEY[t.form]] + 15
	await g.learn_move(s, sig(s))
	g.card = null
