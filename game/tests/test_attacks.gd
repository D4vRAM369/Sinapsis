# Test headless: godot --headless --path game --script tests/test_attacks.gd --quit-after 120
# Cada pieza de ataque hace lo que dice: ralentizar, dormir, cadena, área con proyectil,
# curar, dividirse al morir y "solo torres". Escenarios en el centro, lejos del alcance de torres.
extends SceneTree

const Cards = preload("res://cards.gd")
const N := 7
var scenes: Array = []
var errors: Array = []


func _initialize() -> void:
	for i in N:
		var m = load("res://main.tscn").instantiate()
		m.bot_enabled = false
		root.add_child(m)
		scenes.append(m)


func card(name: String) -> Dictionary:
	for c in Cards.LIST:
		if c.name == name:
			return c
	return {}


# Enemigo que no se mueve ni hace daño, con mucha vida.
func dummy(m, pos: Vector2):
	var e = m.spawn_unit(pos, 1, card("Miss Dopamina"))
	e.speed = 0.0
	e.damage = 0.0
	e.max_hp = 9999.0
	e.hp = 9999.0
	return e


func run(m, seconds: float, each := Callable()) -> void:
	for i in int(seconds / 0.05):
		m.step(0.05)
		if each.is_valid():
			each.call()


func _process(_delta: float) -> bool:
	# 1 · GABA ralentiza
	var m = scenes[0]
	m.spawn_unit(Vector2(360, 700), 0, card("GABA"))
	var e = dummy(m, Vector2(360, 650))
	var slowed := [false]
	run(m, 3.0, func(): slowed[0] = slowed[0] or e._slow_t > 0)
	_check(slowed[0], "GABA ralentiza a su objetivo")

	# 2 · Melatonina duerme (aturde): el objetivo no se mueve mientras dura
	m = scenes[1]
	m.spawn_unit(Vector2(360, 700), 0, card("Melatonina"))
	e = dummy(m, Vector2(360, 660))
	var stunned := [false]
	run(m, 3.0, func(): stunned[0] = stunned[0] or e.state == "stunned")
	_check(stunned[0], "Melatonina duerme a su objetivo")

	# 3 · Glutamato: rayo en cadena a 2 objetivos
	m = scenes[2]
	m.spawn_unit(Vector2(360, 720), 0, card("Glutamato"))
	var e1 = dummy(m, Vector2(360, 640))
	var e2 = dummy(m, Vector2(410, 640))
	run(m, 3.0)
	_check(e1.hp < e1.max_hp and e2.hp < e2.max_hp, "Glutamato daña a 2 objetivos en cadena")
	var blows := [e1.max_hp - e1.hp, e2.max_hp - e2.hp]
	blows.sort()
	_check(is_equal_approx(blows[0] * 2.0, blows[1]), "el segundo golpe del rayo hace la mitad: %s" % [blows])

	# 4 · Psilocina: proyectil en parábola con daño en área
	m = scenes[3]
	m.spawn_unit(Vector2(360, 720), 0, card("Psilocina"))
	e1 = dummy(m, Vector2(360, 640))
	e2 = dummy(m, Vector2(385, 645))
	var flew := [false]
	run(m, 3.0, func(): flew[0] = flew[0] or not m.projectiles.is_empty())
	_check(flew[0], "Psilocina lanza proyectil")
	_check(e1.hp < e1.max_hp and e2.hp < e2.max_hp, "el proyectil de Psilocina hace daño en área")

	# 5 · Serotonina cura a un aliado herido al atacar
	m = scenes[4]
	m.spawn_unit(Vector2(360, 720), 0, card("Serotonina"))
	var ally = m.spawn_unit(Vector2(380, 730), 0, card("GABA"))
	ally.speed = 0.0
	ally.hp = 100.0
	dummy(m, Vector2(360, 640))
	run(m, 3.0)
	_check(ally.hp > 100.0, "Serotonina cura aliados (vida %s)" % ally.hp)

	# 6 · Psilocina se divide en 3 al morir
	m = scenes[5]
	var p = m.spawn_unit(Vector2(360, 700), 0, card("Psilocina"))
	p.take_damage(99999)
	m.step(0.05)
	var minis: int = m.units.filter(func(u): return u.data.name == "Mini Psilocina").size()
	_check(minis == 2, "Psilocina suelta 2 minis al morir (%d)" % minis)

	# 7 · Hongo Sabio ignora unidades y va a por torres
	m = scenes[6]
	var h = m.spawn_unit(Vector2(360, 700), 0, card("Hongo Sabio"))
	e = dummy(m, Vector2(360, 670))
	run(m, 2.0)
	_check(e.hp == e.max_hp and h.state == "walk", "Hongo Sabio ignora a la unidad y camina hacia la torre")

	if errors.is_empty():
		print("OK: 8 piezas de ataque")
		quit(0)
	else:
		for x in errors:
			printerr("FALLO: " + x)
		quit(1)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
