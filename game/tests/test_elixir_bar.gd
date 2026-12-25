# Barra de elixir E3 · Líquido: el nivel no engaña, no se sale del tubo y marca el coste de la carta elegida.
extends SceneTree

const Cards = preload("res://cards.gd")


func _process(_delta: float) -> bool:
	var m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)
	for time in [200.0, 30.0]:   # normal y último minuto, con el «×2» al lado
		m.time_left = time
		var bar: Rect2 = m.elixir_bar()
		assert(m.elixir_rect().encloses(bar), "el tubo cabe en su fila")
		assert(bar.size.x >= 200.0, "se lee también junto a la pausa: %s" % bar)
		for amount in [0.0, 0.05, 0.3, 1.0, 4.5, 9.9, 10.0]:
			for t in [0.0, 0.4, 1.3]:
				var shape: PackedVector2Array = m.liquid_shape(bar, amount, t)
				if amount == 0.0:
					assert(shape.is_empty(), "sin elixir no hay líquido")
					continue
				var right := -INF
				for p in shape:
					assert(bar.grow(0.5).has_point(p), "el líquido no se sale: %s" % p)
					right = maxf(right, p.x)
				var expected: float = bar.position.x + bar.size.x * amount / m.ELIXIR_MAX
				assert(absf(right - expected) <= 4.0, "con %.2f llega a %.1f y no a %.1f" % [amount, right, expected])
	m.selected = -1
	assert(m.elixir_need() == 0.0, "sin carta elegida no se marca coste")
	for slot in 4:
		m.selected = slot
		assert(is_equal_approx(m.elixir_need() * m.ELIXIR_MAX, Cards.LIST[m.hand[slot]].cost), "marca lo que cuesta la carta elegida")
	print("OK: barra de elixir líquida, sin salirse del tubo y con el coste de la carta elegida")
	quit()
	return true
