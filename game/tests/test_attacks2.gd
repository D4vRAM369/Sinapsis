# Test headless: godot --headless --path game --script tests/test_attacks2.gd --quit-after 120
# Piezas de las cartas 9-16: aura de calma, escudo, carga, confusión, espinas de sueño,
# vínculo, furia e invisibilidad con salto. Escenarios en el centro, lejos de las torres.
extends SceneTree

const Cards = preload("res://cards.gd")
const N := 8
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


func dummy(m, pos: Vector2, team := 1):
	var e = m.spawn_unit(pos, team, card("Miss Dopamina"))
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
	# 1 · Cannabyll: aura que ralentiza
	var m = scenes[0]
	m.spawn_unit(Vector2(360, 700), 0, card("Cannabyll"))
	var e = dummy(m, Vector2(420, 690))
	run(m, 1.0)
	_check(e._slow_t > 0, "el aura de Cannabyll ralentiza")

	# 2 · Endorfium: escudo, el aliado recibe 65 % del daño
	m = scenes[1]
	m.spawn_unit(Vector2(360, 700), 0, card("Endorfium"))
	var ally = m.spawn_unit(Vector2(420, 700), 0, card("GABA"))
	ally.speed = 0.0
	run(m, 0.6)
	var before: float = ally.hp
	ally.take_damage(100)
	_check(ally._shield_t > 0 and absf(before - ally.hp - 65.0) < 0.01, "escudo de Endorfium: 100 de daño → 65 (%s)" % (before - ally.hp))

	# 3 · Powerfriend: tras correr, carga y primer golpe doble
	m = scenes[2]
	var pf = m.spawn_unit(Vector2(360, 780), 0, card("Powerfriend"))
	e = dummy(m, Vector2(360, 600))
	var charged := [false]
	var first_hit := [0.0]
	run(m, 4.0, func():
		charged[0] = charged[0] or pf.charging
		if first_hit[0] == 0.0 and e.hp < e.max_hp:
			first_hit[0] = e.max_hp - e.hp)
	_check(charged[0], "Powerfriend entra en carga tras correr")
	_check(absf(first_hit[0] - 170.0) < 0.01, "primer golpe de carga = doble (%s)" % first_hit[0])

	# 4 · Lisérgic: confunde; el confundido apunta a un aliado suyo
	m = scenes[3]
	m.spawn_unit(Vector2(360, 760), 0, card("Lisérgic"))
	var e1 = dummy(m, Vector2(360, 640))
	dummy(m, Vector2(395, 640))
	var turned := [false]
	run(m, 4.0, func():
		turned[0] = turned[0] or (e1._confuse_t > 0 and e1.target_ref != null and e1.target_ref.team == e1.team))
	_check(turned[0], "Lisérgic confunde: el enemigo apunta a su aliado")

	# 5 · Oppiunman: quien le pega cuerpo a cuerpo se duerme
	m = scenes[4]
	var op = m.spawn_unit(Vector2(360, 700), 0, card("Oppiunman"))
	op.speed = 0.0
	var att = m.spawn_unit(Vector2(360, 650), 1, card("Miss Dopamina"))
	var slept := [false]
	run(m, 3.0, func(): slept[0] = slept[0] or att.state == "stunned")
	_check(slept[0], "las espinas de sueño de Oppiunman duermen al atacante")

	# 6 · Molly: vínculo, el daño se reparte a medias con ella
	m = scenes[5]
	var kr = m.spawn_unit(Vector2(360, 700), 0, card("Molly"))
	kr.speed = 0.0
	ally = m.spawn_unit(Vector2(420, 700), 0, card("GABA"))
	ally.speed = 0.0
	run(m, 0.6)
	var a0: float = ally.hp
	var k0: float = kr.hp
	ally.take_damage(100)
	_check(ally._bond_t > 0 and absf(a0 - ally.hp - 50.0) < 0.01 and absf(k0 - kr.hp - 50.0) < 0.01,
		"vínculo de Molly: 50 al aliado y 50 a ella (%s / %s)" % [a0 - ally.hp, k0 - kr.hp])

	# 7 · Catecolaminoso: furia ×1 con vida llena, ×2,35 al 10 %
	m = scenes[6]
	var ca = m.spawn_unit(Vector2(360, 700), 0, card("Catecolaminoso"))
	var full: float = ca.rage_factor()
	ca.hp = ca.max_hp * 0.1
	_check(full == 1.0 and absf(ca.rage_factor() - 2.35) < 0.01, "furia: %s → %s" % [full, ca.rage_factor()])

	# 8 · Portalius: invisible (no apuntable), salta al objetivo, reaparece al golpear
	m = scenes[7]
	var dm = m.spawn_unit(Vector2(360, 780), 0, card("Portalius"))
	e = dummy(m, Vector2(360, 640))
	m.step(0.05)
	_check(dm.invisible and dm not in m.enemy_units(1), "DMT empieza invisible y no se puede apuntar")
	m.step(0.05)
	_check(dm.position.distance_to(e.position) < dm.radius + e.radius + dm.attack_range + 1, "DMT salta junto al objetivo")
	run(m, 1.0)
	_check(e.hp < e.max_hp and not dm.invisible, "DMT golpea y se vuelve visible")

	if errors.is_empty():
		print("OK: 8 piezas nuevas")
		quit(0)
	else:
		for x in errors:
			printerr("FALLO: " + x)
		quit(1)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
