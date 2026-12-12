extends SceneTree

const Cards = preload("res://cards.gd")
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
	for i in Cards.LIST.size():
		var card: Dictionary = Cards.LIST[i]
		collection.entries.get_child(i).pressed.emit()
		assert(collection.find_child("CardName", true, false).text == card.name)
		assert(collection.find_child("CardDescription", true, false).text == card.description)
		assert(not card.description.is_empty() and not card.role.is_empty())
		assert(collection.find_child("CardFact", true, false).text.ends_with(card.fact) and not card.fact.is_empty(), "la ficha cuenta el dato científico")
		for key in ["hp", "damage", "cost", "count", "hit", "load", "range", "speed"]:
			var value: Label = collection.find_child("Stat_" + key, true, false)
			assert(value.text.begins_with(str(card[key])), "la ficha muestra el valor real de " + key)
		assert(not collection.find_child("CardAbilities", true, false).text.is_empty())
		var family: String = collection.find_child("CardFamily", true, false).text
		assert(family.contains(card.family) if card.family != "" else family.contains("No activa receptores"))
		var text_color: Color = collection.find_child("CardFamily", true, false).get_theme_color("font_color")
		var contrast := (text_color.srgb_to_linear().get_luminance() + 0.05) / (Color("120525").srgb_to_linear().get_luminance() + 0.05)
		assert(contrast >= 4.5, "el texto de cada carta conserva contraste legible")
		collection.back.pressed.emit()
		assert(collection.entries.get_child_count() == Cards.LIST.size())
	# Valores sensibles: cadena total, ataque especial y unidades al morir.
	collection.show_card(3)
	assert(collection.find_child("CardAbilities", true, false).text.contains("2 objetivos"))
	collection.show_card(6)
	assert(collection.find_child("CardAbilities", true, false).text.contains("260"))
	collection.show_card(5)
	assert(collection.find_child("CardAbilities", true, false).text.contains("3 Mini Psilocina"))
	collection.show_card(4)
	assert(collection.find_child("CardAbilities", true, false).text.contains("también puede alcanzar unidades"))
	collection.back.pressed.emit()
	collection.back.pressed.emit()
	assert(not collection.visible and arena.start_panel.visible)
	var start: Button = arena.start_panel.get_child(0).get_child(3)
	start.pressed.emit()
	arena.step(1.0)
	assert(arena.started and arena.time_left < before, "se puede jugar después de consultar fichas")
	print("OK: %d fichas, estadísticas reales, tirador, arrastre sin abrir fichas y margen para la cámara" % Cards.LIST.size())
	quit()
