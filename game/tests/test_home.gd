extends SceneTree
var arena: Node

func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	arena.started = false
	arena.bot_enabled = false
	root.add_child(arena)

func _process(_delta: float) -> bool:
	var panel: Control = arena.start_panel
	# Con stretch "expand" el menú cubre toda la pantalla visible, sea cual sea su forma (D-027)
	assert(panel.position == -arena.screen_off, "el menú no queda fuera del viewport")
	assert(panel.size == arena.get_viewport().get_visible_rect().size)
	var before: float = arena.time_left
	assert(before == 300.0, "la partida empieza con 5 minutos disponibles")
	arena.step(1.0)
	assert(arena.time_left == before, "no empieza hasta Jugar")
	var button: Button = panel.get_child(0).get_child(3)
	assert(button.text == "Jugar")
	button.pressed.emit()
	assert(arena.started)
	arena.step(1.0)
	assert(arena.time_left < before, "Jugar desbloquea la partida")
	print("OK: menú visible y arranque de partida")
	quit()
	return true
