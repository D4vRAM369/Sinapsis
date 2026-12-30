extends SceneTree

const Cards = preload("res://cards.gd")
const Receptor = preload("res://receptor.gd")
var arena: Node


func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	arena.started = false
	arena.bot_enabled = false
	root.add_child(arena)
	call_deferred("run")


func pointer_button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event, true)


func pointer_motion(at: Vector2, offset := Vector2.ZERO, held := false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.relative = offset
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(event, true)


# C1: cada carta muestra sus datos, y todo su texto cabe dentro sin pisarse.
func check_gallery(collection: PanelContainer) -> void:
	var coins: int = arena.progress.coins
	var level: int = arena.progress.levels[2]
	arena.progress.levels[2] = level + 1
	arena.progress.coins = 98765
	collection.show_collection()
	for frame in 3:
		await process_frame
	assert(collection.entries.columns == 2)
	assert(collection.find_child("CollectionCoins", true, false).text.contains("98765"), "el saldo está a la vista")
	var header: Array = [collection.back, collection.heading, collection.find_child("CollectionCoins", true, false)]
	for control in header:
		assert(collection.get_global_rect().encloses(control.get_global_rect()), "la cabecera cabe en la pantalla")
	assert(header[0].get_global_rect().end.x <= header[1].get_global_rect().position.x)
	assert(header[1].get_global_rect().end.x <= header[2].get_global_rect().position.x)
	for i in Cards.LIST.size():
		var card: Dictionary = Cards.LIST[i]
		var entry: Button = collection.entries.get_child(i)
		var parts := {"EntryCost": str(card.cost), "EntryName": card.name, "EntryRole": card.role, "EntryLevel": arena.tr("Niv. %d") % arena.progress.levels[i]}
		for id in parts:
			var label := entry.find_child(id, true, false) as Label
			assert(label != null and label.text == parts[id], "%s enseña %s" % [card.name, id])
			assert(label.get_line_count() == label.get_visible_line_count(), "%s: %s no se recorta" % [card.name, id])
		var mark := entry.find_child("DeckMark", true, false) as Label
		assert(mark != null and mark.visible == (i in arena.deck), "la marca dice si %s está en el mazo" % card.name)
		var look := entry.get_theme_stylebox("normal") as StyleBoxFlat   # se distingue de lejos, sin leer
		assert((look.border_color == collection.ACTION and look.border_width_left >= 5) == (i in arena.deck), "el marco destaca si %s está en el mazo" % card.name)
		var labels := entry.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree())
		var portrait: Control = entry.find_child("EntryPortrait", true, false)
		for label in labels:
			assert(not label.get_global_rect().intersects(portrait.get_global_rect()), "%s: «%s» no tapa el dibujo" % [card.name, label.text])
			assert(entry.get_global_rect().encloses(label.get_global_rect()), "%s: «%s» cabe en su carta" % [card.name, label.text])
			for other in labels:
				assert(other == label or not label.get_global_rect().intersects(other.get_global_rect()), "%s: «%s» no pisa «%s»" % [card.name, label.text, other.text])
	arena.progress.levels[2] = level
	arena.progress.coins = coins


