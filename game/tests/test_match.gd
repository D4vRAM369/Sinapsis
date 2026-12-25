# Test headless: godot --headless --path game --script tests/test_match.gd --quit-after 120
# Reglas de partida: elixir, jugar carta, rotación del mazo, torres que disparan, victoria/empate.
extends SceneTree

const Cards = preload("res://cards.gd")
var scenes: Array = []
var errors: Array = []


func _initialize() -> void:
	for i in 4:
		var m = load("res://main.tscn").instantiate()
		m.bot_enabled = false
		root.add_child(m)
		scenes.append(m)


func _process(_delta: float) -> bool:
	var m = scenes[0]
	_check(m.hand.size() == 4 and m.queue.size() == Cards.DECK_SIZE - 4, "mano de 4 y el resto del mazo en cola")

	# La fila de elixir y sonido queda fuera de las cartas, incluso con una levantada.
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	m.selected = 0
	touch.position = m.get_global_transform_with_canvas() * Vector2(180, m.elixir_rect().end.y - 1)
	m._unhandled_input(touch)
	assert(m.selected == 0, "tocar el elixir no cambia la selección")
	touch.position = m.get_global_transform_with_canvas() * Vector2(180, m.CARD_Y - 10)
	m._unhandled_input(touch)
	assert(m.selected == -1, "se puede tocar la parte elevada de la carta")

	# Elixir compartido: 2,2 s normal, doble al final y cruce exacto del umbral.
	_check(is_equal_approx(m.elixir_gain(2.2), 1.0), "ritmo normal")
	m.time_left = 60.0
	_check(is_equal_approx(m.elixir_gain(1.1), 1.0), "doble durante el último minuto")
	m.time_left = 61.0
	_check(is_equal_approx(m.elixir_gain(2.0), 3.0 / 2.2), "integra un segundo normal y otro doble")
	m.time_left = 300.0
	m.elixir = 5.0
	m.step(2.2)
	_check(absf(m.elixir - 6.0) < 0.01, "elixir sube 1 en 2,2 s (es %s)" % m.elixir)
	m.step(100.0)
	_check(m.elixir == 10.0, "elixir topa en 10")

	# Jugar carta: gasta elixir, invoca unidades y rota el mazo
	var played: int = m.hand[0]
	var next: int = m.queue[0]
	var card: Dictionary = Cards.LIST[played]
	var before: int = m.units.size()
	_check(m.play_card(0, Vector2(360, 900)), "se puede jugar con 10 de elixir")
	_check(absf(m.elixir - (10.0 - card.cost)) < 0.01, "gasta el coste")
	_check(m.units.size() == before + card.count, "invoca %d unidad(es)" % card.count)
	_check(m.hand[0] == next and m.queue.back() == played, "la siguiente entra y la jugada va al fondo")

	m.elixir = 0.0
	_check(not m.play_card(0, Vector2(360, 900)), "sin elixir no se juega")

	# Torre enemiga dispara a una unidad en su alcance
	var u = m.spawn_unit(Vector2(180, 300))
	m.step(0.1)
	_check(u.hp < u.max_hp, "la torre enemiga dispara a la unidad")

	# Dos unidades en el mismo punto se separan
	var c1 = m.spawn_unit(Vector2(360, 760))
	var c2 = m.spawn_unit(Vector2(360, 760))
	m.step(0.05)
	_check(c1.position.distance_to(c2.position) >= c1.radius + c2.radius - 0.5, "las unidades no se solapan")

	# Activar 3 receptores rivales = la neurona dispara = victoria
	var rival: Array = m.receptors.filter(func(r): return r.team == 1)
	var own: Array = m.receptors.filter(func(r): return r.team == 0)
	assert(m.score_slots(0) == [false, false, false] and m.score_slots(1) == [false, false, false])
	rival[0].bound = true
	rival[1].bound = true
	own[0].bound = true
	assert(m.score_slots(0) == [true, true, false] and m.score_slots(1) == [true, false, false])
	own[1].bound = true
	assert(m.score_slots(0) == [true, true, false] and m.score_slots(1) == [true, true, false])
	rival[2].bound = true
	assert(m.score_slots(0) == [true, true, true])
	m.step(0.01)
	_check(m.result == "win", "3 receptores activados = victoria (es '%s')" % m.result)

	# Fin de tiempo: más receptores activados gana; igualdad empata
	var a = scenes[1]
	a.receptors.filter(func(r): return r.team == 1)[0].bound = true
	a.time_left = 0.01
	a.step(0.05)
	_check(a.result == "win", "1-0 al acabar el tiempo = victoria (es '%s')" % a.result)
	var b = scenes[2]
	for r in b.receptors.filter(func(r): return r.team == 0).slice(0, 2):
		r.bound = true
	assert(b.score_slots(0) == [false, false, false] and b.score_slots(1) == [true, true, false])
	for r in b.receptors.filter(func(r): return r.team == 1).slice(0, 2):
		r.bound = true
	b.step(260.0)
	_check(b.result == "" and is_equal_approx(b.time_left, 40.0), "la partida continúa tras 4:20 minutos")
	b.step(40.0)
	_check(b.result == "" and b.in_overtime and b.time_left == 90.0, "empate inicia una sola prórroga de 90 s")
	_check(is_equal_approx(b.elixir_gain(1.1), 1.0), "la prórroga conserva el elixir doble")
	b.step(90.0)
	_check(b.result == "draw", "igualdad al terminar la prórroga = empate definitivo")
	var extra = scenes[3]
	extra.towers[0].hp = 777.0
	extra.elixir = 7.0
	extra.time_left = 0.0
	extra._check_end()
	_check(extra.in_overtime and extra.towers[0].hp == 777.0 and extra.elixir == 7.0, "la prórroga conserva las defensas y elixir")
	extra.receptors.filter(func(r): return r.team == 1)[0].bound = true
	extra.step(0.1)
	_check(extra.result == "", "un receptor no termina la prórroga antes de tiempo")
	extra.time_left = 0.0
	extra._check_end()
	_check(extra.result == "win", "gana quien tiene más receptores al terminar la prórroga")

	# Solo se invoca entre el río y tu membrana interior
	m = scenes[1]
	m.result = ""
	m.elixir = 10.0
	_check(not m.play_card(0, Vector2(360, 1000)), "no se invoca dentro de tu neurona")
	_check(not m.play_card(0, Vector2(360, 400)), "no se invoca en la mitad rival")
	for team in [0, 1]:
		var enemy: int = 1 - team
		var left = m.towers.filter(func(t): return t.team == enemy and t.kind == "enzyme" and t.position.x < 360)[0]
		var advance_y: float = 300.0 if team == 0 else 780.0
		_check(not m.in_deploy_zone(Vector2(180, advance_y), team), "carril cerrado antes de derribar")
		left.hp = 0.0
		_check(m.in_deploy_zone(Vector2(180, advance_y), team), "se gana el carril de la enzima rival destruida")
		_check(not m.in_deploy_zone(Vector2(540, advance_y), team), "el otro carril sigue cerrado")
		_check(not m.in_deploy_zone(Vector2(180, 100), team) and not m.in_deploy_zone(Vector2(180, 1000), team), "no se despliega dentro de neuronas")
		_check(not m.in_deploy_zone(Vector2(-1, advance_y), team) and not m.in_deploy_zone(Vector2(721, advance_y), team), "no se sale del mapa")
		left.hp = left.max_hp

	if errors.is_empty():
		print("OK: reglas de partida")
		quit(0)
	else:
		for e in errors:
			printerr("FALLO: " + e)
		quit(1)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)
