# Kizuna: Spirits of Komori. (c) 2026 Prisinisim. All rights reserved.
# On the web the game comes in two parts. The first holds the title, your look and the calm day in Komori.
# The page fetches the second while you play that, and the game takes it in before anything needs it.
extends RefCounted

const PART := "/tmp/rest.pck"          # where the page puts it
const SIGN := "res://art/map_tenku.webp"

var g
var have := false


func _init(game) -> void:
	g = game
	have = ResourceLoader.exists(SIGN)


# Nothing to do when all of it is here, as on a computer or a phone app.
func wait() -> void:
	if have or not OS.has_feature("web"): return
	var m = g.ui.main
	var shown := false
	while true:
		var v = JavaScriptBridge.eval("window.kzRest === undefined ? 1 : window.kzRest", true)
		var part := float(v) if v is float or v is int else 0.0
		if part >= 1.0:
			if ProjectSettings.load_resource_pack(PART) and ResourceLoader.exists(SIGN): break
			JavaScriptBridge.eval("window.kzRestGo && window.kzRestGo()", true)
		if not shown:
			shown = true
			m.veil = 1.0
			JavaScriptBridge.eval("window.kzSpin && window.kzSpin(1)", true)
		m.veil_name = "The rest of the world"
		m.veil_note = "On its way, %d%%" % int(part * 100.0)
		for i in 10: await g.tick
	have = true
	for n in Actor.meshes.keys(): if Actor.meshes[n] == null: Actor.meshes.erase(n)
	if shown:
		m.veil = 0.0
		m.veil_note = ""
		JavaScriptBridge.eval("window.kzSpin && window.kzSpin(0)", true)