# la ficha comparte estilo con la galería; nada se sale ni se pisa, y Mejorar destaca solo si se puede pagar.
func check_sheet(collection: PanelContainer) -> void:
	var coins: int = arena.progress.coins
	var levels: Array = arena.progress.levels.duplicate()
	for index in Cards.LIST.size():
		var card: Dictionary = Cards.LIST[index]
		for level in [1, arena.progress.MAX_LEVEL - 1, arena.progress.MAX_LEVEL]:
			if index > 0 and level != arena.progress.MAX_LEVEL - 1:
				continue   # el penúltimo nivel tiene los textos más largos; los demás, con la primera carta
			arena.progress.levels[index] = level
			for money in [0, 99999]:
				if index > 0 and money > 0:
					continue   # con una carta basta para ver el botón activo
				arena.progress.coins = money
				collection.show_card(index)
				await process_frame
				await process_frame
				var upgrade: Button = collection.find_child("LevelUp", true, false)
				var fill: Color = upgrade.get_theme_stylebox("disabled" if upgrade.disabled else "normal").bg_color
				assert((fill == collection.ACTION) == (money > 0 and level < arena.progress.MAX_LEVEL), "Mejorar destaca solo si se puede pagar")
				assert(collection.find_child("CardCost", true, false).text == str(card.cost))
				var area: Rect2 = collection.body.get_global_rect()
				for control in collection.body.find_children("*", "Control", true, false):
					assert(control.mouse_filter != Control.MOUSE_FILTER_STOP, "%s deja deslizar la ficha al arrastrar encima" % control)
					var rect: Rect2 = control.get_global_rect()
					if control.name != "CardPortrait":   # el rebote de entrada lo estira a propósito
						assert(rect.position.x >= area.position.x - 1 and rect.end.x <= area.end.x + 1, "%s: %s cabe a lo ancho" % [card.name, control.name])
				var hero: Control = collection.find_child("CardHero", true, false)
				var labels := hero.find_children("*", "Label", true, false)
				for label in labels:
					assert(hero.get_global_rect().encloses(label.get_global_rect()), "%s: «%s» cabe en su marco" % [card.name, label.text])
					for other in labels:
						assert(other == label or not label.get_global_rect().intersects(other.get_global_rect()), "%s: «%s» no pisa «%s»" % [card.name, label.text, other.text])
	# Un arrastre real que empieza sobre una casilla de estadísticas desliza la ficha.
	collection.show_card(0)
	await process_frame
	await process_frame
	var tile: Control = collection.find_child("Stat_hp", true, false)
	var from := tile.get_global_transform_with_canvas().origin + tile.size / 2.0
	pointer_motion(from)
	pointer_button(from, true)
	pointer_motion(from - Vector2(0, 72), Vector2(0, -72), true)
	assert(collection.scroll.scroll_vertical > 0, "la ficha se desliza desde las estadísticas")
	pointer_button(from - Vector2(0, 72), false)
	arena.progress.levels.assign(levels)
	arena.progress.coins = coins
	collection.show_collection()


# al volver de una ficha, la lista sigue donde estaba; desde el inicio empieza arriba.
func check_position(collection: PanelContainer) -> void:
	collection.show_collection()
	await process_frame
	await process_frame
	var bottom := int(collection.scroll.get_v_scroll_bar().max_value - collection.scroll.get_v_scroll_bar().page)
	for place in [3000, bottom]:
		collection.scroll.scroll_vertical = place
		collection.show_card(30)
		await process_frame
		assert(collection.scroll.scroll_vertical == 0, "la ficha empieza por arriba")
		collection.find_child("DeckToggle", true, false).pressed.emit()   # repinta la ficha: no debe perder el sitio
		collection.find_child("DeckToggle", true, false).pressed.emit()
		await process_frame
		collection.back.pressed.emit()
		await process_frame
		assert(collection.scroll.scroll_vertical == place, "vuelve a %d y no a %d" % [place, collection.scroll.scroll_vertical])
		await process_frame
		assert(collection.scroll.scroll_vertical == place, "y se queda ahí")
	collection.back.pressed.emit()
	arena.find_child("CollectionOpen", true, false).pressed.emit()
	await process_frame
	await process_frame
	assert(collection.scroll.scroll_vertical == 0, "desde el inicio se empieza por la primera carta")


