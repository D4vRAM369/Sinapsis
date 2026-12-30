extends SceneTree

const Fx = preload("res://nmda_fx.gd")


func _initialize() -> void:
	var fx := Fx.new()
	for partner in ["D-Serina", "Glicina"]:
		for pair in [["Glutamato", partner], [partner, "Glutamato"]]:
			fx.reset()
			fx.hit(pair[0])
			fx.advance(1.9)
			assert(not fx.linked)
			fx.hit(pair[1])
			assert(fx.linked)
			fx.advance(0.2)
			fx.hit(partner)
			assert(fx.age >= 0.2)
			fx.advance(1.0)
			assert(not fx.linked)
	fx.reset()
	fx.hit("Glicina")
	fx.hit("D-Serina")
	assert(not fx.linked)
	fx.advance(2.1)
	fx.hit("Glutamato")
	assert(not fx.linked)
	fx.hit("Glicina")
	assert(fx.linked and not fx.has_jump())
	fx.third = Vector2.RIGHT
	assert(fx.has_jump())
	fx.free()
	print("OK: NMDA, dos órdenes, alternativas, caducidad y salto opcional")
	quit()
