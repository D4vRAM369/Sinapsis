extends SceneTree

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var arena = load("res://main.tscn").instantiate()
	arena.started = false
	arena.bot_enabled = false
	root.add_child(arena)
	var open: Button = arena.find_child("DefenseInfoOpen", true, false)
	assert(open != null)
	arena.progress.coins = 150
	open.pressed.emit()
	assert(arena.defense_info.visible and not arena.start_panel.visible)
	assert(arena.defense_info.find_child("Volver", true, false) != null)
	assert(arena.defense_info.buy.text.contains("150"))
	arena.defense_info.buy.pressed.emit()
	assert(arena.progress.defense_level == 2 and arena.progress.coins == 0)
	assert(arena.defense_info.buy.disabled)
	arena.defense_info.closed.emit()
	assert(not arena.defense_info.visible and arena.start_panel.visible)
	assert(arena.find_child("DefenseUp", true, false).text.contains("nivel 2"))
	print("OK: panel didáctico de defensas, compra conjunta y regreso al menú")
	quit()
