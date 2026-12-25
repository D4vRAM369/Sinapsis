# Compara una sola carta frente al mismo bot. El mazo guardado se consulta, pero no se edita.
extends Control

signal cancelled
signal play_requested(next_deck: Array)

const Cards = preload("res://cards.gd")
const BG := Color("120525")
const TEXT := Color("ede6ff")

var deck: Array = []
var outgoing: OptionButton
var incoming: OptionButton
var play: Button
var back: Button


func _ready() -> void:
	size = Vector2(720, 1280)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var title := _label("Revancha", 40, Rect2(36, 44, 500, 60))
	title.add_theme_color_override("font_color", Color("00f5d4"))
	back = _button("Volver", Rect2(520, 45, 164, 64))
	back.pressed.connect(func(): cancelled.emit())
	_label("Cambia una carta y comprueba qué sucede contra el mismo rival.", 28, Rect2(36, 150, 648, 120))
	var outgoing_label := _label("Carta que sale", 25, Rect2(36, 300, 648, 42))
	outgoing = _option(Rect2(36, 350, 648, 80))
	for card_id in deck:
		outgoing.add_item(Cards.LIST[card_id].name, card_id)
	outgoing.select(-1)
	outgoing.item_selected.connect(func(_index: int): _update_play())
	_label("Carta que entra", 25, Rect2(36, 490, 648, 42))
	incoming = _option(Rect2(36, 540, 648, 80))
	for card_id in Cards.LIST.size():
		if not deck.has(card_id):
			incoming.add_item(Cards.LIST[card_id].name, card_id)
	incoming.select(-1)
	incoming.item_selected.connect(func(_index: int): _update_play())
	if incoming.item_count == 0:
		outgoing_label.hide()
		outgoing.hide()
		incoming.hide()
		_label("Ya están todas las cartas en tu mazo. Puedes repetir sin cambiarlo.", 24, Rect2(36, 540, 648, 110))
	play = _button("Jugar revancha", Rect2(36, 1040, 648, 90))
	play.disabled = incoming.visible
	play.pressed.connect(_play)
	back.grab_focus()


func _label(caption: String, font_size: int, bounds: Rect2) -> Label:
	var label := Label.new()
	label.text = caption
	label.position = bounds.position
	label.size = bounds.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT)
	add_child(label)
	return label


func _button(caption: String, bounds: Rect2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = bounds.position
	button.size = bounds.size
	button.add_theme_font_size_override("font_size", 26)
	add_child(button)
	return button


func _option(bounds: Rect2) -> OptionButton:
	var option := OptionButton.new()
	option.position = bounds.position
	option.size = bounds.size
	option.add_theme_font_size_override("font_size", 25)
	add_child(option)
	return option


func _update_play() -> void:
	play.disabled = incoming.visible and (outgoing.selected < 0 or incoming.selected < 0)


func _play() -> void:
	if play.disabled:
		return
	var next_deck := deck.duplicate()
	if incoming.visible:
		next_deck[next_deck.find(outgoing.get_selected_id())] = incoming.get_selected_id()
	play_requested.emit(next_deck)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
