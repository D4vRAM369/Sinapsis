# Mazo del jugador: de 8 cartas a todas, elegido en la colección, guardado y repartido al volver al inicio.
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
	_toggle(collection, 12).pressed.emit()
	assert(12 in arena.deck and arena.deck.size() == 9, "el mazo admite más de 8 cartas")
	_toggle(collection, 0).pressed.emit()
	_toggle(collection, 1).pressed.emit()
	assert(not 0 in arena.deck and arena.deck.size() == 7)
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
	assert(again.collection.find_child("DeckAll", true, false).visible)
	again.collection.find_child("DeckAll", true, false).pressed.emit()
	assert(again.deck.size() == Cards.LIST.size(), "un toque mete todas las cartas")
	assert(not again.collection.find_child("DeckAll", true, false).visible, "con todas dentro sobra el atajo")
	assert(range(Cards.LIST.size()).all(func(i): return _marked(again.collection, i)))
	again.collection.back.pressed.emit()
	assert(again.hand.size() == 4 and again.queue.size() == Cards.LIST.size() - 4, "mazo completo: 4 en mano y el resto en cola")
	var full := _new_arena()
	assert(full.deck.size() == Cards.LIST.size(), "el mazo completo también se guarda")

	for broken in [[0, 0, 1, 2, 3, 4, 5, 6], [0, 1, 2], [0, 1, 2, 3, 4, 5, 6, 99], range(Cards.LIST.size() + 1), "x"]:
		var cfg := ConfigFile.new()
		cfg.set_value("mazo", "cartas", broken)
		cfg.save(SAVE)
		var before: Array = full.deck.duplicate()
		full.load_deck()
		assert(full.deck == before, "un guardado inválido se ignora")

	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	print("OK: mazo de 8 a 16 editable, bloqueado por debajo de 8, guardado y validado al cargar")
	quit()
	return true
