# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# Paired blades: any two spirits can be forged into one sword that only that pair makes.
# Seven of the pairs are legends, forged from spirits that were once bosses.
extends RefCounted

const ORDER := ["kohaku", "hinoko", "kappachi", "tsuchimaru", "takosuzume", "chochinbo", "kurohebi", "ishikoma", "toribi", "namazubo", "kamaita", "tsukiusa", "naobi"]
const PRICE := 400
const PRICE_LEGEND := 1200
const PRICE_TEMPER := 100
const BOND := 2           # what an ordinary pair asks of both spirits...
const BOND_LEGEND := 4    # ...and a legend
const TRAIT := {
	"kohaku": ["Bright bond", "Strikes fill Bond faster."],
	"hinoko": ["Ember edge", "Strikes leave the foe burning."],
	"kappachi": ["Still water", "Guarding heals you."],
	"tsuchimaru": ["Thick shell", "Guarding blocks much more."],
	"takosuzume": ["Second wind", "A light second cut often follows."],
	"chochinbo": ["Dazzle", "Strikes can make the foe miss."],
	"kurohebi": ["Drink deep", "Strikes heal you."],
	"ishikoma": ["Stand fast", "Once a fight, you hold on at 1 HP."],
	"toribi": ["Rise again", "Once a fight, a fallen spirit gets back up."],
	"namazubo": ["Aftershock", "Strikes can stun the foe."],
	"kamaita": ["Clean cut", "Some Strikes hit twice as hard."],
	"tsukiusa": ["Moon step", "Counters hit much harder."],
	"naobi": ["Dawn", "Its light mends you both every turn."],
}
# id -> [name, verse]
const PAIRS := {
	"kohaku+hinoko": ["Ember Tail", "Two small fires, sharing one hearth."],
	"kohaku+kappachi": ["Amber Creek", "The fox looks in. The river looks back."],
	"kohaku+tsuchimaru": ["Burrow Fang", "Dig deep enough and the earth is warm."],
	"kohaku+takosuzume": ["Foxtail Kite", "Something amber is chasing the wind."],
	"kohaku+chochinbo": ["Lamplighter", "One flame to see by, one to come home to."],
	"kohaku+kurohebi": ["Dusk Truce", "They circled each other all night, and then lay down."],
	"kohaku+ishikoma": ["Gate Fox", "Two guardians, and only one of them sits still."],
	"kohaku+toribi": ["First Feather", "It can't fly yet. Neither can the fox. They run."],
	"kohaku+namazubo": ["Lazy River", "Nap on the bank, nap in the bank."],
	"kohaku+kamaita": ["Quick Paw", "You'll feel the breeze. Then you'll see the tail."],
	"kohaku+tsukiusa": ["Harvest Night", "A fox and a rabbit, and nobody running."],
	"hinoko+takosuzume": ["Sky Ember", "Festival night. A spark rides the string."],
	"hinoko+chochinbo": ["Hundred Candles", "Tell one story for every flame."],
	"hinoko+kurohebi": ["Cinder Coil", "Smoke can hold its breath for a very long time."],
	"hinoko+ishikoma": ["Temple Brazier", "The stone dog keeps its paws warm."],
	"hinoko+toribi": ["Twin Hearth", "Each one thinks the other is the brighter."],
	"hinoko+namazubo": ["Low Boil", "The pond is warm tonight. The catfish won't say why."],
	"hinoko+kamaita": ["Fire Whirl", "Feed it air and stand well back."],
	"hinoko+tsukiusa": ["Moon Lantern", "The rabbit asked for a night light."],
	"kappachi+tsuchimaru": ["River Mud", "The best castles are made of it."],
	"kappachi+takosuzume": ["Rain Bringer", "The kite goes up dry and comes down singing."],
	"kappachi+chochinbo": ["Floating Light", "Set it on the water and let it find them."],
	"kappachi+kurohebi": ["Black Eddy", "Where the river turns, something turns with it."],
	"kappachi+ishikoma": ["Mossy Step", "A thousand years of wet paws made this hollow."],
	"kappachi+toribi": ["Dew Wing", "At dawn the grass puts itself out."],
	"kappachi+namazubo": ["Twin Currents", "One swims fast. One is the reason."],
	"kappachi+kamaita": ["Waterfall Edge", "It has been cutting stone since before swords."],
	"tsuchimaru+chochinbo": ["Cave Lamp", "The dark was only shy."],
	"tsuchimaru+kurohebi": ["Old Root", "It was under the mountain before the mountain."],
	"tsuchimaru+ishikoma": ["Twin Boulders", "They have been having the same talk for a hundred years."],
	"tsuchimaru+toribi": ["Warm Stone", "An egg needs two things. Here they are."],
	"tsuchimaru+namazubo": ["Quake Whisker", "When both of them roll over, close the cupboards."],
	"tsuchimaru+kamaita": ["Sandstorm", "The mountain leaves, one grain at a time."],
	"tsuchimaru+tsukiusa": ["Rice Cake Hammer", "The rabbit pounds. The tanuki eats."],
	"takosuzume+chochinbo": ["Night Festival", "Paper loves paper."],
	"takosuzume+kurohebi": ["Storm Ribbon", "Long, dark, and never in one place."],
	"takosuzume+ishikoma": ["Held String", "Somebody has to hold the other end."],
	"takosuzume+toribi": ["Fledgling", "Jump. Something will catch you."],
	"takosuzume+namazubo": ["Skipping Stone", "Air, water, air, water, air."],
	"takosuzume+kamaita": ["Twin Gale", "One draws the line. The other cuts along it."],
	"chochinbo+kurohebi": ["Eyes in the Dark", "Count the lights. Two of them are not lamps."],
	"chochinbo+ishikoma": ["Shrine Path", "Follow the light. Nod to the dog."],
	"chochinbo+toribi": ["Paper Phoenix", "Burn it, and it only folds itself again."],
	"chochinbo+namazubo": ["Night Fishing", "Nothing was caught. It was a lovely night."],
	"chochinbo+kamaita": ["Blown Flame", "It goes out for a blink. That is all it needs."],
	"chochinbo+tsukiusa": ["New Moon Watch", "On the darkest night, they take turns."],
	"kurohebi+ishikoma": ["Gatebreaker", "The dog let the serpent in. Nobody knows why."],
	"kurohebi+toribi": ["Ash Shedding", "Two ways to start over: burn, or wriggle out."],
	"kurohebi+namazubo": ["Deep Whisper", "The bottom of the lake has opinions."],
	"kurohebi+kamaita": ["Nine Bites", "You will count eight."],
	"ishikoma+toribi": ["Sunlit Guardian", "The chick sleeps on its head. It has not moved since spring."],
	"ishikoma+namazubo": ["Keystone", "One holds the land still. One makes it interesting."],
	"ishikoma+kamaita": ["Whetstone", "Every sharp thing has a patient friend."],
	"ishikoma+tsukiusa": ["Moon Gate", "It opens for anyone who knocks politely."],
	"toribi+namazubo": ["Sunken Sun", "It sets in the lake each night, and tickles."],
	"toribi+kamaita": ["Red Swallow", "There and back before the petal lands."],
	"toribi+tsukiusa": ["Eclipse", "For a minute, they share the sky."],
	"namazubo+kamaita": ["Ripple Cut", "The pond closes again as if nothing happened."],
	"namazubo+tsukiusa": ["Tide Dream", "The moon pulls. The catfish snores. The sea decides."],
	"kamaita+tsukiusa": ["Silver Sickle", "The moon is thin tonight, and very sharp."],
}
# The seven. mesh: lg_<k>. shards: how many ring shards Tetsu needs to see first.
const LEGENDS := {
	"hinoko+kappachi": {"k": "steam", "name": "First Steam", "shards": 3, "set": "volcano", "mood": "dusk",
		"riddle": "One would burn the river. One would drown the flame. Sit them in the same bath.",
		"verse": "The first hot spring was an argument that nobody won.",
		"strike": "Thousand Year Bath", "does": "A burst of steam. Heals you and your whole team.",
		"forge": ["Hinoko jumps into the trough. Kappachi jumps in after it.", "The whole forge fills with steam. Somebody is laughing in there.", "The steel comes up wrapped in a cloud, and the cloud stays."]},
	"tsuchimaru+takosuzume": {"k": "mountain", "name": "The Mountain That Flew", "shards": 3, "set": "cliff", "mood": "day",
		"riddle": "The stone dreams of the sky. The kite is tired of strings.",
		"verse": "It went up on a windy day. It is still deciding where to land.",
		"strike": "Falling Peak", "does": "Drops a mountain. The foe loses its next turn.",
		"forge": ["Tsuchimaru sits on the anvil. Takosuzume ties a string to it.", "The anvil lifts. Tetsu keeps hammering, on tiptoe.", "It weighs as much as a hill, until the wind blows."]},
	"kappachi+tsukiusa": {"k": "river", "name": "Moon in the River", "shards": 5, "set": "river", "mood": "night",
		"riddle": "Nobody has ever caught it, and anyone can hold it in a bowl of water.",
		"verse": "Reach for it and it breaks. Wait, and it comes back.",
		"strike": "Drowned Moon", "does": "The foe attacks your reflection. Its next two attacks miss.",
		"forge": ["Kappachi fills a bowl. Tsukiusa bends down and drops the moon in.", "Tetsu strikes the water, and the water rings.", "Lift it out slowly. Most of it is only light."]},
	"hinoko+tsuchimaru": {"k": "kiln", "name": "Heart of the Kiln", "shards": 4, "set": "forge", "mood": "dusk",
		"riddle": "Clay that fears the fire stays mud.",
		"verse": "It cracked on the first night. That is where the light gets out.",
		"strike": "Kiln Burst", "does": "Molten rock from below. Breaks the foe's defence.",
		"forge": ["Tsuchimaru curls up tight. Hinoko climbs inside.", "The clay glows red, then gold, then too bright to look at.", "Something in there is purring."]},
	"takosuzume+tsukiusa": {"k": "string", "name": "The String to the Moon", "shards": 5, "set": "sky", "mood": "night",
		"riddle": "How long a string would you need to fly a kite from the moon?",
		"verse": "Someone up there is holding the other end.",
		"strike": "Moonfall Kite", "does": "Three hits, one after another. Some Bond comes back.",
		"forge": ["Tsukiusa throws the string. It does not come down.", "Takosuzume climbs it, higher than the smoke, higher than the crows.", "A tug from above. The blade slides down the line, still cold from the trip."]},
	"kurohebi+tsukiusa": {"k": "swallowed", "name": "The Swallowed Moon", "shards": 5, "story": true, "set": "cave", "mood": "night",
		"riddle": "One night the serpent ate the moon. Ask the rabbit who lived there if it has forgiven it.",
		"verse": "It is still shining in there. The serpent says it tickles.",
		"strike": "Long Night", "does": "Everything goes dark. Half the damage comes back as health.",
		"forge": ["Tsukiusa looks at Kurohebi for a long time. Then it moves over.", "The fire goes out. Tetsu does not stop. He hammers by ear.", "In the dark, one thin white edge opens like an eye."]},
	"kohaku+naobi": {"k": "kizuna", "name": "Kizuna", "shards": 5, "story": true, "set": "shrine", "mood": "golden",
		"riddle": "It burned the shrine. It was only ever lonely. Who was there that night, and chose to stay?",
		"verse": "The thread that ties you to someone you have not met yet.",
		"strike": "Kizuna", "does": "Every spirit on your team strikes with you, one by one.",
		"forge": ["Kohaku walks up to Naobi, and sits down beside it.", "Nobody lights the fire. It lights itself, white and gold.", "Tetsu puts the hammer down. This one makes itself."]},
}
# Which rings' colours a blade glows with
const GLOW := {"kohaku": Color("#ffb24a"), "hinoko": Color("#ff6a2a"), "kappachi": Color("#5fd0a0"), "tsuchimaru": Color("#e0b050"),
	"takosuzume": Color("#ff8f7a"), "chochinbo": Color("#ffd873"), "kurohebi": Color("#a05aff"), "ishikoma": Color("#a8d0c0"),
	"toribi": Color("#ff7a3c"), "namazubo": Color("#ffd23c"), "kamaita": Color("#7ff0e0"), "tsukiusa": Color("#cfd8ff"), "naobi": Color("#fff0b0")}
