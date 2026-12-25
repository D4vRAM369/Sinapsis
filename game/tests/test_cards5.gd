# Cartas 41-46: las seis de cofre, por ahora disponibles para todos. Coste y familia
# definidos, sprite y cuatro sonidos propios con el mismo id, y la pieza que las define.
extends SceneTree

const Cards = preload("res://cards.gd")
# nombre: [coste, familia, id de sprite y sonidos]
const NEW := {
	"Euterpe": [2, "dopamina", "euterpe"],
	"Morfeo": [3, "gaba", "morfeo"],
	"2-Araquidon": [3, "cannabinoide", "araquidon"],
	"Harmalina": [4, "serotonina", "harmalina"],
	"Agmatín": [5, "glutamato", "agmatin"],
	"Encefalín": [6, "opioide", "encefalin"],
}
var m
var sound


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.started = false
	m.bot_enabled = false
	root.add_child(m)
	sound = load("res://sound_bank.gd").new()
	root.add_child(sound)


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
	assert(Cards.LIST.size() == 46, "46 cartas en total")
	# Las nuevas van al final: los mazos y niveles guardados por índice siguen valiendo
	assert(Cards.LIST[39].name == "Mnemósine")
	var letters := {}
	for c in Cards.LIST:
		assert(not letters.has(c.letter), "letra repetida: " + c.letter)
		letters[c.letter] = true
	for cname in NEW:
		var c := card(cname)
		var want: Array = NEW[cname]
		assert(not c.is_empty(), "existe " + cname)
		assert(Cards.LIST.find(c) >= 40, cname + " va al final de la lista")
		assert(c.cost == want[0] and c.family == want[1], cname + ": coste y familia aprobados")
		assert(not c.fact.is_empty() and not c.role.is_empty() and not c.description.is_empty())
		var id: String = m._card_id(c)
		assert(id == want[2], cname + ": el sprite se llama como sus sonidos")
		for event in ["deploy", "attack", "impact", "voice"]:
			var s: AudioStream = sound.stream_for(event, id)
			assert(s != null and not s.resource_path.is_empty(), cname + ": falta " + event + "_" + id)
		if c.range > 14.0:
			assert(c.has("projectile"), cname + ": a distancia necesita proyectil")

	# La pieza que define a cada una
	assert(card("Euterpe").aura.kind == "haste")
	assert(card("Morfeo").buff.type == "stun")
	assert(card("2-Araquidon").buff.type == "slow" and card("2-Araquidon").range <= 14.0)
	assert(card("Harmalina").has("heal") and card("Harmalina").aura.kind == "cleanse")
	assert(card("Agmatín").splash > 0.0 and card("Agmatín").projectile.has("arc"))
	assert(card("Encefalín").aura.kind == "shield")
	assert(card("Encefalín").aura.radius < card("Oleamida").aura.radius, "escudo más corto que Oleamida")

	# En partida: Morfeo aturde, 2-Araquidon ralentiza y Encefalín protege a un aliado cercano
	m.started = true
	var d1 = dummy(Vector2(200, 500))
	m.spawn_unit(Vector2(200, 600), 0, card("Morfeo")).speed = 0.0
	var d2 = dummy(Vector2(500, 500))
	m.spawn_unit(Vector2(500, 530), 0, card("2-Araquidon")).speed = 0.0
	var ally = m.spawn_unit(Vector2(360, 800), 0, card("Miss Dopamina"))
	ally.speed = 0.0
	m.spawn_unit(Vector2(380, 800), 0, card("Encefalín")).speed = 0.0
	var stunned := false
	var slowed := false
	var shielded := false
	for i in 80:
		m.step(0.05)
		stunned = stunned or d1._stun_t > 0.0
		slowed = slowed or d2._slow_t > 0.0
		shielded = shielded or ally._shield_t > 0.0
	assert(stunned, "Morfeo aturde a su objetivo")
	assert(slowed, "2-Araquidon ralentiza al que golpea")
	assert(shielded, "Encefalín escuda a un aliado cercano")

	# La colección enseña las 46
	m.find_child("CollectionOpen", true, false).pressed.emit()
	assert(m.collection.entries.get_child_count() == 46)
	print("OK: 6 cartas nuevas (46 en total) con coste aprobado, sprite y sonidos propios, aturdir, ralentizar y escudo")
	quit()
	return true
