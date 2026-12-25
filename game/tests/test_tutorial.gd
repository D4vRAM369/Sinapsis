# Primera partida guiada: los pasos avanzan con las acciones del jugador, la partida espera
# a la primera carta, y el tutorial no se repite.
extends SceneTree

const Progress = preload("res://progress.gd")
const SAVE := "user://test_tutorial.cfg"


func _new_arena() -> Node:
	var a = load("res://main.tscn").instantiate()
	a.started = false
	a.bot_enabled = false
	a.progress_path = SAVE
	a.tutorial_enabled = true
	root.add_child(a)
	return a


func _initialize() -> void:
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))


func _process(_delta: float) -> bool:
	var arena := _new_arena()
	assert(arena.tutorial == -1, "en el menú no hay tutorial")
	arena.start_panel.find_child("StartGame", true, false).pressed.emit()
	assert(arena.tutorial == 0, "la primera partida empieza guiada")
	arena.elixir = 0.0
	arena.step(5.0)
	assert(arena.time_left == 300.0 and arena.elixir > 0.0, "el reloj espera a tu primera carta; el elixir no")

	arena.selected = 0
	arena.step(0.1)
	assert(arena.tutorial == 1)
	arena.selected = -1
	arena.step(0.1)
	assert(arena.tutorial == 0, "si sueltas la carta, vuelve a pedirte que elijas")
	arena.selected = 0
	arena.step(0.1)
	arena.elixir = 10.0
	assert(arena.play_card(0, Vector2(360, 800)))
	arena.step(0.1)
	assert(arena.tutorial == 2 and arena.time_left < 300.0, "con la primera carta arranca la partida")
	assert(arena.tutorial_hint_time == 5.0, "el aviso de combate empieza con cinco segundos")
	arena._step_tutorial(4.0)
	assert(arena.tutorial_hint_time > 0.0)
	arena._step_tutorial(1.0)
	assert(arena.tutorial_hint_time == 0.0 and arena.tutorial == 2, "el aviso se oculta sin esperar a romper la compuerta")
	assert(arena.sound_tip_time > 0.0, "después, un aviso enseña los controles de sonido")
	arena._step_tutorial(8.0)
	assert(arena.sound_tip_time == 0.0 and arena.tutorial == 2, "el aviso de sonido se va solo")
	arena._step_tutorial(20.0)
	assert(arena.sound_tip_time == 0.0, "y no vuelve")

	arena.gate_of(1).take_damage(99999)
	arena.step(0.1)
	assert(arena.tutorial == 3)
	assert(arena.tutorial_hint_time == 5.0, "el aviso de receptores tiene su propio plazo")
	arena._step_tutorial(5.0)
	assert(arena.tutorial_hint_time == 0.0 and arena.tutorial == 3, "el mapa queda libre aunque aún no actives un receptor")
	for r in arena.receptors:
		if r.team == 1:
			r.bound = true
			break
	arena.step(0.1)
	assert(arena.tutorial == -1 and arena.progress.tutorial_done, "activar un receptor termina el tutorial")
	for text in arena.TUTORIAL:
		assert(text.split("\n").size() <= 2 and text.length() <= 95, "cada instrucción cabe en el cartel")

	var second := _new_arena()   # siguiente partida: ya no guía
	second.start_panel.find_child("StartGame", true, false).pressed.emit()
	assert(second.tutorial == -1, "el tutorial no se repite")

	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	var lost := _new_arena()     # perder la primera partida también lo da por visto
	lost.start_panel.find_child("StartGame", true, false).pressed.emit()
	lost.tutorial = 2
	lost.in_overtime = true
	lost.time_left = 0.0
	lost.step(0.1)
	assert(lost.result == "draw" and lost.tutorial == -1 and lost.progress.tutorial_done)

	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	print("OK: tutorial guiado por acciones, reloj en espera y sin repetición")
	quit()
	return true