var g


# ------------------------------------------------------------------ what a blade is
func key(a: String, b: String) -> String:
	return a + "+" + b if ORDER.find(a) < ORDER.find(b) else b + "+" + a


func is_pair(id: String) -> bool:
	return "+" in id


func real(id: String) -> bool:
	return PAIRS.has(id) or LEGENDS.has(id)


func legend(id: String) -> bool:
	return LEGENDS.has(id)


func two(id: String) -> PackedStringArray:
	return id.split("+")


# The meshes a sword is put together from: one spirit gives the blade, the other the hilt.
func parts(id: String) -> Array:
	if legend(id): return ["lg_" + LEGENDS[id].k]
	var t := two(id)
	var a := ORDER.find(t[0])
	var b := ORDER.find(t[1])
	return ["bl_" + t[0], "hl_" + t[1]] if (a + b) % 2 == 0 else ["bl_" + t[1], "hl_" + t[0]]


func name_of(id: String) -> String:
	return LEGENDS[id].name if legend(id) else PAIRS[id][0]


func verse(id: String) -> String:
	return LEGENDS[id].verse if legend(id) else PAIRS[id][1]


func glow(id: String) -> Color:
	var t := two(id)
	return GLOW[t[0]].lerp(GLOW[t[1]], 0.5)


