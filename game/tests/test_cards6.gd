# Cartas 47-54: 4 mensajeros y 4 personajes de combate.
extends SceneTree

const Cards = preload("res://cards.gd")
# nombre: [coste, vida, daño, familia, pieza que la define]
const NEW := {
	"Óxido Nítrico": [1, 360.0, 40.0, "glutamato", "infiltrate"],
	"Adenosina": [2, 420.0, 35.0, "", "aura"],
	"Mielina": [2, 340.0, 40.0, "", "aura"],
	"Sustancia P": [3, 800.0, 50.0, "", "thorns"],
	"Microglía": [3, 750.0, 60.0, "", "rage"],
	"Neuropéptido Y": [4, 1000.0, 45.0, "", "heal"],
	"Astrocito": [4, 1100.0, 50.0, "glutamato", "aura"],
	"Kinesina": [5, 2100.0, 120.0, "", "buildings_only"],
}
var m


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.started = false
	m.bot_enabled = false
	root.add_child(m)


func card(cname: String) -> Dictionary:
	for c in Cards.LIST:
		if c.name == cname:
			return c
	return {}


func still(cname: String, pos: Vector2, team := 0):
	var u = m.spawn_unit(pos, team, card(cname))
	u.speed = 0.0
	return u


func _process(_delta: float) -> bool:
	assert(Cards.LIST.size() == 54, "54 cartas en total")
	assert(Cards.LIST[45].name == "Encefalín", "las nuevas van al final: mazos y niveles guardados siguen valiendo")
	var letters := {}
	for c in Cards.LIST:
		assert(not letters.has(c.letter), "letra repetida: " + c.letter)
		letters[c.letter] = true
	var english: Translation = load("res://i18n/en.po")
	for cname in NEW:
		var c := card(cname)
		var want: Array = NEW[cname]
		assert(not c.is_empty(), "existe " + cname)
		assert([c.cost, c.hp, c.damage, c.family] == want.slice(0, 4), cname + ": números aprobados")
		assert(c.has(want[4]), cname + ": conserva su efecto")
		for text in [c.name, c.role, c.description, c.fact]:
			assert(not String(english.get_message(text)).is_empty(), cname + ": sin inglés: " + text)

	m.started = true
	# Adenosina frena al rival, Mielina acelera al aliado, Astrocito lo escuda y Sustancia P castiga el golpe
	var rival = still("GABA", Vector2(150, 760), 1)
	still("Adenosina", Vector2(150, 840))
	var runner = still("Miss Dopamina", Vector2(560, 900))
	still("Mielina", Vector2(560, 990))
	var ally = still("Miss Dopamina", Vector2(360, 900))
	still("Astrocito", Vector2(360, 960))
	var attacker = still("Miss Dopamina", Vector2(560, 700), 1)
	still("Sustancia P", Vector2(560, 730))
	var seen := {}
	for i in 60:
		m.step(0.05)
		if rival._slow_t > 0.0: seen.slow = true
		if runner._haste_t > 0.0: seen.haste = true
		if ally._shield_t > 0.0: seen.shield = true
		if attacker._slow_t > 0.0: seen.thorns = true
	assert(seen.size() == 4, "efectos en partida: solo %s" % [seen.keys()])

	# Óxido Nítrico aparece ante la compuerta rival y se desvanece solo
	m.units.clear()
	m.deploy(card("Óxido Nítrico"), Vector2(360, 1000), 0)
	assert(m.units[-1].position.y < m.RIVER_Y, "aparece en campo rival")
	var gas = m.units[-1]
	gas.speed = 0.0
	for i in 140:
		m.step(0.05)
	assert(not m.units.has(gas), "se desvanece antes de 7 s")
	# Gas: recién aparecidos no se les puede apuntar ni pierden vida por las defensas; después sí
	for cname in ["Óxido Nítrico", "Anandanamius"]:
		m.units.clear()
		m.deploy(card(cname), Vector2(360, 1000), 0)
		var cloud = m.units[-1]
		cloud.speed = 0.0
		var worn: float = cloud.data.get("decay", 0.0)
		for i in 38:
			m.step(0.05)
			assert(cloud not in m.enemy_units(1), cname + ": es gas y aun así le apuntan")
		assert(cloud.hp >= cloud.max_hp - worn * 1.95, "%s: pierde vida siendo gas (%.0f)" % [cname, cloud.hp])
		assert(not cloud.has_outline(), cname + ": siendo gas se ve sin contorno")
		for i in 6:
			m.step(0.05)
		assert(cloud in m.enemy_units(1) and cloud.has_outline(), cname + ": deja de ser gas a los 2 s")
	# Siendo gas no activa receptores: sin nadie delante llega, y con una defensa invocada a tiempo no
	for t in m.towers:
		if t.team == 1:
			t.hp = 0.0
	for defended in [false, true]:
		m.units.clear()
		m.deploy(card("Óxido Nítrico"), Vector2(360, 1000), 0)
		var burst = m.units[-1]
		var bound_at := -1.0
		for i in 160:
			if defended and i == 30:   # 1,5 s para verlo y responder
				m.deploy(card("Miss Dopamina"), Vector2(360, 240), 1)
			m.step(0.05)
			if bound_at < 0.0 and m.crowns(0) > 0:
				bound_at = (i + 1) * 0.05
		if defended:
			assert(bound_at < 0.0, "Miss Dopamina a los 1,5 s no frena a Óxido Nítrico")
		else:
			assert(bound_at >= 2.0, "activa un receptor siendo gas, a los %.1f s" % bound_at)
			for r in m.receptors:
				r.bound = false
	print("OK: 8 cartas nuevas (54 en total) con sus números, textos en dos idiomas y efectos")
	quit()
	return true
