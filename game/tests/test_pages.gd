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
	print("OK: las pantallas neón caben en 720×1280 y en móvil alto, en español y en inglés, y Atrás las cierra")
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


func language_is_es() -> bool:
	return TranslationServer.get_locale() == "es"


func run() -> void:
	await process_frame
	arena.progress.coins = 98765
	for extra in [0, 320]:
		arena.fit_screen(Vector2(720, 1280 + extra))
		for again in [false, true]:   # quien estrena el juego y quien la abre desde Ajustes
			arena._open_welcome(again)
			await check_page(arena.synergy_page, "bienvenida")
			assert(arena.synergy_page.back.visible == again and (arena.synergy_page.find_child("WelcomeSkip", true, false) == null) == again)
			press("WelcomeNext")
			await check_page(arena.synergy_page, "ciencia real")
			arena.go_back()
			assert(not arena.synergy_page.science, "Atrás vuelve a la primera hoja")
			arena.go_back()
			assert(arena.synergy_page == null and arena.start_panel.visible)
			await process_frame
		arena._open_tour()
		await check_page(arena.synergy_page, "recorrido, antes de jugar la carta")
		press("TourCard")
		press("TourDrop")
		for i in arena.synergy_page.STEPS.size():
			await check_page(arena.synergy_page, "recorrido %d" % i)
			assert(arena.synergy_page.step == i)
			press("TourNext")
		assert(arena.synergy_page == null)
		await process_frame
		press("SynergyOpen")
		await check_page(arena.synergy_page, "tutorial NMDA")
		var lesson_page = arena.synergy_page
		var first_fact: String = lesson_page.science.text
		assert(first_fact.contains("NMDA") and first_fact.contains("D-serin"))
		assert(first_fact.contains("cerraduras" if language_is_es() else "locks"))
		press("SynergyGlycine")
		assert(lesson_page.partner == 25)
		assert(lesson_page.science.text != first_fact)
		# Cada ficha se lee suelta: las dos deben contar qué es NMDA, no solo la de D-Serina.
		assert(lesson_page.science.text.contains("dos cerraduras" if language_is_es() else "two locks"))
		assert(lesson_page.science.text.contains("glicina o D-serina" if language_is_es() else "glycine or D-serine"))
		await check_page(lesson_page, "NMDA con Glicina")
		for tab in [1, 2, 0]:
			press("SynergyTab%d" % tab)
			await check_page(lesson_page, "sinergia %d" % tab)
			assert(lesson_page.lesson == tab and lesson_page.mark.visible == (tab == 0))
			assert(lesson_page.options[0].is_visible_in_tree() == (tab == 0))
			var fact: String = lesson_page.science.text
			var cue := ["NMDA", "sueño", "freno"] if language_is_es() else ["NMDA", "sleep", "brake"]
			assert(fact.contains(cue[tab]) and fact.length() <= 150)
			lesson_page._process(1.95)
			await process_frame
			assert(lesson_page.mark.linked == (tab == 0))
		assert(lesson_page.tabs.size() == 4, "las ideas que aún no se juegan no se enseñan")
		for case in [[3, 4]]:   # Nuevas, que ya se juegan
			press("SynergyTab%d" % case[0])
			var seen := {}
			assert(lesson_page.ideas.size() == case[1] and lesson_page.idea == 0)
			for i in case[1]:
				await check_page(lesson_page, "sinergia %d-%d" % [case[0], i])
				assert(lesson_page.sketch.is_visible_in_tree() and not lesson_page.mark.visible and not lesson_page.options[0].is_visible_in_tree())
				assert(lesson_page.science.text.length() <= 165 and lesson_page.prompt.text.contains("%d" % (i + 1)))
				assert(lesson_page.prompt.text.contains("funciona" if language_is_es() else "works") == (case[0] == 3), "avisa de si ya se juega")
				for step in lesson_page.ideas[i].steps:
					assert(ThemeDB.fallback_font.get_string_size(lesson_page.tr(step), HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x <= 640, step)
				seen[lesson_page.title.text + lesson_page.rule.text + lesson_page.science.text] = true
				press("IdeaNext")
			assert(seen.size() == case[1] and lesson_page.idea == 0, "todas distintas y vuelta a la primera")
			press("IdeaPrevious")
			assert(lesson_page.idea == case[1] - 1)
		press("SynergyTab0")
		assert(lesson_page.mark.visible and not lesson_page.sketch.visible)
		assert(lesson_page.partner == 25)
		press("SynergyClose")
		assert(arena.synergy_page == null and arena.start_panel.visible)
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
