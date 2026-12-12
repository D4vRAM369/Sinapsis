# Test headless del bot rival (D-016): ataca con elixir alto, defiende amenazas tras su tiempo de
# reacción, solo invoca en su zona, nunca gasta elixir que no tiene y presiona tus defensas.
extends SceneTree

const Cards = preload("res://cards.gd")
const Bot = preload("res://bot.gd")
const N := 4
var scenes: Array = []
var errors: Array = []


func _initialize() -> void:
	for i in N:
		var m = load("res://main.tscn").instantiate()
		root.add_child(m)
		m.bot = Bot.new(7 + i)       # semilla fija: el test es repetible
		m.bot.arena = m
		scenes.append(m)


func card(name: String) -> Dictionary:
	for c in Cards.LIST:
		if c.name == name:
			return c
	return {}


func bot_deploys(m) -> Array:
	return m.deploy_log.filter(func(d): return d[0] == 1)


func _process(_delta: float) -> bool:
	# 1 · Sin amenazas y con elixir alto, ataca por un canal y desde su zona
	var m = scenes[0]
	m.bot.elixir = 10.0
	for i in 40:
		m.step(0.05)
	var d := bot_deploys(m)
	_check(d.size() >= 1, "con 10 de elixir y sin amenazas, el bot ataca")
	_check(d.all(func(x): return m.in_deploy_zone(x[1], 1)), "el bot solo invoca en su zona")

	# 2 · Defiende: tarda su tiempo de reacción y juega cerca de la amenaza
	m = scenes[1]
	m.bot.elixir = 10.0
	var intruder = m.spawn_unit(Vector2(360, 400), 0, card("GABA"))
	intruder.speed = 0.0
	for i in 10:   # 0,5 s: aún reaccionando
		m.step(0.05)
	_check(bot_deploys(m).is_empty(), "no reacciona antes de su tiempo de reacción")
	for i in 40:
		m.step(0.05)
	d = bot_deploys(m)
	_check(d.size() >= 1 and d[0][1].distance_to(intruder.position) < 160.0,
		"defiende cerca de la amenaza (%s)" % (str(d[0][1]) if d.size() > 0 else "nada"))

	# 3 · Partida de 2 minutos con el jugador quieto: elixir nunca negativo y tus defensas sufren
	m = scenes[2]
	var min_elixir := [10.0]
	for i in int(120.0 / 0.05):
		m.step(0.05)
		min_elixir[0] = minf(min_elixir[0], m.bot.elixir)
		if m.result != "":
			break
	_check(min_elixir[0] >= 0.0, "el elixir del bot nunca es negativo (%s)" % min_elixir[0])
	var hurt: int = m.towers.filter(func(t): return t.team == 0 and t.hp < t.max_hp).size()
	_check(hurt >= 1 or m.result == "lose", "el bot daña tus defensas en 2 min (dañadas: %d, resultado: '%s')" % [hurt, m.result])
	print("   info: bot jugó %d cartas; resultado '%s'; receptores tuyos activados: %d" % [bot_deploys(m).size(), m.result, m.crowns(1)])

	# 4 · Mismo suministro al cruzar el minuto final y avance por el carril ganado.
	m = scenes[3]
	m.time_left = 61.0
	m.elixir = 0.0
	m.bot.elixir = 0.0
	m.bot._think = 10.0
	m.step(2.0)
	_check(is_equal_approx(m.elixir, 3.0 / 2.2) and is_equal_approx(m.bot.elixir, m.elixir), "jugador y bot reciben el mismo elixir al cruzar el umbral")
	m.towers[3].hp = 0.0
	m.bot.elixir = 10.0
	m.bot._attack()
	d = bot_deploys(m)
	_check(not d.is_empty() and d.back()[1].x < 360 and d.back()[1].y > m.RIVER_Y, "el bot aprovecha el carril izquierdo conquistado")
	_check(not d.is_empty() and m.in_deploy_zone(d.back()[1], 1), "su despliegue avanzado sigue siendo legal")

	if errors.is_empty():
		print("OK: bot rival")
		quit(0)
	else:
		for x in errors:
			printerr("FALLO: " + x)
		quit(1)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
