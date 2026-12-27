extends SceneTree
var arena: Node
var frame := 0

func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	# el recorte por color se comía el pelo de Miss Dopamina, casi del color del fondo original
	var sprite: Image = load("res://assets/units/dopamina.png").get_image()
	assert(sprite.get_pixel(85, 42).a > 0.9, "al pelo de Miss Dopamina le falta un trozo")
	assert(load("res://assets/miss_dopamina_inicio.png").get_height() > 500, "el retrato del inicio se vería borroso")
	arena.started = false
	arena.bot_enabled = false
	root.add_child(arena)

func _process(_delta: float) -> bool:
	var panel: Control = arena.start_panel
	# Con stretch "expand" el menú cubre toda la pantalla visible, sea cual sea su forma
	assert(panel.position == -arena.screen_off, "el menú no queda fuera del viewport")
	if frame == 0:
		assert(panel.size == arena.get_viewport().get_visible_rect().size)
	var before: float = arena.time_left
	assert(before == 300.0, "la partida empieza con 5 minutos disponibles")
	arena.step(1.0)
	assert(not arena.started and arena.time_left == before, "no empieza hasta Jugar")
	var button := panel.find_child("StartGame", true, false) as Button
	assert(button != null and button.text == "Jugar")
	var more := panel.find_child("HomeMore", true, false) as Button
	assert(more != null, "falta el menú superior")
	frame += 1
	if frame < 3:
		return false
	if frame in [3, 7]:
		assert(button.is_visible_in_tree() and more.is_visible_in_tree())
		assert(not panel.find_child("BackupOpen", true, false).is_visible_in_tree())
		if frame == 7:
			assert(more.has_focus())
		more.pressed.emit()
		return false
	if frame in [5, 9]:
		var backup := panel.find_child("BackupOpen", true, false) as Button
		assert(backup.is_visible_in_tree() and backup.has_focus())
		assert(panel.find_child("CreditsOpen", true, false).is_visible_in_tree())
		assert(not button.is_visible_in_tree())
		panel.find_child("HomeMoreBack", true, false).pressed.emit()
		return false
	if frame < 11:
		return false
	if frame == 11:
		assert(more.is_visible_in_tree() and more.has_focus())
		arena.progress.coins = 123456789012345
		arena.time_bonus = 100
		panel.find_child("CollectionOpen", true, false).pressed.emit()
		arena.collection.back.pressed.emit()
		arena.fit_screen(Vector2(720, 1600))
		return false
	if frame in [13, 15]:
		assert("123456789012345" in panel.find_child("Coins", true, false).text)
		assert(panel.find_child("TimeBonus", true, false).is_visible_in_tree())
		var expected := Vector2(720, 1600 if frame == 13 else 1280)
		assert(panel.size == expected, "el inicio se ajusta al cambiar de altura")
		for id in ["HomeMore", "StartGame", "LanOpen", "CollectionOpen", "PracticeOpen", "DefenseUp", "DefenseInfoOpen"]:
			var action := panel.find_child(id, true, false) as Button
			assert(panel.get_global_rect().encloses(action.get_global_rect()), "queda fuera " + id)
		arena.fit_screen(Vector2(720, 1280))
	if frame < 15:
		return false
	button.pressed.emit()
	assert(arena.started)
	arena.step(1.0)
	assert(arena.time_left < before, "Jugar desbloquea la partida")
	print("OK: menú visible y arranque de partida")
	quit()
	return true
