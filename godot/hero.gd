# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# You: the pieces, colours and extras you can put together for your own samurai.
# A look is a small dictionary of names, kept with the saved game.
class_name Hero
extends RefCounted

const ROWS := ["skin", "face", "eyes", "hair", "tone", "outfit", "cloth", "sash", "wear", "mark"]
const TITLES := {"skin": "Skin", "face": "Face", "eyes": "Eyes", "hair": "Hair", "tone": "Hair colour", "outfit": "Outfit", "cloth": "Clothes colour", "sash": "Sash and cord", "wear": "Wearing", "mark": "Face marks"}
const FIRST := {"skin": "peach", "face": "bright", "eyes": "amber", "hair": "ponytail", "tone": "ink", "outfit": "samurai", "cloth": "indigo", "sash": "red", "wear": "", "mark": ""}

# The colours the pieces were painted in; yours are mixed in over them.
const BASE := ["", "#fdd2b8", "#a8a4ac", "#b9b9b9", "#e8e8e8", "#b8b8b8", "#b7b7b7", "#b6b6b6"]
# every choice: its key, what it is called, and its colours
const SKIN := [["porcelain", "Porcelain", "#ffe3d3"], ["peach", "Peach", "#fdd2b8"], ["honey", "Honey", "#f3bd97"], ["sand", "Sand", "#d9a17c"], ["amber", "Amber", "#b78766"], ["chestnut", "Chestnut", "#9c674a"], ["umber", "Umber", "#7b4d37"], ["ebony", "Ebony", "#5a382b"]]
const TONE := [["ink", "Ink", "#2d2733"], ["bark", "Bark", "#5a3a2c"], ["chestnut", "Chestnut", "#8a4a2e"], ["copper", "Copper", "#c9602f"], ["wheat", "Wheat", "#e0b264"], ["straw", "Pale straw", "#f0dcae"], ["silver", "Silver", "#c9ccd8"], ["snow", "Snow", "#f3f1f4"], ["cherry", "Cherry", "#ef9db4"], ["crimson", "Crimson", "#b8323c"], ["moss", "Moss", "#5f8a55"], ["river", "River", "#3f7fae"], ["wisteria", "Wisteria", "#8a72c4"], ["night", "Night blue", "#35427e"]]
# eyes are painted in the picture sheet: how many cells over and down from the first
const EYES := [["amber", "Amber brown", "#a2592b", 0, 0], ["night", "Night", "#3a3448", -1, 3], ["ash", "Ash grey", "#7c8796", 6, 2], ["ocean", "Ocean", "#2f6fd0", -1, 1], ["teal", "Teal", "#1f9a98", 3, 0], ["leaf", "Leaf", "#4f9a3a", 2, 0], ["gold", "Gold", "#e0a52a", 6, 0], ["violet", "Violet", "#8455c8", 5, 0], ["rose", "Rose", "#e0608c", 0, 1], ["ember", "Ember", "#c93a2e", 1, 0]]
# clothes: coat, trim, trousers
const CLOTH := [["indigo", "Indigo", "#2747a0", "#fbf3e2", "#3f4878"], ["scarlet", "Scarlet", "#c23a34", "#fbf0dc", "#46424f"], ["pine", "Pine", "#2f7552", "#f6efd8", "#4a5142"], ["sunflower", "Sunflower", "#eab23c", "#fff6e0", "#6e4a38"], ["plum", "Plum", "#6d4596", "#f3e6f4", "#40386a"], ["cherry", "Cherry", "#ee9fb2", "#fffaf4", "#96587a"], ["sky", "Sky", "#6fb4dc", "#fbfbf4", "#4a6a9a"], ["persimmon", "Persimmon", "#e07a34", "#fdf1da", "#5a4640"], ["snow", "Snow", "#f2ece2", "#c9d6e4", "#7f8fae"], ["ink", "Ink", "#3a3a48", "#d9d2c6", "#2c2b36"], ["tea", "Tea", "#a27a54", "#f4e8d0", "#665844"], ["mint", "Mint", "#8fcfae", "#fffbea", "#5f8078"]]
# sash, and the cords that tie hair and sword
const SASH := [["red", "Red", "#cf3329", "#e0392d"], ["gold", "Gold", "#e2a52e", "#f0b93a"], ["white", "White", "#f4eee2", "#fbf6ec"], ["black", "Black", "#35323e", "#4a4656"], ["blue", "Blue", "#2f62b8", "#3f7ad4"], ["green", "Green", "#3a8a5a", "#4aa86c"], ["purple", "Purple", "#7a4aa8", "#9060c4"], ["pink", "Pink", "#e8809c", "#f294ac"], ["orange", "Orange", "#e8782c", "#f58c3c"], ["teal", "Teal", "#2a8f94", "#38aeb0"]]
const FACE := [["bright", "Bright"], ["gentle", "Gentle"], ["cheery", "Cheery"], ["graceful", "Graceful"], ["sharp", "Sharp"], ["sleepy", "Sleepy"]]
const HAIR := [["ponytail", "Ponytail"], ["short", "Short"], ["spiky", "Spiky"], ["swept", "Swept"], ["curls", "Curls"], ["bob", "Bob"], ["long", "Long"], ["twin", "Twin tails"], ["braid", "Braid"], ["buns", "Two buns"], ["knot", "Topknot"]]
const OUTFIT := [["samurai", "Samurai"], ["kimono", "Kimono"], ["traveler", "Traveler"], ["festival", "Festival"], ["armor", "Armor"]]
const WEAR := [["", "Nothing"], ["headband", "Headband"], ["flower", "Hair flower"], ["glasses", "Glasses"], ["scarf", "Scarf"], ["earrings", "Earrings"]]
const MARK := [["", "None"], ["freckles", "Freckles"], ["plaster", "Plaster"], ["scar", "Scar"], ["fox", "Fox paint"]]
const ALL := {"skin": SKIN, "face": FACE, "eyes": EYES, "hair": HAIR, "tone": TONE, "outfit": OUTFIT, "cloth": CLOTH, "sash": SASH, "wear": WEAR, "mark": MARK}
const SWATCH := ["skin", "eyes", "tone", "cloth", "sash"]   # rows of colours, not of things

