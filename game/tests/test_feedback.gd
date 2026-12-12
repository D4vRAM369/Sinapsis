# Test headless: godot --headless --path game --script tests/test_feedback.gd --quit-after 300
# Respuesta audiovisual (D-025): voz al salir, golpe a torre rival que sube de tono, caída y
# receptores que suenan distinto según a quién favorecen, entrada con rebote y muerte con "puf".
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
	var card: Dictionary = Cards.LIST[0]

	# 1 · Al invocar suena la voz de la carta
	m.deploy(card, Vector2(360, 900), 0)
	assert(_find("voice").size() > 0 and _find("voice")[0][1] == "dopamina", "voz de la carta al salir")

	# 2 · Entrada con rebote: cae desde arriba y aterriza
	var u = m.units[0]
	assert(u.spawn_offset() < -20.0, "recién invocada empieza en el aire")
	u._t = 0.6
	assert(is_equal_approx(u.spawn_offset(), 0.0), "aterriza")

	# 3 · Golpe a torre rival: más agudo cuanto menos vida le queda; las propias no suenan
	var rival = m.towers[0]
	heard.clear()
	rival.take_damage(10)
	var first: Array = _find("tower_hit")
	rival.take_damage(rival.hp * 0.8)
	var second: Array = _find("tower_hit")
	assert(first.size() == 1 and first[0][1] == "bien", "golpe a torre rival")
	assert(second[1][2] > first[0][2] + 0.2, "sube de tono al bajar su vida")
	assert(rival._hit_t > 0, "la torre tiembla al recibir")
	m.towers[3].take_damage(10)
	var own_first: Array = _find("tower_hit")[-1]
	m.towers[3].take_damage(m.towers[3].hp * 0.8)
	var own_second: Array = _find("tower_hit")[-1]
	assert(own_first[1] == "mal", "golpe a torre propia marcado como malo")
	assert(own_second[2] < own_first[2] - 0.15, "la propia suena más grave al bajar su vida")
	assert(m.sound.cooldown_for("tower_hit", "mal") >= 600, "aviso propio espaciado, no satura")

	# 4 · Caída distinta por bando
	heard.clear()
	rival.take_damage(99999)
	m.towers[3].take_damage(99999)
	var falls: Array = _find("destroy")
	assert(falls.size() == 2 and falls[0][1] == "bien" and falls[1][1] == "mal", "caída por bando")

	# 5 · Receptores en escalera
	heard.clear()
	var rec: Array = m.receptors.filter(func(r): return r.team == 1)
	for i in 2:
		m.bind(m.spawn_unit(rec[i].position, 0, card), rec[i])
	var steps: Array = _find("receptor")
	assert(steps.size() == 2 and steps[1][2] > steps[0][2], "cada receptor suena más agudo")

	# 6 · Muerte con "puf"
	var victim = m.spawn_unit(Vector2(360, 600), 1, card)
	victim.take_damage(99999)
	m.step(0.05)
	assert(m.fx.any(func(f): return f.kind == "poof"), "muerte con puf")

	# 7 · En LAN el invitado oye lo bueno y lo malo desde su lado
	assert(NetworkView.side_for_guest("bien") == "mal" and NetworkView.side_for_guest("mal") == "bien")
	assert(NetworkView.side_for_guest("dopamina") == "dopamina")
	print("OK: voz al salir, torres y receptores con tono de progreso, rebote de entrada y puf al morir")
	quit()
	return true


func _find(event: String) -> Array:
	return heard.filter(func(h): return h[0] == event)
