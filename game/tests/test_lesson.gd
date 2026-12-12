# Test headless: godot --headless --path game --script tests/test_lesson.gd --quit-after 300
# La partida como lección (D-030, D-041): al perder contra el bot, la pantalla dice qué carta rival fue
# clave (la que activó tus receptores o, si ninguna, la que más dañó tus defensas) y su dato de ciencia.
# Al ganar, lo mismo con tu carta clave.
extends SceneTree

const Cards = preload("res://cards.gd")
var m


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)


func _process(_delta: float) -> bool:
	var gaba: Dictionary = Cards.LIST[2]
	var glutamato: Dictionary = Cards.LIST[3]
	var mini: Dictionary = Cards.MINIS["psilocina_mini"]
	m.started = true

	# Sin golpes no hay lección; al ganar, tu carta clave (golpes del rival no cuentan)
	m.result = "win"
	assert(m.lesson() == "", "sin golpes, sin lección")
	m.apply_hit(glutamato, 1, m.towers[3], m.towers[3].position, m.towers[3].position)
	m.apply_hit(gaba, 0, m.towers[0], m.towers[0].position, m.towers[0].position)
	assert(m.lesson().contains("GABA fue clave en tu victoria") and m.lesson().contains(gaba.fact), "al ganar, tu carta: " + m.lesson())
	m.result = "draw"
	assert(m.lesson() == "", "el empate no lleva lección")

	# La que más daña tus defensas
	m.apply_hit(gaba, 1, m.towers[4], m.towers[4].position, m.towers[4].position, 5.0)
	m.result = "lose"
	assert(m.lesson().contains("GABA") and m.lesson().contains(gaba.fact), "GABA hizo más daño: " + m.lesson())

	# Las minis cuentan como su carta (Mini Psilocina → Psilocina, que tiene el dato de ciencia)
	m.apply_hit(mini, 1, m.towers[4], m.towers[4].position, m.towers[4].position, 50.0)
	assert(m.lesson().contains("Psilocina") and m.lesson().contains(Cards.LIST[5].fact), "mini cuenta como Psilocina: " + m.lesson())

	# Activar un receptor pesa más que cualquier daño
	var rec = m.receptors.filter(func(r): return r.team == 0)[0]
	m.bind(m.spawn_unit(rec.position, 1, glutamato), rec)
	assert(m.lesson().contains("Glutamato") and m.lesson().contains(glutamato.fact), "el receptor manda: " + m.lesson())

	# Golpes a unidades no cuentan; los del jugador tampoco
	var before: String = m.lesson()
	m.apply_hit(Cards.LIST[4], 0, m.towers[0], m.towers[0].position, m.towers[0].position, 500.0)
	m.apply_hit(Cards.LIST[4], 1, m.spawn_unit(Vector2(360, 900), 0, gaba), Vector2(360, 900), Vector2(360, 900), 50.0)
	assert(m.lesson() == before, "solo cuenta lo que el rival hace a tus defensas")
	print("OK: al perder, la carta rival clave; al ganar, la tuya; con su dato de ciencia")
	quit()
	return true