# The spirit of this kind that you are closest to, or null
func best(sp: String):
	var top = null
	for s in g.G.party + g.G.storage:
		if s.id == sp and (top == null or int(s.get("bp", 0)) > int(top.get("bp", 0))): top = s
	return top


func bond(sp: String) -> int:
	var s = best(sp)
	return g.bond_level(s) if s != null else 0


func stars(id: String) -> int:
	return int(g.G.get("temper", {}).get(id, 0))


# How hard it cuts. It grows as the two spirits grow closer to you.
func strike(id: String) -> float:
	var t := two(id)
	var n := bond(t[0]) + bond(t[1])
	var m := minf(2.6, 1.7 + 0.08 * n) if legend(id) else minf(2.3, 1.35 + 0.09 * n)
	return m * (1.0 + 0.03 * stars(id))


func traits(id: String) -> String:
	var t := two(id)
	return TRAIT[t[0]][1] + " " + TRAIT[t[1]][1]


func gear(id: String) -> Dictionary:
	return {"name": name_of(id), "slot": "blade", "rarity": "LEGEND" if legend(id) else "PAIRED", "about": traits(id), "strike": strike(id)}


func forged(id: String) -> bool:
	return id in g.G.get("gear", [])


func made() -> Array:
	var r := []
	for id in g.G.get("gear", []):
		if is_pair(id): r.append(id)
	return r


