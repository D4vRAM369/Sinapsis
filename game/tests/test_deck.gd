# Mazo del jugador: de 8, 12, 16 o todas las cartas, elegido en la colección, guardado y repartido al volver al inicio.
extends SceneTree

const Cards = preload("res://cards.gd")
const SAVE := "user://test_mazo.cfg"
var arena: Node


func _new_arena() -> Node:
	var a = load("res://main.tscn").instantiate()
	a.started = false
	a.bot_enabled = false
	a.deck_path = SAVE
	root.add_child(a)
	return a


func _initialize() -> void:
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	arena = _new_arena()


func _toggle(collection: PanelContainer, index: int) -> Button:
	collection.show_card(index)
	return collection.find_child("DeckToggle", true, false)


func _press(page: PanelContainer, id: String) -> void:
	page.find_child(id, true, false).pressed.emit()


func _marked(collection: PanelContainer, index: int) -> bool:
	return collection.entries.get_child(index).find_child("DeckMark", true, false).visible


func _process(_delta: float) -> bool:
	assert(arena.deck == range(8), "sin guardado, el mazo son las 8 primeras cartas")
	assert(arena.hand.size() == 4 and arena.queue.size() == 4)
	for i in arena.hand + arena.queue:
		assert(i in arena.deck, "solo se reparten cartas del mazo")

	arena.find_child("CollectionOpen", true, false).pressed.emit()
	var collection: PanelContainer = arena.collection
	assert(not collection.back.disabled)
	assert(_toggle(collection, 12).disabled, "con el mazo de 8 lleno no entra otra")
	_toggle(collection, 0).pressed.emit()
	_toggle(collection, 12).pressed.emit()
	_toggle(collection, 1).pressed.emit()
	assert(12 in arena.deck and not 0 in arena.deck and arena.deck.size() == 7)
	collection.back.pressed.emit()
	assert(collection.back.disabled, "no se vuelve al inicio con menos de 8 cartas")
	assert(collection.caption.text.contains("añade 1"), "se explica qué falta para poder volver")
	assert(not _marked(collection, 0) and _marked(collection, 12), "la marca sigue al mazo al quitar y añadir")
	_toggle(collection, 0).pressed.emit()
	collection.back.pressed.emit()
	assert(_marked(collection, 0) and not collection.back.disabled, "al reponer la carta vuelve su marca")
	_toggle(collection, 0).pressed.emit()
	collection.back.pressed.emit()
	_toggle(collection, 13).pressed.emit()
	collection.back.pressed.emit()
	collection.back.pressed.emit()
	assert(arena.start_panel.visible)
	var dealt: Array = arena.hand + arena.queue
	assert(dealt.size() == 8 and 12 in dealt and 13 in dealt and not 0 in dealt, "la partida usa el mazo nuevo")

	var again := _new_arena()   # otra sesión de juego: recupera lo guardado
	assert(again.deck == arena.deck, "el mazo sobrevive a cerrar el juego")
	assert(again.collection.deck == again.deck, "la colección ve el mazo cargado")

	again.find_child("CollectionOpen", true, false).pressed.emit()
	var page: PanelContainer = again.collection
	var eight: Array = again.deck.duplicate()
	assert(not page.sizes.visible and not page.strip.visible, "en Cartas solo se consulta")
	_press(page, "TabDecks")
	assert(page.sizes.visible and page.strip.get_child_count() == 8)
	page.entries.get_child(20).pressed.emit()
	assert(again.deck == eight and page.caption.text.contains("Mazo lleno"), "lleno: explica por qué no entra")
	_press(page, "DeckSize12")
	assert(again.deck == eight and page.strip.get_child_count() == 12, "el de 12 empieza con el de 8 y cuatro huecos")
	for i in [20, 21, 22, 23]:
		page.entries.get_child(i).pressed.emit()
	assert(again.deck.size() == 12 and page.is_full() and _marked(page, 23), "tocar añade")
	page.entries.get_child(23).pressed.emit()
	assert(23 in again.deck and page.caption.text.contains("Mantén pulsada"), "tocar una del mazo no la quita")
	page.entries.get_child(Cards.LIST.size() - 1).pressed.emit()
	var twelve: Array = again.deck.duplicate()
	_press(page, "DeckSize8")
	assert(again.deck == eight, "cada tamaño recuerda su mazo")
	_press(page, "DeckSize16")
	assert(again.deck == eight and page.deck_size == 16)
	_press(page, "DeckSize12")
	assert(again.deck == twelve)
	page.back.pressed.emit()
	var kept := _new_arena()
	assert(kept.deck == twelve and kept.deck_size == 12 and kept.decks[8] == eight, "los tres mazos se guardan")
	again.find_child("CollectionOpen", true, false).pressed.emit()
	assert(not page.building, "se vuelve a entrar por Cartas")
	_press(page, "TabDecks")
	_press(page, "DeckAll")
	assert(again.deck.size() == Cards.LIST.size() and not page.strip.visible, "un toque mete todas las cartas")
	assert(range(Cards.LIST.size()).all(func(i): return _marked(again.collection, i)))
	again.collection.back.pressed.emit()
	assert(again.hand.size() == 4 and again.queue.size() == Cards.LIST.size() - 4, "mazo completo: 4 en mano y el resto en cola")
	var full := _new_arena()
	assert(full.deck.size() == Cards.LIST.size(), "el mazo completo también se guarda")

	for old in [[8, 8], [9, 12], [16, 16], [17, 0]]:   # guardados sin tamaño: el menor donde caben
		var cfg := ConfigFile.new()
		cfg.set_value("mazo", "cartas", range(old[0]))
		cfg.set_value("mazo", "mazos", {8: [0, 1], 12: "x", 16: range(17)})
		cfg.save(SAVE)
		full.load_deck()
		assert(full.deck == range(old[0]) and full.deck_size == old[1] and full.decks.is_empty(), "tamaño deducido y mazos rotos fuera")

	for broken in [[0, 0, 1, 2, 3, 4, 5, 6], [0, 1, 2], [0, 1, 2, 3, 4, 5, 6, 99], range(Cards.LIST.size() + 1), "x"]:
		var cfg := ConfigFile.new()
		cfg.set_value("mazo", "cartas", broken)
		cfg.save(SAVE)
		var before: Array = full.deck.duplicate()
		full.load_deck()
		assert(full.deck == before, "un guardado inválido se ignora")

	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	print("OK: mazos de 8, 12, 16 y todas, bloqueado por debajo de 8, guardado y validado al cargar")
	quit()
	return true
