# Las unidades no se tapan en los carriles: se aparta el dibujo, nunca la posición del combate.
extends SceneTree

const Cards = preload("res://cards.gd")
const Unit = preload("res://unit.gd")
const DT := 1.0 / 60.0


func _unit(card: int, pos: Vector2) -> Node2D:
	var u := Unit.new()
	u.setup(Cards.LIST[card])
	u.position = pos
	root.add_child(u)
	return u


func _initialize() -> void:
	# Dos en el mismo sitio: se abren, despacio y sin mover la posición real
	var a := _unit(3, Vector2(180, 700))
	var b := _unit(2, Vector2(180, 700))
	for i in 90:
		var before: float = a._shift
		Unit.spread([a, b], DT)
		assert(absf(a._shift - before) <= Unit.SPREAD_SPEED * DT + 0.01, "se aparta de golpe")
	var gap: float = absf(a._shift - b._shift)
	assert(gap > 30.0, "siguen tapándose: %.1f px" % gap)
	assert(a.position == Vector2(180, 700) and b.position == Vector2(180, 700), "el combate no se mueve")

	# Una vez abiertas, no tiemblan aunque el combate las empuje a un lado y a otro
	var side := signf(a._shift - b._shift)
	for i in 120:
		a.position.x = 180.0 + (1.0 if i % 2 else -1.0)
		Unit.spread([a, b], DT)
		assert(signf(a.position.x + a._shift - b.position.x - b._shift) == side, "se intercambian de lado")

	# Al quedarse sola o lejos, vuelve a su sitio
	b.position.y = 300
	for i in 90:
		Unit.spread([a, b], DT)
	assert(absf(a._shift) < 2.0, "sola vuelve a su sitio")

	# En el borde de la pantalla y en un barullo grande no se sale del límite
	var crowd: Array = []
	for i in 12:
		crowd.append(_unit(i, Vector2(20, 700 + i)))
	for i in 180:
		Unit.spread(crowd, DT)
	for u in crowd:
		assert(absf(u._shift) <= Unit.SPREAD_MAX + 0.01, "demasiado lejos de su posición real")
		assert(u.position.x + u._shift >= 19.9, "se sale de la pantalla")

	# Tampoco sola: invocada junto al borde, se ve entera (las más anchas, hasta donde deja SPREAD_MAX)
	for card in Cards.LIST.size():
		for x in [30.0, 690.0]:
			var lone := _unit(card, Vector2(x, 700))
			for i in 60:
				Unit.spread([lone], DT)
			var half: float = lone.body_size().x / 2.0
			var center: float = x + lone._shift
			assert(is_equal_approx(absf(lone._shift), Unit.SPREAD_MAX) or (center - half >= -0.1 and center + half <= 720.1),
				"%s se corta en el borde: centro %.0f, medio ancho %.0f" % [Cards.LIST[card].name, center, half])
			lone.free()

	# Una rival invisible no se delata apartando a las demás
	a.position = Vector2(180, 700)
	b.position = a.position
	a._shift = 0.0
	b._shift = 0.0
	b.invisible = true
	Unit.spread([a, b], DT)
	assert(a._shift == 0.0, "delata a la invisible")
	assert(a.has_outline() and not b.has_outline(), "el contorno del bando delata a la invisible")
	for u in crowd + [a, b]:
		u.free()
	print("OK: las unidades se apartan a la vista sin tocar el combate")
	quit()
