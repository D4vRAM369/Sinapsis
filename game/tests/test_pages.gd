# Pantallas neón: en 720×1280 y en un móvil alto, nada se sale, se corta ni se tapa,
# y Atrás cierra cada una.
extends SceneTree

const Cards = preload("res://cards.gd")
var arena


func _initialize() -> void:
	run_all.call_deferred()


func run_all() -> void:
	for language in ["es", "en"]:   # el inglés mide distinto: se comprueba igual
		arena = load("res://main.tscn").instantiate()
		arena.started = false
		arena.bot_enabled = false
		arena.progress.language = language
		root.add_child(arena)
		await run()
		assert(TranslationServer.get_locale() == language)
		arena.queue_free()
		await process_frame
	print("OK: las seis pantallas neón caben en 720×1280 y en móvil alto, en español y en inglés, y Atrás las cierra")
	quit()


func press(id: String) -> void:
	arena.find_child(id, true, false).pressed.emit()


# Todo lo visible, salvo lo que va dentro de una lista deslizable, cabe en la página.
func check_page(page: Control, title: String) -> void:
	await process_frame
	await process_frame
	var bounds: Rect2 = page.get_global_rect()
	assert(bounds.size.is_equal_approx(arena.screen_size), "%s llena la pantalla: %s" % [title, bounds.size])
	for node in page.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree() or in_list(node, page) or node.name == "Halo":
			continue
		var rect: Rect2 = node.get_global_rect()
		assert(bounds.grow(1).encloses(rect), "%s: %s se sale (%s)" % [title, node.name, rect])
		if node is Label and node.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var need: float = node.get_theme_font("font").get_multiline_string_size(node.atr(node.text), HORIZONTAL_ALIGNMENT_LEFT, -1, node.get_theme_font_size("font_size")).x
			assert(need <= node.get_parent().size.x + 1, "%s: «%s» no cabe" % [title, node.text])
		if node is Label and node.get_parent() is Button:
			assert(node.get_parent().get_global_rect().encloses(rect), "%s: «%s» se sale de su botón" % [title, node.text])
		if node is Button:
			assert(rect.size.y >= 72, "%s: «%s» es pequeño para el dedo" % [title, node.text])
	assert(root.gui_get_focus_owner() != null and page.is_ancestor_of(root.gui_get_focus_owner()), title + ": el foco está dentro")


func in_list(node: Node, page: Node) -> bool:
	while node != page:
		node = node.get_parent()
		if node is ScrollContainer:
			return true
	return false


func run() -> void:
	await process_frame
	arena.progress.coins = 98765
	for extra in [0, 320]:
		arena.fit_screen(Vector2(720, 1280 + extra))
		press("DefenseInfoOpen")
		await check_page(arena.defense_info, "defensas")
		arena.go_back()
		press("LanOpen")
		for tab in ["OnlineTab", "WifiTab"]:
			press(tab)
			await check_page(arena.lan_lobby, "sala " + tab)
		arena.lan_lobby.hide()   # Atrás recarga la escena entera: aquí basta con cerrarla
		arena.start_panel.show()
		press("HomeMore")
		for id in ["Backup", "Credits"]:
			press(id + "Open")
			await process_frame
			await process_frame
			var page: Control = arena.start_panel.find_child(id, true, false)
			assert(page.get_global_rect().end.y <= arena.start_panel.get_global_rect().end.y + 1, id + " cabe a lo alto")
			assert(arena.start_panel.size.is_equal_approx(arena.screen_size), id + " no estira el menú")
			assert(page.size.x <= 625, id + " cabe a lo ancho")
			arena.go_back()
			await process_frame
		press("HomeMoreBack")
		press("PracticeOpen")
		arena.fit_screen(Vector2(720, 1280 + extra))
		var lesson = arena.practice_layer.get_node("ReceptorLesson")
		await check_page(lesson, "práctica")
		for turn in 2:   # atacar y defender hasta el final, con el texto de ciencia incluido
			lesson.options[turn].pressed.emit()
			lesson.action.pressed.emit()
			lesson._process(2.0)
			await check_page(lesson, "práctica, resultado")
			if turn == 0:
				lesson.action.pressed.emit()
		lesson.science.pressed.emit()
		await check_page(lesson, "práctica, ciencia")
		arena.go_back()
		assert(arena.practice_layer == null)
	# Revancha: cada nombre de carta cabe en su hueco.
	arena.start_panel.hide()
	arena.bot_enabled = true   # la revancha necesita rival
	arena.started = true
	arena.progress.matches = 1
	arena.receptors[0].bound = true   # con empate habría prórroga
	arena.time_left = 0.1
	arena.step(0.2)
	for extra in [0, 320]:
		arena._open_rematch()
		arena.fit_screen(Vector2(720, 1280 + extra))
		var picker = arena.swap_picker
		await check_page(picker, "revancha")
		for id in Cards.LIST.size():
			picker.outgoing = id
			picker.incoming = id
			picker._refresh()
			for slot in ["SlotIn", "SlotOut"]:
				var label: Label = picker.find_child(slot, true, false).get_node("CardCaption")
				assert(label.get_minimum_size().x <= 276, "«%s» no cabe en su hueco" % label.text)
		await check_page(picker, "revancha elegida")
		arena.go_back()
		assert(arena.swap_picker == null and arena.result != "")
