extends SceneTree

var arena

func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	arena.started = false
	arena.bot_enabled = false
	root.add_child(arena)
	run.call_deferred()

func run() -> void:
	await process_frame
	var menu := arena.find_child("PracticeOpen", true, false) as Button
	assert(menu != null, "el menú debe ofrecer la práctica")
	var coins: int = arena.progress.coins
	menu.pressed.emit()
	assert(arena.practice_layer != null and not arena.ui_layer.visible)
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	arena._unhandled_input(touch)
	arena.step(1.0)
	assert(not arena.started and arena.time_left == arena.MATCH_TIME)
	arena.practice_layer.find_child("ReceptorLesson", true, false).closed.emit()
	assert(arena.practice_layer == null and menu.is_visible_in_tree() and menu.has_focus())
	assert(arena.progress.coins == coins and not arena.progress.tutorial_done)
	var start: Button = arena.start_panel.find_child("StartGame", true, false)
	start.pressed.emit()
	assert(not arena.result_practice.is_visible_in_tree())
	arena.time_left = 0.1
	arena.receptors[0].bound = true
	arena.step(0.2)
	assert(arena.result == "win" and arena.result_practice.is_visible_in_tree())
	arena.step(0.1)
	assert(not arena.pause_button.is_visible_in_tree(), "la pausa queda oculta tras el resultado")
	coins = arena.progress.coins
	await process_frame
	# Ruta táctil real: el mismo toque no debe disparar también «jugar otra vez».
	var button: Button = arena.result_practice
	arena.result_screen.skip_animation()
	await process_frame
	await process_frame
	touch.position = button.get_global_transform_with_canvas() * (button.size / 2)
	root.push_input(touch, true)
	await process_frame
	touch.pressed = false
	root.push_input(touch, true)
	await process_frame
	assert(arena.practice_layer != null)
	arena._unhandled_input(touch)
	arena.step(1.0)
	arena.practice_layer.find_child("ReceptorLesson", true, false).closed.emit()
	assert(arena.result == "win" and arena.result_practice.has_focus())
	assert(arena.progress.coins == coins)
	arena.start_lan_match()
	arena.step(0.0)
	assert(arena.pause_button.is_visible_in_tree(), "la sala recupera el botón de menú")
	assert(not arena.result_practice.is_visible_in_tree())
	arena.time_left = 0.1
	arena.step(0.2)
	assert(arena.result != "" and not arena.result_practice.is_visible_in_tree())
	print("OK: práctica desde menú y resultado, regreso sin recompensas duplicadas y fuera de las salas")
	quit()
