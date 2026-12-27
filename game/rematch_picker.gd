# Compara una sola carta frente al mismo bot. El mazo guardado se consulta, pero no se edita.
# Dos huecos (sale y entra) y una cuadrícula: se toca la carta, no se busca su nombre.
extends "res://neon_page.gd"

signal cancelled
signal play_requested(next_deck: Array)

const Cards = preload("res://cards.gd")
const LOSE := Color("ff88b4")
const COLUMNS := 4

var deck: Array = []
var available: Array = range(Cards.LIST.size())   # las que tiene el jugador
var outgoing := -1       # carta elegida para salir y para entrar; -1 = ninguna todavía
var incoming := -1
var choosing_in := false # qué hueco se está llenando
var play: Button
var grid: GridContainer
var _slots: HBoxContainer
var _prompt: Label
var _list: ScrollContainer


func _ready() -> void:
	var layout := build_page("‹ Volver", "REVANCHA")
	back.pressed.connect(func(): cancelled.emit())
	var full := deck.size() >= available.size()
	var intro := _label("Ya están todas las cartas en tu mazo. Puedes repetir sin cambiarlo." if full else "Cambia una carta y repite contra el mismo rival.", 26, SOFT)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(intro)
	_slots = HBoxContainer.new()
	_slots.add_theme_constant_override("separation", 12)
	layout.add_child(_slots)
	_prompt = _label("", 27)
	layout.add_child(_prompt)
	_list = _scroll()
	layout.add_child(_list)
	grid = GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_list.add_child(grid)
	play = _pill("Jugar revancha", 34, true)
	play.custom_minimum_size.y = 100
	play.pressed.connect(_play)
	layout.add_child(play)
	for part in [_slots, _prompt, grid]:
		part.visible = not full
	if not full:
		_refresh()
	back.grab_focus()


func choose(card_id: int) -> void:
	if choosing_in:
		incoming = card_id
	else:
		outgoing = card_id
		choosing_in = incoming < 0   # tras la que sale toca la que entra; al corregir, no se salta de hueco
	_refresh()


func _refresh() -> void:
	play.disabled = outgoing < 0 or incoming < 0
	_prompt.text = "Elige la que entra" if choosing_in else "Elige la que sale"
	_clear(_slots)
	_slot("SALE", outgoing, LOSE, false)
	var arrow := Control.new()   # dibujada: la fuente del juego no trae «→»
	arrow.custom_minimum_size.x = 44
	arrow.draw.connect(func():
		var y := arrow.size.y / 2
		arrow.draw_polyline(PackedVector2Array([Vector2(4, y), Vector2(38, y)]), SOFT, 4.0, true)
		arrow.draw_polyline(PackedVector2Array([Vector2(26, y - 12), Vector2(38, y), Vector2(26, y + 12)]), SOFT, 4.0, true))
	_slots.add_child(arrow)
	_slot("ENTRA", incoming, ACTION, true)
	var ids: Array = available.filter(func(id): return not deck.has(id)) if choosing_in else deck
	var shown: Array = grid.get_children().map(func(b): return b.get_meta("card"))
	if shown != ids:   # solo al cambiar de hueco: así elegir no devuelve la lista al principio
		_clear(grid)
		_list.scroll_vertical = 0
		for id in ids:
			var button := _card_button(Cards.LIST[id], 150)
			button.set_meta("card", id)
			_cost_disc(button, "Cost", Cards.LIST[id].cost, 38)
			button.pressed.connect(choose.bind(id))
			grid.add_child(button)
	for button in grid.get_children():
		var picked: bool = button.get_meta("card") == (incoming if choosing_in else outgoing)
		_pick_frame(button, picked)


func _slot(title: String, card_id: int, tint: Color, entering: bool) -> void:
	var card: Dictionary = Cards.LIST[card_id] if card_id >= 0 else {}
	var button := _card_button(card, 300, card.get("name", "Toca una carta"), TEXT if card_id >= 0 else MUTED)
	button.name = "SlotIn" if entering else "SlotOut"
	_frame(button, SURFACE, 24, tint if choosing_in == entering else FRAME)
	button.get_node("Portrait").offset_top += 30
	var caption := _label(title, 25, tint)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 12)
	if card_id >= 0:
		_cost_disc(button, "Cost", card.cost, 40)
	button.pressed.connect(func():
		choosing_in = entering
		_refresh())
	_slots.add_child(button)


func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func _play() -> void:
	if play.disabled:
		return
	var next_deck := deck.duplicate()
	if outgoing >= 0:
		next_deck[next_deck.find(outgoing)] = incoming
	play_requested.emit(next_deck)
