# how the picture's size follows three kinds of device: godot res://tool/speed.tscn
extends Node
func _ready() -> void:
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(1.5).timeout
	m.set_process(false)
	for k in ["fast", "held to 30", "slow, smaller helps", "far too slow", "fast with hitches", "held to 30, then hot"]:
		m.game.picture = -1
		m.ui.quality = 1
		m.apply_quality()
		var o := []
		for i in 4000:
			var e: float = m.ease_off
			var d := 1.0 / 60.0
			if k == "held to 30": d = 1.0 / 30.0
			elif k == "slow, smaller helps": d = maxf(1.0 / 60.0, 0.030 * (0.3 + 0.7 * e))
			elif k == "far too slow": d = 0.075 * (0.3 + 0.7 * e) * (1.0 if m.ui.quality > 0 else 0.6)
			elif k == "fast with hitches" and i % 50 == 0: d = 0.6
			elif k == "held to 30, then hot": d = 1.0 / 30.0 if i < 1500 else maxf(1.0 / 30.0, 0.050 * (0.3 + 0.7 * e))
			m._keep_up(d)
			if i % 500 == 499: o.append([snappedf(m.ease_off, 0.01), m.ui.quality])
		print("print ", k, " ", o)
	get_tree().quit()
