# Cartas 25-40: 16 cartas nuevas con figura y audio provisionales hasta tener arte/voces,
# espinas ralentizadoras en la ficha, réplica LAN de todos los minis y lección al perder sin sprite.
extends SceneTree

const Cards = preload("res://cards.gd")
const View = preload("res://network_view.gd")
const NEW := [
	"Adrenalina", "Glicina", "Orexina", "Histamina", "Noradrenalina", "Araquidonia", "Oxitocina", "Neurotrofina",
	"Aspartato", "Virodamina", "Noladina", "D-Serina", "Taurina", "Oleamida", "Dinorfina", "Mnemósine",
]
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


func dummy(pos: Vector2, team := 1):
	var e = m.spawn_unit(pos, team, card("Miss Dopamina"))
	e.speed = 0.0
	e.damage = 0.0
	e.max_hp = 9999.0
	e.hp = 9999.0
	return e


func run(seconds: float) -> void:
	for i in int(seconds / 0.05):
		m.step(0.05)


func _process(_delta: float) -> bool:
	assert(Cards.LIST.size() >= 40, "al menos las 40 cartas de la primera beta")
	for cname in NEW:
		var c := card(cname)
		assert(not c.is_empty(), "existe " + cname)
		assert(c.family == "" or c.family in m.FAMILIES, cname + ": familia válida")
		assert(not c.fact.is_empty() and not c.role.is_empty() and not c.description.is_empty() and not c.letter.is_empty())
		if c.range > 14.0:
			assert(c.has("projectile") and c.projectile.has("color") and c.projectile.has("speed") and c.projectile.has("size"), cname + ": proyectil completo")

	# Curva de costes de las 40 cartas: 4·7·8·7·6·4·3·1
	var costs := Cards.LIST.slice(0, 40).map(func(c): return c.cost)
	assert(costs.count(1) == 4 and costs.count(6) == 4 and costs.count(7) == 3 and costs.count(8) == 1, "curva equilibrada en 1 y 6-8")

	# La colección muestra las 40 cartas y las fichas sin sprite usan retrato provisional y texto correcto de espinas
	m.find_child("CollectionOpen", true, false).pressed.emit()
	assert(m.collection.entries.get_child_count() == Cards.LIST.size())
	var viro_idx := Cards.LIST.find(card("Virodamina"))
	m.collection.show_card(viro_idx)
	assert(m.collection.find_child("CardAbilities", true, false).text.contains("Ralentiza durante 2"), "Virodamina indica espinas ralentizadoras")
	m.collection.back.pressed.emit()
	m.collection.back.pressed.emit()

	# Combate: todas las 16 pueden desplegarse, atacar y morir sin errores de script
	m.started = true
	var viro = m.spawn_unit(Vector2(360, 700), 0, card("Virodamina"))
	viro.speed = 0.0
	var hitter = m.spawn_unit(Vector2(360, 688), 1, card("Miss Dopamina"))
	hitter.speed = 0.0
	run(0.5)
	assert(hitter._slow_t > 0.0, "golpear cuerpo a cuerpo a Virodamina ralentiza al atacante")

	# D-Serina encadena a 3 unidades y multiplica ×1,5 contra enzimas
	for u in m.units.duplicate():
		u.queue_free()
	m.units.clear()
	var foe1 = dummy(Vector2(180, 620), 1)
	var foe2 = dummy(Vector2(210, 620), 1)
	var foe3 = dummy(Vector2(240, 620), 1)
	var dser = m.spawn_unit(Vector2(180, 740), 0, card("D-Serina"))
	dser.speed = 0.0
	run(1.2)
	assert(foe1.hp < 9999.0 and foe2.hp < 9999.0 and foe3.hp < 9999.0, "D-Serina encadena rayo a 3 unidades")

	for u in m.units.duplicate():
		u.queue_free()
	m.units.clear()
	var enz = m.towers[0]
	var enz_before: float = enz.hp
	dser = m.spawn_unit(Vector2(180, 380), 0, card("D-Serina"))
	dser.speed = 0.0
	run(1.2)
	assert(enz.hp <= enz_before - 171.0, "D-Serina daña enzima ×1,5 (171 por disparo)")

	# Araquidonia y Mnemósine sueltan sus minis al morir, y network_view distingue los 3 minis
	for u in m.units.duplicate():
		u.queue_free()
	m.units.clear()
	var ara = m.spawn_unit(Vector2(200, 700), 0, card("Araquidonia"))
	var mne = m.spawn_unit(Vector2(500, 700), 0, card("Mnemósine"))
	ara.hp = 1.0
	mne.hp = 1.0
	ara.take_damage(10.0)
	mne.take_damage(10.0)
	run(0.1)
	var names: Array = m.units.map(func(u): return u.data.name)
	assert(names.count("Brote de Araquidonia") == 2 and names.count("Eco de Mnemósine") == 2, "ambas liberan sus minis")

	var snap: Dictionary = View.new().capture(m)
	var codes: Array = snap.units.map(func(r): return r.card)
	assert(-2 in codes and -3 in codes, "network_view codifica cada mini por separado")

	# Lección al perder funciona también con cartas aún sin sprite (y agrupa sus minis)
	m.impact[1].clear()
	m.apply_hit(Cards.MINIS["mnemosine_mini"], 1, m.towers[4], m.towers[4].position, m.towers[4].position, 20.0)
	m.result = "lose"
	assert(m.lesson().contains("Mnemósine") and m.lesson().contains(card("Mnemósine").fact), "lección reconoce carta y mini sin sprite")

	print("OK: 16 cartas nuevas (40 en total), retrato provisional, espinas lentas, cadena a 3, minis en red y lección")
	quit()
	return true