const TALL := 1.629        # how high your head reaches, whatever your hair does

static var look := FIRST.duplicate()     # the one you are wearing now, for everything that draws you


static func first() -> Dictionary:
	return FIRST.duplicate()


static func at(row: String, key) -> int:
	for i in ALL[row].size(): if ALL[row][i][0] == key: return i
	return -1


# Whatever a save says, only known pieces are ever put on.
static func clean(v) -> Dictionary:
	var out := first()
	if v is Dictionary:
		for k in ROWS: if v.get(k) is String and at(k, v[k]) >= 0: out[k] = v[k]
	return out


static func word(look: Dictionary, row: String) -> String:
	return ALL[row][maxi(at(row, look.get(row, "")), 0)][1]


static func surprise() -> Dictionary:
	var o := first()
	for k in ROWS: o[k] = ALL[k][randi() % ALL[k].size()][0]
	if randf() < 0.45: o.wear = ""
	if randf() < 0.55: o.mark = ""
	return o


static func _of(row: String, look: Dictionary) -> Array:
	return ALL[row][maxi(at(row, look.get(row, "")), 0)]


static func pieces(look: Dictionary) -> Array:
	var o := ["o_" + look.outfit, "f_" + look.face, "h_" + look.hair]
	if look.wear != "": o.append("x_%s_%s" % [look.wear, look.hair] if look.wear in ["headband", "flower"] else "x_" + look.wear)
	if look.mark != "": o.append("mk_%s_%s" % [look.mark, look.face])
	return o


static func skin_of(look: Dictionary) -> Color:
	return Color(_of("skin", look)[2])


static func paint(mat: ShaderMaterial, look: Dictionary) -> void:
	var c := _of("cloth", look)
	var s := _of("sash", look)
	var want := ["", _of("skin", look)[2], _of("tone", look)[2], c[2], c[3], s[2], c[4], s[3]]
	var z := PackedVector3Array([Vector3.ONE])
	for i in range(1, 8):
		var a := Color(want[i]).srgb_to_linear()
		var b := Color(BASE[i]).srgb_to_linear()
		z.append(Vector3(a.r / b.r, a.g / b.g, a.b / b.b))
	z.append(Vector3.ONE)
	mat.set_shader_parameter("zc", z)
	var e := _of("eyes", look)
	mat.set_shader_parameter("iris_uv", Vector2(e[3] * 0.125, e[4] * 0.1875))
	mat.set_shader_parameter("lidc", skin_of(look))