# en Mazos, un toque añade, mantener pulsada quita y deslizar no hace ninguna de las dos cosas.
func check_gestures(collection: PanelContainer) -> void:
	var deck: Array = arena.deck.duplicate()
	collection.find_child("TabDecks", true, false).pressed.emit()
	collection.choose_size(16)   # el que más sitio pide
	var area: Vector2 = collection.page_size
	collection.fill(Vector2(720, 1280))
	for language in ["en", "es"]:
		TranslationServer.set_locale(language)
		collection.show_collection()
		await process_frame
		await process_frame
		for part in collection.tabs.get_children() + collection.sizes.get_children() + collection.strip.get_children() + [collection.caption]:
			assert(collection.get_global_rect().encloses(part.get_global_rect()), "%s cabe" % part.name)
		assert(collection.size.x == 720 and collection.scroll.size.y > collection.ENTRY_HEIGHT * 1.5, "queda sitio para las cartas")
	var at := func(node: Control) -> Vector2: return node.get_global_transform_with_canvas().origin + node.size / 2.0
	var first: Button = collection.entries.get_child(0)
	var place: Vector2 = at.call(first)
	pointer_motion(place)
	pointer_button(place, true)
	pointer_button(place, false)
	await create_timer(collection.HOLD + 0.2).timeout
	assert(0 in arena.deck and first.modulate.a == 1.0, "un toque corto no quita")
	pointer_button(place, true)
	pointer_motion(place - Vector2(0, 72), Vector2(0, -72), true)
	await create_timer(collection.HOLD + 0.2).timeout
	pointer_button(place - Vector2(0, 72), false)
	assert(0 in arena.deck and first.modulate.a == 1.0, "deslizar no quita")
	collection.scroll.scroll_vertical = 0
	await process_frame
	pointer_motion(place)
	pointer_button(place, true)
	await create_timer(collection.HOLD + 0.2).timeout
	assert(not 0 in arena.deck, "mantener pulsada quita")
	pointer_button(place, false)
	assert(not 0 in arena.deck, "soltar después no la vuelve a meter")
	pointer_motion(place - Vector2(0, 60), Vector2(0, -60))
	assert(collection.scroll.scroll_vertical == 0, "sin dedo, la lista no se queda enganchada")
	pointer_motion(place)
	pointer_button(place, true)
	pointer_button(place, false)
	assert(0 in arena.deck and collection.selected_index == -1, "tocar añade sin abrir la ficha")
	var slot: Button = collection.strip.get_child(0)
	var gone: int = arena.deck[0]
	place = at.call(slot)
	await process_frame
	pointer_motion(place)
	pointer_button(place, true)
	await create_timer(collection.HOLD + 0.2).timeout
	pointer_button(place, false)
	assert(not gone in arena.deck, "también se quita desde la fila del mazo")
	collection.fill(area)
	collection.choose_size(8)
	arena.deck.assign(deck)
	collection.building = false
	collection.show_collection()