func price(id: String) -> int:
	if forged(id): return PRICE_TEMPER
	return PRICE_LEGEND if legend(id) else PRICE


# Every kind of spirit you have with you or resting, in book order
func kinds() -> Array:
	var r := []
	for sp in ORDER:
		if best(sp) != null: r.append(sp)
	return r


# What still stands in the way of forging this one, in plain words
func missing(id: String) -> Array:
	var r := []
	if not real(id): return ["Naobi's light only answers one other."] if "naobi" in id else ["Pick two different spirits."]
	var L := legend(id)
	var want := BOND_LEGEND if L else BOND
	for sp in two(id):
		var s = best(sp)
		var n: String = g.nice(g.SP(sp).name)
		if s == null:
			r.append(n + " isn't with you")
			continue
		if g.bond_level(s) < want: r.append("%s needs Bond %d (now %d)" % [n, want, g.bond_level(s)])
		if L and g.tales.can(s) and g.tales.of(s).ch < 2: r.append(n + "'s tale must take shape first")
	if L:
		if g.shards_count() < LEGENDS[id].shards: r.append("Bring %d ring shards (you have %d)" % [LEGENDS[id].shards, g.shards_count()])
		if LEGENDS[id].get("story", false) and not g.G.flags.story_done: r.append("Not while the Blight still sleeps")
	return r


func keep(id: String, temper: int) -> void:
	if not forged(id): g.G.gear.append(id)
	if not g.G.has("temper"): g.G.temper = {}
	g.G.temper[id] = maxi(stars(id), temper)


func fix_save() -> void:
	if not g.G.has("temper"): g.G.temper = {}
	for k in g.G.temper: g.G.temper[k] = int(g.G.temper[k])


# ------------------------------------------------------------------ in a fight
func worn() -> String:
	var id: String = str(g.G.get("equip", {}).get("blade", ""))
	return id if is_pair(id) else ""


func has(sp: String) -> bool:
	return sp in two(worn()) if worn() != "" else false


func ready_fight() -> void:
	for k in [["burn", 0], ["miss", 0], ["stun", false], ["held", false], ["risen", false], ["pops", []], ["legend", null]]:
		g.B[k[0]] = k[1]


func new_foe() -> void:
	g.B.burn = 0
	g.B.miss = 0
	g.B.stun = false


# A few words that float up over somebody
func pop(at: String, t: String, c := Color("#ffe9a8")) -> void:
	g.B.pops.append({"at": at, "t": t, "c": c, "start": g.frame})
	while g.B.pops.size() > 6: g.B.pops.pop_front()


# Does the worn blade carry a ring that the foe is weak to?
func strong(foe: String) -> bool:
	if worn() == "": return false
	for sp in two(worn()):
		if float(g.D.chart.get(g.SP(sp).ring, {}).get(g.SP(foe).ring, 1)) > 1.0: return true
	return false


# Before the cut lands: how much harder it hits
func cut() -> Dictionary:
	var m := 1.0
	var big := false
	if strong(g.B.enemy.id):
		m *= 1.5
		big = true
		pop("foe", "Strong", Color("#9be86a"))
	if has("kamaita") and randf() < 0.3:
		m *= 2.0
		big = true
		pop("foe", TRAIT.kamaita[0] + "!", GLOW.kamaita)
	return {"m": m, "big": big}


func strike_bond(n: float) -> float:
	return n + 12.0 if has("kohaku") else n


func heal_you(n: float, t: String, c: Color) -> void:
	var was: int = g.G.sam.hp
	g.G.sam.hp = mini(g.sam_max(), was + maxi(1, int(n)))
	if g.G.sam.hp > was:
		pop("sam", t, c)
		await g.animate_hp("sam")


