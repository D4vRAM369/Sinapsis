# Test headless: godot --headless --path game --script tests/test_lesson.gd --quit-after 300
# La partida como lección: al perder contra el bot, la pantalla dice qué carta rival fue
# clave (la que activó tus receptores o, si ninguna, la que más dañó tus defensas) y su dato de ciencia.
# Al ganar, lo mismo con tu carta clave.
extends SceneTree

const Cards = preload("res://cards.gd")
var m


# Lo que enseña la pantalla de resultado: nombre de la carta clave y su dato.
func lesson() -> String:
	var card: Dictionary = m.key_card()
	return "" if card.is_empty() else "%s: %s" % [card.name, card.fact]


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
	assert(lesson() == "", "sin golpes, sin lección")
	m.apply_hit(glutamato, 1, m.towers[3], m.towers[3].position, m.towers[3].position)
	m.apply_hit(gaba, 0, m.towers[0], m.towers[0].position, m.towers[0].position)
	assert(lesson().contains("GABA") and lesson().contains(gaba.fact), "al ganar, tu carta: " + lesson())
	m.result = "draw"
	assert(lesson() == "", "el empate no lleva lección")

	# La que más daña tus defensas
	m.apply_hit(gaba, 1, m.towers[4], m.towers[4].position, m.towers[4].position, 5.0)
	m.result = "lose"
	assert(lesson().contains("GABA") and lesson().contains(gaba.fact), "GABA hizo más daño: " + lesson())

	# Las minis cuentan como su carta (Mini Psilocina → Psilocina, que tiene el dato de ciencia)
	m.apply_hit(mini, 1, m.towers[4], m.towers[4].position, m.towers[4].position, 50.0)
	assert(lesson().contains("Psilocina") and lesson().contains(Cards.LIST[5].fact), "mini cuenta como Psilocina: " + lesson())

	# Activar un receptor pesa más que cualquier daño
	var rec = m.receptors.filter(func(r): return r.team == 0)[0]
	m.bind(m.spawn_unit(rec.position, 1, glutamato), rec)
	assert(lesson().contains("Glutamato") and lesson().contains(glutamato.fact), "el receptor manda: " + lesson())

	# Golpes a unidades no cuentan; los del jugador tampoco
	var before: String = lesson()
	m.apply_hit(Cards.LIST[4], 0, m.towers[0], m.towers[0].position, m.towers[0].position, 500.0)
	m.apply_hit(Cards.LIST[4], 1, m.spawn_unit(Vector2(360, 900), 0, gaba), Vector2(360, 900), Vector2(360, 900), 50.0)
	assert(lesson() == before, "solo cuenta lo que el rival hace a tus defensas")
	print("OK: al perder, la carta rival clave; al ganar, la tuya; con su dato de ciencia")
	quit()
	return true
