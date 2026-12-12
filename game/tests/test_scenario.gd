# Test headless: godot --headless --path game --script tests/test_scenario.gd --quit-after 120
# Escenario sinapsis (D-013): compuerta que bloquea, entrada por la compuerta, receptor de la
# familia correcta, nada de minis al unirse, y la Serpiente contra enzimas.
extends SceneTree

const Cards = preload("res://cards.gd")
const N := 6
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


func receptor(m, team: int, fam: String):
	for r in m.receptors:
		if r.team == team and r.family == fam:
			return r
	return null


func _process(_delta: float) -> bool:
	# 1 · Con la compuerta viva, Miss Dopamina va a por defensas, no a su receptor
	var m = scenes[0]
	var u = m.spawn_unit(Vector2(360, 300), 0, card("Miss Dopamina"))
	m.step(0.05)
	_check(u.target_ref != null and u.target_ref.get("is_receptor") != true, "compuerta viva: objetivo = defensa")

	# 2 · Compuerta caída: entra por la compuerta y activa el receptor de dopamina
	m = scenes[1]
	m.gate_of(1).take_damage(99999)
	for t in m.towers:          # sin defensas que disparen
		t.damage = 0.0
	u = m.spawn_unit(Vector2(180, 300), 0, card("Miss Dopamina"))
	var crossed_wall := [false]
	for i in 400:
		m.step(0.05)
		if is_instance_valid(u) and u.hp > 0 and absf(u.position.y - m.MEMBRANE[1]) < 3.0 and absf(u.position.x - m.GATE_X) > 30.0:
			crossed_wall[0] = true
	_check(not crossed_wall[0], "solo cruza la membrana por la compuerta")
	_check(receptor(m, 1, "dopamina").bound, "Miss Dopamina activa el receptor de dopamina")
	_check(m.crowns(0) == 1, "1 receptor activado = 1 punto (%d)" % m.crowns(0))

	# 3 · Cada uno a su familia: Cannabyll cruza hasta su receptor (esquina), aunque haya otros más cerca de la compuerta
	m = scenes[2]
	m.gate_of(1).take_damage(99999)
	for t in m.towers:
		t.damage = 0.0
	m.spawn_unit(Vector2(360, 300), 0, card("Cannabyll"))
	for i in 600:
		m.step(0.05)
	var others: int = m.receptors.filter(func(r): return r.team == 1 and r.bound and r.family != "cannabinoide").size()
	_check(receptor(m, 1, "cannabinoide").bound and others == 0, "Cannabyll activa solo su receptor")

	# 4 · Psilocina al unirse no suelta minis
	m = scenes[3]
	m.gate_of(1).take_damage(99999)
	var p = m.spawn_unit(Vector2(360, 160), 0, card("Psilocina"))
	m.bind(p, receptor(m, 1, "serotonina"))
	m.step(0.05)
	var minis: int = m.units.filter(func(x): return x.data.name == "Mini Psilocina").size()
	_check(minis == 0, "unirse a un receptor no cuenta como morir (%d minis)" % minis)

	# 5 · La Serpiente hace el doble de daño a una enzima
	m = scenes[4]
	var enz = m.towers[0]
	var before: float = enz.hp
	m.apply_hit(card("Serpiente"), 0, enz, enz.position, enz.position)
	_check(absf(before - enz.hp - 260.0) < 0.01, "Serpiente contra enzima = ×2 (%s)" % (before - enz.hp))

	# 6 · MAO dispara al instante; COMT lanza un misil que daña al llegar
	m = scenes[5]
	var near_mao = m.spawn_unit(Vector2(180, 290), 0, card("GABA"))
	var near_comt = m.spawn_unit(Vector2(540, 380), 0, card("GABA"))
	near_mao.speed = 0.0
	near_comt.speed = 0.0
	m.step(0.05)
	_check(near_mao.hp < near_mao.max_hp, "MAO: rayo instantáneo")
	_check(near_comt.hp == near_comt.max_hp and m.projectiles.size() >= 1, "COMT: misil en vuelo, aún sin daño")
	for i in 20:
		m.step(0.05)
	_check(near_comt.hp < near_comt.max_hp, "COMT: el misil impacta")

	if errors.is_empty():
		print("OK: escenario sinapsis")
		quit(0)
	else:
		for x in errors:
			printerr("FALLO: " + x)
		quit(1)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