# After a Strike lands
func after_cut(dmg: float) -> void:
	if worn() == "": return
	if has("kurohebi"): await heal_you(dmg * 0.25, TRAIT.kurohebi[0], GLOW.kurohebi)
	if g.B.enemy.hp <= 0: return
	if has("takosuzume") and randf() < 0.45:
		pop("foe", TRAIT.takosuzume[0], GLOW.takosuzume)
		await g.lunge("sam")
		await g.hit_foe(maxi(1, int(dmg * 0.4)), false)
		if g.B.enemy.hp <= 0: return
	if has("hinoko") and g.B.burn == 0:
		g.B.burn = 2
		pop("foe", "Burning", GLOW.hinoko)
	if has("chochinbo") and g.B.miss == 0 and randf() < 0.3:
		g.B.miss = 1
		pop("foe", "Dazzled", GLOW.chochinbo)
	if has("namazubo") and not g.B.stun and randf() < 0.22:
		g.B.stun = true
		pop("foe", "Stunned", GLOW.namazubo)


func counter_mul() -> float:
	return 1.5 if has("tsukiusa") else 1.0


func guard_mul() -> float:
	return 0.3 if has("tsuchimaru") else 0.5


func guarded() -> void:
	if has("tsuchimaru"): pop("sam", TRAIT.tsuchimaru[0], GLOW.tsuchimaru)
	if has("kappachi"): await heal_you(g.sam_max() * 0.14, TRAIT.kappachi[0], GLOW.kappachi)


# The foe is about to attack. True when it never lands.
func foe_stopped() -> bool:
	if g.B.stun:
		g.B.stun = false
		await g.say(g.foe_label() + " is still shaking. It can't move!")
		return true
	return false


func foe_misses() -> bool:
	if g.B.miss <= 0: return false
	g.B.miss -= 1
	await g.lunge("foe")
	await g.say(g.foe_label() + (" bites the moon's reflection and misses!" if g.B.get("mirror", false) else " is dazzled and misses!"))
	return true


# You would fall: does the blade hold you up?
func hold_on() -> bool:
	if g.B.held or not has("ishikoma"): return false
	g.B.held = true
	pop("sam", TRAIT.ishikoma[0] + "!", GLOW.ishikoma)
	return true


# A spirit has fallen: does the blade raise it?
func rise() -> bool:
	if g.B.risen or not has("toribi"): return false
	g.B.risen = true
	var me: Dictionary = g.B.party[g.B.me]
	pop("me", TRAIT.toribi[0] + "!", GLOW.toribi)
	g.B.fx = {"id": "up", "ring": "fire", "from": "me", "to": "me", "start": g.frame, "len": 40}
	g.sfx("heal")
	await g.wait(40)
	g.B.fx = null
	me.hp = maxi(1, g.max_hp(me) * 3 / 10)
	g.B.me_act = "cheer"
	await g.animate_hp("me")
	await g.say(g.name_of(me) + " gets back up in a whirl of warm feathers!")
	return true


# When everyone has moved
func turn_end() -> void:
	if g.B.enemy.hp > 0 and g.B.burn > 0:
		g.B.burn -= 1
		pop("foe", "Burning", GLOW.hinoko)
		g.B.foe_act = "hurt"
		g.sfx("hit")
		g.B.enemy.hp = maxi(0, g.B.enemy.hp - maxi(1, g.max_hp(g.B.enemy) / 12))
		await g.animate_hp("foe")
	if has("naobi") and g.B.enemy.hp > 0 and g.G.sam.hp > 0:
		var me: Dictionary = g.B.party[g.B.me]
		if me.hp > 0 and me.hp < g.max_hp(me):
			me.hp = mini(g.max_hp(me), me.hp + maxi(1, g.max_hp(me) / 12))
			pop("me", TRAIT.naobi[0], GLOW.naobi)
			await g.animate_hp("me")
		await heal_you(g.sam_max() / 12.0, TRAIT.naobi[0], GLOW.naobi)


# ------------------------------------------------------------------ a legend's own strike
# The other spirit of the pair, when a legend is worn and one of its two stands with you
func mate() -> String:
	var id := worn()
	if id == "" or not legend(id) or g.B.party.size() <= g.B.me: return ""
	var t := two(id)
	var me: String = g.B.party[g.B.me].id
	if me == t[0] and best(t[1]) != null: return t[1]
	if me == t[1] and best(t[0]) != null: return t[0]
	return ""


func strike_name() -> String:
	return LEGENDS[worn()].strike if mate() != "" else "Kizuna Strike"


