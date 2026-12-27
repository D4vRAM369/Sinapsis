# Piezas de las cartas 17-24: prisa, orden de ataque, limpieza, desgaste propio,
# desconexión de defensas, aparición junto a la compuerta rival, nana en área y calma prolongada.
extends SceneTree

const Cards = preload("res://cards.gd")
const NEW := ["Ketya", "Roxy", "Cafeína", "Anandanamius", "Acetilcolina", "Naloxono", "Diazepino", "Metaxelerón"]
var scenes: Array = []


func _initialize() -> void:
	for i in 8:
		var m = load("res://main.tscn").instantiate()
		m.bot_enabled = false
		root.add_child(m)
		scenes.append(m)


func card(name: String) -> Dictionary:
	for c in Cards.LIST:
		if c.name == name:
			return c
	return {}


func dummy(m, pos: Vector2, team := 1):
	var e = m.spawn_unit(pos, team, card("Miss Dopamina"))
	e.speed = 0.0
	e.damage = 0.0
	e.max_hp = 9999.0
	e.hp = 9999.0
	return e


func run(m, seconds: float) -> void:
	for i in int(seconds / 0.05):
		m.step(0.05)


func _process(_delta: float) -> bool:
	assert(Cards.LIST.size() >= 24)
	# nombres retirados por aludir a jerga de drogas o a marcas ajenas.
	for old in ["Krystal", "Molly", "Dimetiltriptaminiko", "Ketanima", "Baby Blue"]:
		assert(card(old).is_empty(), old + " ya no existe")
	for name in NEW:
		var c := card(name)
		assert(not c.is_empty() and c.sprite != null, name + " existe y tiene sprite")
		assert(c.family == "" or c.family in scenes[0].FAMILIES, name + " apunta a un receptor que existe")
		assert(not c.fact.is_empty() and not c.role.is_empty() and not c.description.is_empty())
	var costs := Cards.LIST.map(func(c): return c.cost)
	assert(costs.count(1) >= 1 and costs.count(2) >= 4, "hay cartas baratas para rotar el mazo")

	# Los escenarios van en el centro (y = 700, lado del jugador), lejos de las torres rivales.
	var m = scenes[0]   # Cafeína: prisa y fin de la ralentización
	var cafe = m.spawn_unit(Vector2(360, 700), 0, card("Cafeína"))
	cafe.speed = 0.0
	var friend = dummy(m, Vector2(400, 700), 0)
	var far = dummy(m, Vector2(360, 900), 0)
	friend._slow_t = 9.0
	run(m, 0.6)
	assert(friend._haste_t > 0 and friend._slow_t == 0.0, "Cafeína da prisa y quita la ralentización")
	assert(far._haste_t == 0.0, "fuera del radio no llega")

	m = scenes[1]       # Acetilcolina: los aliados golpean más rápido
	var ace = m.spawn_unit(Vector2(360, 700), 0, card("Acetilcolina"))
	ace.speed = 0.0
	friend = dummy(m, Vector2(400, 700), 0)
	run(m, 0.6)
	assert(friend._command_t > 0, "Acetilcolina da la orden de ataque")

	m = scenes[2]       # Naloxono: limpia estados
	var nal = m.spawn_unit(Vector2(360, 700), 0, card("Naloxono"))
	nal.speed = 0.0
	friend = dummy(m, Vector2(400, 700), 0)
	friend._stun_t = 9.0
	friend._confuse_t = 9.0
	friend._slow_t = 9.0
	run(m, 0.6)
	assert(friend._stun_t == 0.0 and friend._confuse_t == 0.0 and friend._slow_t == 0.0, "Naloxono despierta y limpia")

	m = scenes[3]       # Metaxelerón: se desgasta sola hasta desaparecer
	var blue = m.spawn_unit(Vector2(360, 700), 0, card("Metaxelerón"))
	blue.speed = 0.0
	run(m, 1.0)
	assert(blue.hp < blue.max_hp and blue.hp > 0, "pierde vida sin que nadie la toque")
	run(m, 20.0)
	assert(m.units.is_empty(), "y acaba retirándose del campo")

	m = scenes[4]       # Ketya: ignora unidades y desconecta la defensa
	var decoy = dummy(m, Vector2(180, 330), 1)
	var ket = m.spawn_unit(Vector2(180, 380), 0, card("Ketya"))
	var enzyme = m.towers[0]
	run(m, 0.2)
	assert(ket.target_ref == enzyme, "apunta a la defensa aunque tenga una unidad al lado")
	var disabled := false
	for i in 120:
		m.step(0.05)
		disabled = disabled or enzyme._stun_t > 0
	assert(disabled and decoy.hp == 9999.0, "su disparo desconecta la defensa y no toca a la unidad")

	assert(card("Anandanamius").cost == 3, "Anandanamius: coste aprobado")
	m = scenes[5]       # Anandanamius: aparece delante de la compuerta rival
	m.deploy(card("Anandanamius"), Vector2(360, 800), 0)
	var monk = m.units[0]
	assert(monk.position.x == m.GATE_X and monk.position.y < m.RIVER_Y and monk.position.y > m.MEMBRANE[1], "jugador: surge ante la compuerta de arriba")
	m.deploy(card("Anandanamius"), Vector2(360, 300), 1)
	assert(m.units[1].position.y > m.RIVER_Y and m.units[1].position.y < m.MEMBRANE[0], "bot: surge ante la compuerta de abajo")

	m = scenes[6]       # Roxy: su acorde adormece en área
	var roxy = m.spawn_unit(Vector2(360, 760), 0, card("Roxy"))
	roxy.speed = 0.0
	var a = dummy(m, Vector2(360, 660), 1)
	var b = dummy(m, Vector2(390, 660), 1)
	var slept := [false, false]
	for i in 80:
		m.step(0.05)
		slept[0] = slept[0] or a._stun_t > 0
		slept[1] = slept[1] or b._stun_t > 0
	assert(slept[0] and slept[1], "Roxy adormece al objetivo y al que está al lado")

	m = scenes[7]       # Diazepino: la calma dura después de alejarse
	var dia = m.spawn_unit(Vector2(360, 700), 0, card("Diazepino"))
	dia.speed = 0.0
	var foe = dummy(m, Vector2(420, 700), 1)
	run(m, 0.6)
	foe.position = Vector2(360, 300)
	run(m, 1.0)
	assert(foe._slow_t > 0, "sigue ralentizado un segundo después de salir del aura")

	print("OK: 8 cartas nuevas con sus piezas y curva de elixir con cartas baratas")
	quit()
	return true
