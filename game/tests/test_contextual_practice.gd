extends SceneTree

func _initialize() -> void:
	check_results.call_deferred()

func check_results() -> void:
	for open_gate in [false, true]:
		for scored in [false, true]:
			var arena = load("res://main.tscn").instantiate()
			arena.bot_enabled = false
			root.add_child(arena)
			arena.started = true
			arena.in_overtime = true
			arena.time_left = 0.1
			if open_gate:
				arena.gate_of(1).take_damage(99999)
			if scored:
				arena.receptors[0].bound = true
			arena.step(0.2)
			assert(arena.result_practice.visible)
			var caption: String = arena.result_practice.text
			assert(caption.contains("Probar la jugada") == (open_gate and not scored), caption)
			if open_gate and not scored:
				arena.result_practice.pressed.emit()
				assert(arena.practice_layer != null)
			else:
				assert(caption == "Practicar receptores")
			arena.free()
	print("OK: reto contextual solo tras abrir la compuerta rival sin activar un receptor")
	quit()