func legend_strike() -> void:
	var id := worn()
	var L: Dictionary = LEGENDS[id]
	var me: Dictionary = g.B.party[g.B.me]
	var other := mate()
	g.B.bond = 0
	g.B.bond_show = 0.0
	g.B.bond_told = false
	await g.bond_gain(me, 4, true)
	var o = best(other)
	await g.bond_gain(o, 2, true)
	g.B.legend = {"k": L.k, "mate": other, "form": g.tales.form(o), "start": g.frame, "name": L.strike}
	g.sfx("levelup")
	await g.say(g.name_of(me) + " and " + g.SP(other).name + " leap into " + L.name + "!")
	g.B.sam_act = "strike"
	g.B.me_act = "strike"
	await g.wait(10)
	var length := 210 if L.k == "kizuna" else 160
	g.B.fx = {"id": "leg_" + L.k, "ring": g.SP(me.id).ring, "from": "sam", "to": "foe", "start": g.frame, "len": length}
	for i in length:
		if i in [length * 6 / 11, length * 8 / 11]:
			g.flash = 5
			g.sfx("blade")
		await g.tick
	g.B.fx = null
	g.B.legend = null
	var rings := [g.SP(me.id).ring, g.SP(other).ring]
	var mult := 1.0
	for r in rings: mult = maxf(mult, float(g.D.chart.get(r, {}).get(g.SP(g.B.enemy.id).ring, 1)))
	var atk: float = (g.stat_of(me, "atk") + g.stat_of(o, "atk")) * 0.5 * g.stage_mul(maxi(0, g.B.me_stage.atk))
	var dmg: float = g.base_damage(me.lv, atk, 115, g.stat_of(g.B.enemy, "def") * g.stage_mul(g.B.foe_stage.def)) * 1.95 * mult * (0.9 + randf() * 0.1)
	if mult > 1: pop("foe", "Strong", Color("#9be86a"))
	var before: int = g.B.enemy.hp
	if L.k == "string":
		for part in [0.32, 0.32, 0.4]:
			if g.B.enemy.hp > 0: await g.hit_foe(maxi(1, int(dmg * part)), true)
	else:
		await g.hit_foe(maxi(1, int(dmg * (1.0 if L.k != "kizuna" else 0.85 + 0.08 * _standing()))), true)
	var dealt: int = before - g.B.enemy.hp
	match L.k:
		"steam":
			for s in g.B.party: if s.hp > 0: s.hp = mini(g.max_hp(s), s.hp + g.max_hp(s) * 2 / 5)
			await g.animate_hp("me")
			await heal_you(g.sam_max() * 0.4, "Warm through", GLOW.kappachi)
			await g.say("Warm steam rolls over your whole team.")
		"mountain":
			if g.B.enemy.hp > 0:
				g.B.stun = true
				await g.say(g.foe_label() + " is under a mountain. It loses its next turn!")
		"river":
			if g.B.enemy.hp > 0:
				g.B.miss = 2
				g.B.mirror = true
				await g.say(g.foe_label() + " can't tell you from your reflection.")
		"kiln":
			if g.B.enemy.hp > 0:
				g.B.foe_stage.def = maxi(-6, g.B.foe_stage.def - 2)
				g.B.burn = 2
				await g.say(g.foe_label() + "'s defence cracks wide open!")
		"string":
			await g.add_bond(35)
		"swallowed":
			me.hp = mini(g.max_hp(me), me.hp + maxi(1, dealt / 4))
			await g.animate_hp("me")
			await heal_you(maxf(dealt / 2.0, g.sam_max() * 0.2), "Moonlight", GLOW.kurohebi)
			await g.say("The dark gives back what it took.")
		"kizuna":
			for s in g.B.party: if s.hp > 0: await g.bond_gain(s, 1, true)
			await g.say("Everyone who ever stood beside you is standing beside you.")
	if g.B.enemy.hp <= 0: g.tales.finished()


func _standing() -> int:
	var n := 0
	for s in g.B.party: if s.hp > 0: n += 1
	return n


# ------------------------------------------------------------------ Tetsu's forge
# What each spirit does at the anvil when it isn't part of a legend
const POUR := {
	"kohaku": "Kohaku breathes on the steel, and it turns amber.",
	"hinoko": "Hinoko curls around the blade until it glows.",
	"kappachi": "Kappachi tips a little water from its head. The steel sighs.",
	"tsuchimaru": "Tsuchimaru packs the edge in warm clay.",
	"takosuzume": "Takosuzume fans the coals with both wings.",
	"chochinbo": "Chochinbo leans in and lends the steel its light.",
	"kurohebi": "Kurohebi winds around the blade once, and lets go.",
	"ishikoma": "Ishikoma puts one heavy paw on the anvil to hold it still.",
	"toribi": "Toribi drops a single feather in the fire.",
	"namazubo": "Namazubo yawns, and a spark runs down the edge.",
	"kamaita": "Kamaita whirls past. The edge is suddenly much thinner.",
	"tsukiusa": "Tsukiusa pounds the steel like rice cake.",
}
const BEAT := 64          # how long a ring takes to close on the anvil
const PERFECT := 6
const GOOD := 13