func run() -> void:
	var open_button := arena.find_child("CollectionOpen", true, false) as Button
	assert(open_button != null, "el menú permite abrir las fichas")
	open_button.pressed.emit()
	var collection: PanelContainer = arena.collection
	assert(collection.visible and not arena.start_panel.visible)
	assert(collection.entries.get_child_count() == Cards.LIST.size(), "todas las cartas están disponibles")
	await process_frame
	await process_frame
	var bar := collection.scroll.get_v_scroll_bar() as VScrollBar
	assert(bar.size.x >= 24 and bar.size.x <= 32, "el tirador tiene un ancho intermedio")
	var second_card: Button = collection.entries.get_child(1)
	assert(second_card.get_global_rect().end.x < bar.get_global_rect().position.x, "el tirador tiene espacio y no tapa las cartas")
	var first_card: Button = collection.entries.get_child(0)
	var center := first_card.get_global_transform_with_canvas().origin + first_card.size / 2.0
	var shift := Vector2(0, -72)
	pointer_motion(center)
	pointer_button(center, true)
	pointer_motion(center + shift, shift, true)
	var down: int = collection.scroll.scroll_vertical
	assert(down > 0, "arrastrar hacia arriba sobre una carta baja la lista")
	pointer_motion(center + shift / 2, -shift / 2, true)
	assert(collection.scroll.scroll_vertical < down, "el mismo gesto permite volver hacia arriba")
	pointer_button(center + shift / 2, false)
	assert(collection.selected_index == -1, "soltar después de arrastrar no abre la ficha")
	collection.show_collection()
	await process_frame
	await process_frame
	first_card = collection.entries.get_child(0)
	center = first_card.get_global_transform_with_canvas().origin + first_card.size / 2.0
	pointer_motion(center)
	pointer_button(center, true)
	pointer_button(center, false)
	assert(collection.selected_index == 0, "un toque sin arrastre abre la ficha")
	collection.show_collection()
	collection.set_safe_top(152)
	await process_frame
	await process_frame
	var button_y: float = collection.back.get_global_transform_with_canvas().origin.y
	assert(button_y * root.get_stretch_transform().get_scale().y >= 152, "el botón queda por debajo de un recorte superior simulado")
	collection.set_safe_top(0)
	var before: float = arena.time_left
	arena.step(20.0)
	assert(arena.time_left == before, "consultar cartas no consume tiempo de batalla")
	for language in ["en", "es"]:   # el inglés mide distinto; acaba en español
		TranslationServer.set_locale(language)
		await check_gallery(collection)
		await check_sheet(collection)
	await check_position(collection)
	await check_gestures(collection)
	collection.set_safe_top(0)
	for i in Cards.LIST.size():
		var card: Dictionary = Cards.LIST[i]
		var badge := collection.entries.get_child(i).find_child("FamilyBadge", true, false) as Label
		if card.family != "":
			assert(badge != null and badge.text == Receptor.FAMILY_LABELS[card.family])
			assert(badge.get_theme_color("font_color") == Receptor.FAMILY_COLORS[card.family])
		else:
			assert(badge == null)
		collection.entries.get_child(i).pressed.emit()
		assert(collection.find_child("CardName", true, false).text == card.name)
		assert(collection.find_child("CardDescription", true, false).text == card.description)
		assert(not card.description.is_empty() and not card.role.is_empty())
		assert(collection.find_child("CardFact", true, false).text.ends_with(card.fact) and not card.fact.is_empty(), "la ficha cuenta el dato científico")
		for key in ["hp", "damage", "cost", "count", "hit", "load", "range", "speed"]:
			var value: Label = collection.find_child("Stat_" + key, true, false)
			assert(not ".0" in value.text + " " or ".0" in str(card[key]).trim_suffix(".0"), "sin decimales de sobra: " + value.text)
			assert(is_equal_approx(value.text.trim_suffix(" s").to_float(), card[key]), "la ficha muestra el valor real de " + key)
		var abilities: String = collection.find_child("CardAbilities", true, false).text
		assert(not abilities.is_empty())
		assert(not ".0 " in abilities and not ".0." in abilities and not ".0×" in abilities, "habilidades sin decimales de sobra: " + abilities)
		var family: String = collection.find_child("CardFamily", true, false).text
		assert(family.contains(card.family) if card.family != "" else family.contains("No activa los receptores de la partida"))
		var text_color: Color = collection.find_child("CardFamily", true, false).get_theme_color("font_color")
		if card.family != "":
			assert(family.contains(Receptor.FAMILY_LABELS[card.family]))
			assert(text_color == Receptor.FAMILY_COLORS[card.family])
		var contrast := (text_color.srgb_to_linear().get_luminance() + 0.05) / (Color("120525").srgb_to_linear().get_luminance() + 0.05)
		assert(contrast >= 4.5, "el texto de cada carta conserva contraste legible")
		collection.back.pressed.emit()
		assert(collection.entries.get_child_count() == Cards.LIST.size())
	# Valores sensibles: cadena total, ataque especial y unidades al morir.
	collection.show_card(3)
	assert(collection.find_child("CardAbilities", true, false).text.contains("2 objetivos"))
	assert(collection.find_child("CardAbilities", true, false).text.contains("50 %"), "la ficha dice cuánto daño hace el salto")
	collection.show_card(6)
	assert(collection.find_child("CardAbilities", true, false).text.contains("260"))
	collection.show_card(5)
	assert(collection.find_child("CardAbilities", true, false).text.contains("2 Mini Psilocina"))
	collection.show_card(4)
	assert(collection.find_child("CardAbilities", true, false).text.contains("también puede alcanzar unidades"))
	collection.back.pressed.emit()
	collection.back.pressed.emit()
	assert(not collection.visible and arena.start_panel.visible)
	var start: Button = arena.start_panel.find_child("StartGame", true, false)
	start.pressed.emit()
	arena.step(1.0)
	assert(arena.started and arena.time_left < before, "se puede jugar después de consultar fichas")
	print("OK: %d fichas, estadísticas reales, tirador, arrastre sin abrir fichas y margen para la cámara" % Cards.LIST.size())
	quit()
