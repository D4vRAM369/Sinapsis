# Los personajes no parpadean en los barullos: lo que se ve se suaviza, el combate no cambia.
# Cada caso repite lo que hace el juego al apelotonarse: un valor que va y viene en cada fotograma.
extends SceneTree

const Cards = preload("res://cards.gd")
const Unit = preload("res://unit.gd")
const DT := 1.0 / 60.0


func _initialize() -> void:
	var u := Unit.new()
	u.setup(Cards.LIST[3])
	u.position = Vector2(300, 700)
	root.add_child(u)
	u.state = "attack"
	for i in 30:
		u.animate(DT)

	# Andar ↔ atacar en el borde del alcance: la postura no salta de golpe
	var before: float = u._walk
	for i in 60:
		u.state = "walk" if i % 2 else "attack"
		u.animate(DT)
		assert(absf(u._walk - before) < 0.2, "la postura salta %.2f en un fotograma" % absf(u._walk - before))
		before = u._walk
	u.state = "walk"
	for i in 15:
		u.animate(DT)
	assert(u._walk == 1.0, "al andar de verdad, anda del todo")

	# Golpe preparado que se cancela: baja poco a poco; al preparar, sigue al combate sin retraso
	u._windup = u.load_time * 0.9
	u.animate(DT)
	assert(is_equal_approx(u._prep, 0.9), "la preparación se ve a la vez que ocurre")
	u._windup = -1.0
	u.animate(DT)
	assert(u._prep > 0.7, "cancelar no cambia la postura de golpe")

	# Quién va delante: ni temblar ni andar juntos intercambia a dos vecinos; adelantar de verdad, sí
	var v := Unit.new()
	v.setup(Cards.LIST[2])
	root.add_child(v)
	var order: Array = []
	var z := 0
	for i in 60:
		var shake := 1.0 if i % 2 else -1.0
		u.position = Vector2(300, 700.0 + i * 0.7 + shake)
		v.position = Vector2(320, 700.5 + i * 0.7 - shake)
		order = Unit.stack(order, [u, v])
		if i == 0:
			z = signi(v.z_index - u.z_index)
		assert(signi(v.z_index - u.z_index) == z, "se intercambian al andar juntos")
	for lead in [30.0, -30.0]:
		u.position.y = v.position.y + lead
		order = Unit.stack(order, [u, v])
		assert((u.z_index > v.z_index) == (lead > 0), "adelantar de verdad cambia el orden")
	assert(Unit.stack(order, [u]) == [u], "quien muere sale del orden")
	v.free()

	# Girarse: solo si la nueva dirección dura
	var turns := 0
	var side: float = u._side
	for i in 40:
		u._face = -u._face
		u.animate(DT)
		turns += int(u._side != side)
		side = u._side
	assert(turns == 0, "se gira %d veces en un barullo" % turns)
	u._face = -side
	for i in 12:
		u.animate(DT)
	assert(u._side == -side, "si la dirección dura, se gira")

	# Lluvia de golpes: menos de tres destellos por segundo, y el primero sale al momento
	var flashes := 0
	var lit := false
	for i in 120:
		if i % 5 == 0:
			u._flash = 0.12
		u._flash = maxf(u._flash - DT, 0.0)
		u.animate(DT)
		if i == 0:
			assert(u._hit_glow > 0.06, "el primer golpe destella enseguida")
		flashes += int(u._hit_glow > 0.0 and not lit)
		lit = u._hit_glow > 0.0
	assert(flashes >= 3 and flashes <= 6, "%d destellos en 2 s" % flashes)
	u.free()
	print("OK: postura, orden, giro y destello sin parpadeos")
	quit()