func smith(_n: Dictionary) -> void:
	var F: Dictionary = g.G.flags
	if not F.get("smith_met", false):
		F.smith_met = true
		await g.say(["TETSU: That sword of yours is one person's sword. Boring.",
			"TETSU: Bring me two spirits who trust you. I'll forge them into one blade.",
			"TETSU: Every pair makes a different sword. Some of them, nobody has seen in a hundred years."])
	while true:
		var c: int = await g.choose(["PAIR", "BLADES", "ASK", "LEAVE"], {"kind": "list", "title": "Tetsu's forge", "mon": true, "rows": [
			{"t": "Pair two spirits", "sub": "Forge the sword only they can make", "i": "sword", "c": "red"},
			{"t": "Your paired blades", "sub": "%d of %d forged" % [made().size(), PAIRS.size() + LEGENDS.size()], "i": "book", "c": "gold"},
			{"t": "How does it work?", "sub": "Tetsu explains", "i": "talk", "c": "wind"},
			{"t": "Leave", "i": "back", "c": "earth"}]})
		g.card = null
		match c:
			0: await pairing()
			1: await rack()
			2: await g.say(["TETSU: A paired blade cuts with both spirits' rings, and does what both of them do.",
				"TETSU: The closer they are to you, the harder it hits. They don't have to be on your team.",
				"TETSU: Hit the steel just right while we work, and it comes out better. I'll temper it again for %d mon." % PRICE_TEMPER,
				"TETSU: And seven of the pairs are legends. Read the riddles in your blade book."])
			_: break


func pairing() -> void:
	var m := {"kind": "pair", "title": "Pair two spirits", "items": kinds(), "sel": [], "row": 0, "go": "", "tap": -1, "nope": -99}
	m.merge({"rows": [], "cols": 4, "cur": 0, "cancel": true, "mon": true, "note": "", "pick": -1, "scroll": 0.0, "born": g.frame, "look": -1})
	g.menus.append(m)
	g.sfx("select")
	while true:
		await g.tick
		if g.menus[-1] != m: continue
		m.cols = 4 if g.ui.wide else 5
		var n: int = m.items.size()
		var was := [m.cur, m.row]
		if m.row == 1:
			if g.is_pressed("up") or g.is_pressed("left"): m.row = 0
		else:
			if g.is_pressed("up") and m.cur >= m.cols: m.cur -= m.cols
			if g.is_pressed("down"):
				if m.cur + m.cols < n: m.cur += m.cols
				elif m.sel.size() == 2: m.row = 1
			if g.is_pressed("left") and m.cur > 0: m.cur -= 1
			if g.is_pressed("right"):
				if m.cur < n - 1 and (m.cur + 1) % m.cols != 0 or m.sel.size() < 2: m.cur = mini(m.cur + 1, n - 1)
				else: m.row = 1
		if was != [m.cur, m.row]: g.sfx("blip")
		var touched := -1
		if m.pick >= 0:
			touched = m.pick
			m.cur = m.pick
			m.row = 0
			m.pick = -1
		elif g.is_pressed("a"):
			if m.row == 0: touched = m.cur
			else: m.go = "forge"
		if touched >= 0:
			var sp: String = m.items[touched]
			if sp in m.sel: m.sel.erase(sp)
			else:
				if m.sel.size() == 2: m.sel.pop_back()
				m.sel.append(sp)
				if m.sel.size() == 2: m.row = 1
			g.sfx("select")
		if g.any_pressed(["b", "start"]):
			g.sfx("blip")
			if m.sel.is_empty(): break
			m.sel.pop_back()
			m.row = 0
		if m.go == "forge":
			m.go = ""
			if m.sel.size() < 2: continue
			var id := key(m.sel[0], m.sel[1])
			var cost := price(id)
			if not missing(id).is_empty() or g.G.mon < cost:
				m.nope = g.frame
				g.sfx("bump")
				continue
			g.menus.erase(m)
			g.G.mon -= cost
			await scene(id)
			m.sel = []
			m.row = 0
			m.born = g.frame
			g.menus.append(m)
	g.menus.erase(m)


