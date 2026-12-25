# Test headless: godot --headless --path game --script tests/test_tension.gd --quit-after 600
# Tensión y progreso: latido que se acelera en el último minuto, tu personaje reacciona
# con su voz cuando cae una defensa, y cada receptor manda un destello hasta el marcador.
extends SceneTree

const Cards = preload("res://cards.gd")
const NetworkView = preload("res://network_view.gd")
var heard: Array = []
var m


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)


func _process(_delta: float) -> bool:
	m.sound.event_requested.connect(func(e, v, p): heard.append([e, v, p]))
	m.started = true

	# 1 · Latido: nada a mitad de partida; en el último minuto, más rápido cuanto menos queda
	m.time_left = 200.0
	assert(_beats(3.0) == 0, "sin latido a mitad de partida")
	m.time_left = 58.0
	var early := _beats(4.0)
	m.time_left = 8.0
	var late := _beats(4.0)
	assert(early >= 3 and late > early, "late en el último minuto y se acelera (%d → %d)" % [early, late])

	# 2 · Voces que responden: tu personaje más cercano se queja o celebra
	var card: Dictionary = Cards.LIST[0]
	var mine = m.spawn_unit(m.towers[3].position + Vector2(0, -60), 0, card)
	heard.clear()
	m.towers[3].take_damage(99999)
	var sad: Array = _find("voice")
	assert(sad.size() == 1 and sad[0][1] == "dopamina" and sad[0][2] < 1.0, "cae tu torre: se queja")
	mine.position = m.towers[0].position + Vector2(0, 60)
	heard.clear()
	m.towers[0].take_damage(99999)
	var happy: Array = _find("voice")
	assert(happy.size() == 1 and happy[0][2] > 1.0, "cae la rival: celebra")

	# 3 · Receptor: destello hasta el marcador, que intercambia bandos en LAN
	var rec = m.receptors.filter(func(r): return r.team == 1)[0]
	m.bind(m.spawn_unit(rec.position, 0, card), rec)
	var own = m.receptors.filter(func(r): return r.team == 0)[0]
	m.bind(m.spawn_unit(own.position, 1, card), own)
	var sig: Array = m.fx.filter(func(f): return f.kind == "signal")
	assert(sig.size() == 2 and sig[0].pos == rec.position and sig[1].pos == own.position)
	assert(sig[0].to.x < 360 and sig[1].to.x > 360, "cada destello llega al lado que puntúa")
	var state: Dictionary = NetworkView.new().capture(m)
	var rows: Array = state.fx.filter(func(f): return f.kind == "signal")
	assert(rows[0].to == sig[1].to and rows[1].to == sig[0].to, "el invitado puntúa a la izquierda")
	print("OK: latido en el último minuto, voces que responden y destello del receptor al marcador")
	quit()
	return true


func _beats(seconds: float) -> int:
	heard.clear()
	for i in int(seconds / 0.05):
		m.step(0.05)
	return _find("heartbeat").size()


func _find(event: String) -> Array:
	return heard.filter(func(h): return h[0] == event)
