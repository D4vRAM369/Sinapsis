# Menú de pausa: para la partida contra el bot, lleva el sonido y abandonar no da monedas.
extends SceneTree

const SAVE := "user://test_pausa.cfg"
var m


func _clean() -> void:
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))


func _arena() -> Node:
	var a = load("res://main.tscn").instantiate()
	a.started = false
	a.bot_enabled = false
	a.progress_path = SAVE
	root.add_child(a)
	return a


func _initialize() -> void:
	_clean()
	m = _arena()


func _process(_delta: float) -> bool:
	assert(not ProjectSettings.get_setting("application/config/quit_on_go_back"), "Atrás no cierra el juego de golpe")
	m.step(0.1)
	assert(not m.pause_button.visible, "en el menú de inicio no hay nada que pausar")
	# Atrás recorre las pantallas en vez de cerrar.
	m.find_child("CollectionOpen", true, false).pressed.emit()
	m.go_back()
	assert(not m.collection.visible and m.start_panel.visible, "de la colección vuelve al inicio")
	m.find_child("DefenseInfoOpen", true, false).pressed.emit()
	m.go_back()
	assert(not m.defense_info.visible and m.start_panel.visible, "de las defensas vuelve al inicio")
	m.find_child("HomeMore", true, false).pressed.emit()
	m.find_child("CreditsOpen", true, false).pressed.emit()
	m.go_back()
	assert(m.find_child("HomeMoreBack", true, false).is_visible_in_tree(), "de los créditos vuelve al menú •••")
	m.go_back()
	assert(m.find_child("StartGame", true, false).is_visible_in_tree(), "y de ahí al inicio")

	m.find_child("StartGame", true, false).pressed.emit()
	m.step(0.1)
	assert(m.pause_button.visible, "en partida hay botón de pausa")
	var button: Rect2 = m.pause_button.get_rect()
	assert(button.size.x >= 72 and button.size.y >= 72 and button.end.x <= 720, "se acierta con el dedo")
	assert(button.position.x >= m.SCORE_RECT.end.x and not button.intersects(m.elixir_rect()), "no pisa marcador ni elixir")
	assert(button.end.y <= m.CARD_Y - m.CARD_LIFT, "ni la carta levantada")
	for i in 3:
		assert(m._score_point(1, i).x + 11 < m.SCORE_RECT.end.x - 90, "los puntos del rival caben junto a su nombre")

	# Pausada, nada avanza y el campo no recibe cartas.
	m.pause_button.pressed.emit()
	assert(m.pause_menu.visible)
	var before := [m.time_left, m.elixir]
	m.step(5.0)
	assert([m.time_left, m.elixir] == before, "el reloj y el elixir se paran")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = m.get_global_transform_with_canvas() * Vector2(180, m.CARD_Y + 40)
	m._unhandled_input(tap)
	assert(m.selected == -1, "en pausa no se eligen cartas")
	m.go_back()
	assert(not m.pause_menu.visible, "Atrás continúa")
	m.step(1.0)
	assert(m.time_left < before[0], "y la partida sigue")
	m.go_back()
	assert(m.pause_menu.visible, "Atrás también pausa")
	m.pause_menu.find_child("PauseContinue", true, false).pressed.emit()
	assert(not m.pause_menu.visible)
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(m.pause_menu.visible, "salir de la app pausa la partida")

	# Abandonar pide confirmación; Atrás la cancela.
	var leave: Button = m.pause_menu.find_child("PauseLeave", true, false)
	leave.pressed.emit()
	assert(m.result == "" and not leave.is_visible_in_tree(), "primero pregunta")
	m.go_back()
	assert(m.pause_menu.visible and leave.is_visible_in_tree() and m.result == "", "Atrás vuelve al menú de pausa")
	leave.pressed.emit()
	var coins: int = m.progress.coins
	var matches: int = m.progress.matches
	m.pause_menu.find_child("LeaveConfirm", true, false).pressed.emit()
	assert(m.result == "lose" and m.reward == 0 and m.progress.coins == coins, "derrota sin monedas")
	assert(m.progress.matches == matches + 1, "cuenta como partida jugada")
	m.step(0.1)
	assert(not m.pause_menu.visible and not m.pause_button.visible, "el resultado queda a la vista")
	assert(m.key_card().is_empty(), "sin lección: no hubo carta clave")
	m.queue_free()

	# La primera partida guiada abandonada se repite: aún no se ha visto.
	m = _arena()
	m.tutorial_enabled = true
	m.progress.tutorial_done = false
	m.find_child("StartGame", true, false).pressed.emit()
	assert(m.tutorial == 0)
	m.pause_button.pressed.emit()
	m.pause_menu.find_child("LeaveConfirm", true, false).pressed.emit()
	assert(m.result == "lose" and m.tutorial == -1 and not m.progress.tutorial_done)
	m.queue_free()

	# En sala el menú se abre, pero la partida del otro no se para.
	m = _arena()
	m.lan.role = "host"
	m.start_lan_match()
	m.step(0.1)
	m.go_back()
	assert(m.pause_menu.visible and m.pause_menu.find_child("PauseLeave", true, false).text == "Salir de sala")
	var time: float = m.time_left
	m.step(0.5)
	assert(m.time_left < time, "la sala sigue")
	m.pause_menu.close()
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(not m.pause_menu.visible, "salir de la app no simula una pausa en la sala")
	m.go_back()
	m.result = "win"
	m.step(0.1)
	assert(not m.pause_menu.visible, "el final de la sala cierra el menú")
	m.lan.role = ""
	_clean()
	print("OK: pausa con sonido, Atrás, confirmación, abandono sin monedas y salas que no se detienen")
	quit()
	return true