# The two spirits, the fire, and three blows of the hammer.
func scene(id: String) -> void:
	var t := two(id)
	var again := forged(id)
	var L: Dictionary = LEGENDS.get(id, {})
	g.forge = {"id": id, "a": t[0], "b": t[1], "k": L.get("k", ""), "set": L.get("set", "forge") if not again else "forge", "mood": L.get("mood", "dusk") if not again else "dusk",
		"phase": "in", "start": g.frame, "hit": 0, "beat": -1, "grades": [], "spark": -99, "blade": 0.0, "again": again, "forms": [_form(t[0]), _form(t[1])]}
	var F: Dictionary = g.forge
	await _fade(true)
	g.mode = "forge"
	g.bgm("")
	await g.tick
	await g.tick
	await _fade(false)
	var lines: Array = L.get("forge", [])
	if again: lines = ["TETSU: Again? Good. Keep your eye on the ring."]
	elif lines.is_empty(): lines = [POUR[t[0]], POUR[t[1]], "TETSU: Last one. Make it count."]
	for i in 3:
		F.phase = "pour"
		F.start = g.frame
		if i < lines.size(): await g.say(lines[i])
		if i == 0 and not g.G.flags.get("forge_tip", false):
			g.G.flags.forge_tip = true
			await g.say("Press when the ring closes on the steel.")
		F.phase = "beat"
		F.beat = g.frame
		var off := 99
		while g.frame - F.beat < BEAT + GOOD + 4:
			await g.tick
			if g.any_pressed(["a", "b", "k1", "k2", "k3", "k4"]):
				off = absi(g.frame - F.beat - BEAT)
				break
		var grade := 2 if off <= PERFECT else (1 if off <= GOOD else 0)
		F.grades.append(grade)
		F.phase = "ring"
		F.start = g.frame
		F.spark = g.frame
		F.hit = i + 1
		g.flash = 5 if grade == 2 else 2
		g.sfx("chest" if grade == 2 else "blade")
		await g.wait(48)
	F.phase = "born"
	F.start = g.frame
	g.sfx("heal")
	await g.wait(40)
	g.flash = 14
	g.sfx("levelup" if L.is_empty() else "catch")
	F.phase = "show"
	F.start = g.frame
	keep(id, F.grades.count(2))
	g.B = null
	await g.wait(70)
	await g.wait_press(["a", "b", "start"])
	await _fade(true)
	g.forge = null
	g.mode = "world"
	g.bgm(g.region_music())
	await g.tick
	await _fade(false)
	if g.G.equip.get("blade", "") != id and await g.yes_no("Carry " + name_of(id) + " now?", "Carry it", "Later"):
		g.G.equip.blade = id
	g.save_game()


func _form(sp: String) -> String:
	var s = best(sp)
	return g.tales.form(s) if s != null else ""


func _fade(out: bool) -> void:
	for i in 14:
		g.fade = (i + 1) / 14.0 if out else 1.0 - (i + 1) / 14.0
		await g.tick
	if not out: g.fade = 0.0


# Every blade you have made, and the seven riddles
func rack(at := "") -> void:
	var ids: Array = LEGENDS.keys()
	for id in PAIRS: if forged(id): ids.append(id)
	await g.browse({"kind": "rack", "title": "Paired blades", "items": ids, "cols": 4 if g.ui.wide else 5, "cur": maxi(0, ids.find(at if at != "" else worn()))})


# ------------------------------------------------------------------ after the story
func legends_made() -> int:
	var n := 0
	for id in made(): if legend(id): n += 1
	return n


# Kaito waits at the forge for the fair duel he promised.
func rematch(k: Dictionary) -> void:
	await g.say(["KAITO: You came. I didn't bring the Blight this time. Only friends.",
		"KAITO: No rings. No shrine. Just you and me."])
	var res: String = await g.battle({"team": g.make_team([["kurohebi", 32], ["toribi", 32], ["kamaita", 32]]), "kind": "duel", "name": "KAITO", "trainer": true})
	if res != "win": return
	await g.say(["KAITO: Ha! That was the best duel of my life.",
		"KAITO: Kurohebi won't stop looking at you. I think it liked losing to you better than winning with me.",
		"KAITO: Take care of it. It's scared of the dark. Don't tell it I told you."])
	g.sfx("catch")
	g.add_spirit(g.make_spirit("kurohebi", 32))
	g.G.flags.kaito_free = true
	await g.say(["KUROHEBI joined you!", "TETSU: A serpent like that, and a rabbit off the moon. Now there's a sword I'd like to see."])
	await g.npc_walk(k, "down", 3, 2)
	k.hidden = true
	g.save_game()


# Something small is still sitting at the ring shrine in Komori.
func last_light(n: Dictionary) -> void:
	await g.say(["It's MAGATSU. It's much smaller now, and very tired.", "KOHAKU walks up to it. It backs away until there's nowhere left to go."])
	if not await g.yes_no("It wants to fight. Let it?", "Stand with it", "Not yet"): return
	var res: String = await g.battle({"enemy": g.make_spirit("magatsu", 34), "kind": "guardian", "name": "MAGATSU"})
	if res != "win": return
	g.G.flags.naobi_free = true
	n.hidden = true
	g.flash = 14
	g.sfx("catch")
	await g.say(["The mask cracks down the middle. Behind it, something white and gold is blinking at you.",
		"It never wanted the rings. It wanted somebody to stay the night."])
	g.add_spirit(g.make_spirit("naobi", 34))
	await g.say(["NAOBI joined you!", "KOHAKU has already fallen asleep against it."])
	g.save_game()
